import { randomUUID } from "node:crypto";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";
import type { RealtimeChannel } from "@supabase/supabase-js";
import { createSupabaseServiceClient, createSupabaseRealtimeClient } from "../../db/supabaseClient.js";
import { config } from "../../config.js";
import { rootLogger, type Logger } from "../../lib/logger.js";
import { createTaskLogger } from "./task-logger.js";
import { fetchSourceContent } from "./source-content.js";
import { analyzeContent } from "./ai-analyzer.js";
import { matchPlaces } from "./place-text-search.js";
import { GooglePlacesClient } from "../../services/google/google-places-client.js";
import { GooglePhotoMediaClient } from "../../services/google/google-photo-media-client.js";
import { googleApiMeter } from "../../services/google/meter.js";
import { uploadPlaceThumbnail } from "../../lib/thumbnailUploader.js";
import { createRecognitionServiceWithServiceRole } from "./factory.js";
import { buildRunRecord } from "./run-record.js";
import { withRowRatings, type RecognitionResultPlace, type RecognitionService } from "./service.js";
import { createPlacesServiceWithServiceRole } from "../places/factory.js";
import type { PlacesService } from "../places/service.js";
import { autoSavePlaces } from "./auto-save.js";
import type { RecognitionStage, RecognitionTaskRow, RecognitionTaskOptions } from "./types.js";
import type { AIAnalysisResult, SourceContent } from "../../types/schemas.js";
import { uploadSourceThumbnail } from "../../lib/sourceThumbnailUploader.js";
import { triggerMenuDiscovery } from "../../lib/menu-client.js";
import { createOpenRouterClient } from "../../lib/openrouter.js";
import { buildResultPlaces } from "./evidence/result-places.js";
import { runAttributeJob } from "./evidence/attribute-job.js";
import { startEvidenceJobs, type EvidenceJobsLoop } from "./evidence/jobs.js";

let shouldKeepRunning = true;
let wakeResolver: (() => void) | null = null;
let hasPendingWakeSignal = false;

function createWorkerIdentifier(): string {
  return randomUUID().slice(0, 8);
}

/** The Realtime topic `wake_recognition_worker()` broadcasts on. */
const RECOGNITION_WORKER_TOPIC = "recognition-worker";

function wakeWorkerLoop(): void {
  hasPendingWakeSignal = true;
  if (!wakeResolver) return;
  wakeResolver();
  wakeResolver = null;
}

function isStandaloneWorker(): boolean {
  const entry = process.argv[1];
  if (!entry) return false;
  return resolve(entry) === resolve(fileURLToPath(import.meta.url));
}

const ownProcessSignals = isStandaloneWorker();

export function requestWorkerShutdown(): void {
  shouldKeepRunning = false;
  wakeWorkerLoop();
}

async function waitForWakeSignal(maximumWaitMilliseconds: number): Promise<void> {
  if (hasPendingWakeSignal) {
    hasPendingWakeSignal = false;
    return;
  }

  await new Promise<void>((resolve) => {
    const timeout = setTimeout(() => {
      wakeResolver = null;
      resolve();
    }, maximumWaitMilliseconds);

    wakeResolver = () => {
      clearTimeout(timeout);
      resolve();
    };
  });

  hasPendingWakeSignal = false;
}

async function processRecognition(
  recognitionService: RecognitionService,
  placesService: PlacesService,
  recognition: RecognitionTaskRow,
  googlePlacesClient: GooglePlacesClient,
  googlePhotoMediaClient: GooglePhotoMediaClient,
  evidenceJobs: EvidenceJobsLoop,
  workerLog: Logger,
): Promise<void> {
  const taskOptions = (recognition.options ?? {}) as RecognitionTaskOptions;
  const tl = createTaskLogger(workerLog, {
    id: recognition.id,
    sourceUrl: recognition.source_url,
    retryCount: recognition.retry_count,
    bypassCache: Boolean(taskOptions.bypass_cache),
  });
  const attempt = recognition.retry_count + 1;
  // Kept outside the try so a run that fails after the model call still records its cost.
  let analyzed: AIAnalysisResult | undefined;
  let fetchMethod: SourceContent["fetch_method"] | undefined;

  const stage = (name: RecognitionStage) => recognitionService.setStage(recognition.id, name, tl.log);
  const savePlaces = (places: RecognitionResultPlace[]) =>
    tl.step(
      "places auto-saved",
      () => autoSavePlaces(placesService, recognition, places),
      (created) => ({ total: places.length, created }),
    );

  try {
    await stage("fetching");
    const cached = taskOptions.bypass_cache
      ? null
      : await tl.step(
          "cache checked",
          () => recognitionService.getCachedResult(recognition.source_url),
          (hit) => ({ hit: Boolean(hit), resultId: hit?.id ?? null }),
        );

    if (cached) {
      if (taskOptions.auto_save) {
        await stage("saving");
        await savePlaces(cached.places);
      }

      // Menu discovery must fire for cached places that have no menu yet, regardless of auto_save.
      // resolveAndSavePlace already triggers it when auto_save is on, but only as a side effect of
      // saving — this dedicated step covers the gap and is harmless as a duplicate (the menus
      // service deduplicates by place_id).
      void triggerMenuDiscoveryForPlaces(cached.places, tl.log);

      await tl.step(
        "served from cache",
        () => recognitionService.processRecognitionSuccess({ recognitionId: recognition.id, resultId: cached.id }),
        () => ({ resultId: cached.id }),
      );
      tl.done();
      await recognitionService.recordRun(
        buildRunRecord({ taskId: recognition.id, attempt, outcome: "cache_hit", timings: tl.timings() }),
        tl.log,
      );
      return;
    }

    const sourceContent = await tl.step(
      "content fetched",
      (stepLog) => fetchSourceContent(recognition, stepLog),
      (content) => ({ method: content.fetch_method, media: content.media.length, captionLength: content.caption?.length ?? 0, music: content.music?.title ?? null }),
    );
    fetchMethod = sourceContent.fetch_method;

    // The cover is copied while the model works; it never fails the recognition. A story's
    // media is never kept: Meta allows reading it, not storing it.
    const sourceThumbnail =
      sourceContent.thumbnail_url && sourceContent.source_type !== "story"
        ? uploadSourceThumbnail(sourceContent.thumbnail_url, recognition.source_url, createSupabaseServiceClient(), tl.log)
        : Promise.resolve(null);

    await stage("analyzing");
    const analysis = await tl.step(
      "media analyzed",
      async (stepLog) => {
        // A feed post shared in a DM is one item of the post, not all of it.
        const sharedItem = sourceContent.fetch_method === "supplied" && sourceContent.source_type === "post";
        analyzed = await analyzeContent(sourceContent.media, sourceContent.caption, stepLog, sourceContent.platform, { sharedItem, music: sourceContent.music });
        // Read from the caption alone and nothing found: the video may still name a venue, so
        // this is the fetch failing, retried like one, not "no venue in this post".
        if (sourceContent.media.length === 0 && analyzed.places.length === 0) {
          throw new Error(sourceContent.media_error ?? "Post media could not be fetched");
        }
        return analyzed;
      },
      (result) => ({ kind: result.media_kind, media: result.media_count, placeCount: result.places.length, namesElsewhere: result.names_elsewhere }),
    );

    await stage("matching");
    const placeMatches = await tl.step(
      "places found",
      (stepLog) => matchPlaces(analysis.places, googlePlacesClient, stepLog),
      (matches) => ({ total: analysis.places.length, matched: [...matches.values()].filter(Boolean).length }),
    );

    const matchedPlaces = analysis.places
      .map((p) => placeMatches.get(p.name))
      .filter((match): match is NonNullable<typeof match> => Boolean(match));

    let reusedThumbnails = 0;
    const thumbnailUrls = await tl.step(
      "thumbnails saved",
      async (stepLog) => {
        const supabase = createSupabaseServiceClient();
        // A place Stashh already keeps a thumbnail for reuses it: each new one is a billed photo call.
        const urls = await placesService.storedThumbnails(matchedPlaces.map((mp) => mp.google_place_id));
        reusedThumbnails = urls.size;
        await Promise.all(
          matchedPlaces.map(async (mp) => {
            if (urls.has(mp.google_place_id) || !mp.first_photo_name) return;
            try {
              const url = await uploadPlaceThumbnail(
                mp.google_place_id,
                mp.first_photo_name,
                config.PLACE_THUMBNAILS_BUCKET,
                supabase,
                googlePhotoMediaClient,
                stepLog,
              );
              if (url) urls.set(mp.google_place_id, url);
            } catch (error) {
              // A missing thumbnail must not fail the recognition; the place still ships.
              stepLog.warn({ err: error, googlePlaceId: mp.google_place_id }, "thumbnail upload failed");
            }
          }),
        );
        return urls;
      },
      (urls) => ({
        total: matchedPlaces.length,
        saved: urls.size,
        reused: reusedThumbnails,
        failed: matchedPlaces.length - urls.size,
      }),
    );

    const extractedPlaces = analysis.places.map((place) => ({
      raw_name: place.name,
      location_hint: place.location_hint,
      instagram_username: place.instagram_username,
      recommendations: place.recommendations,
      confidence_score: place.confidence_score,
      source: place.source,
      matched_place: placeMatches.get(place.name) ?? null,
    }));
    const mappedPlaces = recognitionService.mapPipelineResultToStoredPlaces(
      { status: "completed", source_url: recognition.source_url, source_content: sourceContent, extracted_places: extractedPlaces },
      thumbnailUrls,
    );

    await stage("saving");
    // Every matched place gets its canonical row now, saved or not, so the result's places and
    // their mentions point at real rows.
    const placeRows = await tl.step(
      "places ensured",
      () => placesService.ensureRecognitionPlaces(mappedPlaces),
      (rows) => ({ total: mappedPlaces.length, rows: rows.size }),
    );
    const places = withRowRatings(mappedPlaces, placeRows);
    const placeIds = new Map([...placeRows].map(([googlePlaceId, row]) => [googlePlaceId, row.id]));
    const resultPlaces = buildResultPlaces(analysis.places, placeMatches, placeIds);
    const resultId = await tl.step(
      "result saved",
      () =>
        sourceThumbnail.then((thumbnailUrl) =>
          recognitionService.saveRecognitionResult(recognition.source_url, places, resultPlaces, sourceContent, analysis, thumbnailUrl),
        ),
      (id) => ({ resultId: id, places: resultPlaces.length, transcript: Boolean(analysis.transcript) }),
    );
    if (taskOptions.auto_save) await savePlaces(places);

    await recognitionService.processRecognitionSuccess({ recognitionId: recognition.id, resultId });
    // The save queued attribution; it runs after the reply, in this process when it has room.
    evidenceJobs.wake();

    tl.done();
    await recognitionService.recordRun(
      buildRunRecord({
        taskId: recognition.id,
        attempt,
        outcome: "completed",
        timings: tl.timings(),
        fetchMethod,
        analysis: { ...analysis, places_extracted: analysis.places.length },
        placesMatched: matchedPlaces.length,
      }),
      tl.log,
    );
  } catch (error) {
    tl.fail(error);
    await recognitionService.recordRun(
      buildRunRecord({
        taskId: recognition.id,
        attempt,
        outcome: "failed",
        timings: tl.timings(),
        fetchMethod,
        analysis: analyzed && { ...analyzed, places_extracted: analyzed.places.length },
        errorMessage: (error instanceof Error ? error.message : String(error)).slice(0, 2000),
      }),
      tl.log,
    );
    await recognitionService.processRecognitionFailure({ recognition, error }, tl.log);
  }
}

async function triggerMenuDiscoveryForPlaces(places: RecognitionResultPlace[], log: Logger): Promise<void> {
  if (!config.MENU_SERVICE_URL) return;
  const db = createSupabaseServiceClient();
  for (const place of places) {
    try {
      const { data: row } = await db
        .from("places")
        .select("id, google_place_id, name, city, website_url, instagram_username, category, types")
        .eq("google_place_id", place.google_place_id)
        .single();
      if (row) void triggerMenuDiscovery(row, config);
    } catch (err) {
      log.debug({ err, googlePlaceId: place.google_place_id }, "menu trigger lookup failed");
    }
  }
}

async function runWorker(): Promise<void> {
  const workerIdentifier = createWorkerIdentifier();
  const workerLog: Logger = rootLogger.child({ worker: workerIdentifier });

  const workerConcurrency = config.RECOGNITIONS_WORKER_CONCURRENCY;
  const claimBatchSize = config.RECOGNITIONS_CLAIM_BATCH_SIZE;
  const pollMinimumMilliseconds = config.RECOGNITIONS_POLL_MIN_MS;
  const pollMaximumMilliseconds = config.RECOGNITIONS_POLL_MAX_MS;
  const claimTimeoutMilliseconds = config.RECOGNITIONS_CLAIM_TIMEOUT_MS;
  const recoveryScanIntervalMilliseconds = config.RECOGNITIONS_RECOVERY_SCAN_INTERVAL_MS;

  const recognitionService = createRecognitionServiceWithServiceRole();
  const placesService = createPlacesServiceWithServiceRole();
  const googlePlacesClient = new GooglePlacesClient(config.GOOGLE_PLACES_API_KEY, googleApiMeter());
  const googlePhotoMediaClient = new GooglePhotoMediaClient(config.GOOGLE_PLACES_API_KEY, googleApiMeter());

  const evidenceDb = createSupabaseServiceClient();
  const textModel = createOpenRouterClient({ apiKey: config.OPENROUTER_API_KEY });
  const evidenceJobs = startEvidenceJobs({
    db: evidenceDb,
    log: workerLog.child({ loop: "evidence" }),
    concurrency: workerConcurrency,
    pollMs: pollMaximumMilliseconds,
    handlers: {
      attribute: (job, log) => runAttributeJob(job.subject_id, { db: evidenceDb, model: textModel, modelId: config.RECOGNITION_TEXT_MODEL }, log),
    },
  });

  const realtimeClient = createSupabaseRealtimeClient();
  let realtimeChannel: RealtimeChannel | null = null;

  if (realtimeClient) {
    // The database broadcasts an empty "queued" message whenever a task becomes claimable
    // (`wake_recognition_worker`); no row ever travels, so the channel can stay public.
    realtimeChannel = realtimeClient
      .channel(RECOGNITION_WORKER_TOPIC)
      .on("broadcast", { event: "queued" }, () => wakeWorkerLoop())
      .subscribe((status, err) => {
        workerLog.info({ status, err: err?.message }, "realtime");
      });
  } else {
    workerLog.warn("realtime disabled — no publishable key, poll only");
  }

  workerLog.info({ concurrency: workerConcurrency }, "started");

  let nextRecoveryScanAtMilliseconds = Date.now();
  const inFlightTasks = new Set<Promise<void>>();

  function trackInFlightTask(task: Promise<void>): void {
    inFlightTasks.add(task);
    task.finally(() => {
      inFlightTasks.delete(task);
      wakeWorkerLoop();
    });
  }

  while (shouldKeepRunning) {
    try {
      if (Date.now() >= nextRecoveryScanAtMilliseconds) {
        const recoveredRecognitions = await recognitionService.recoverStaleRecognitions({
          staleAfterMilliseconds: claimTimeoutMilliseconds,
          claimBatchSize,
        });
        if (recoveredRecognitions.length > 0) {
          workerLog.info({ count: recoveredRecognitions.length }, "stale tasks recovered");
        }
        nextRecoveryScanAtMilliseconds = Date.now() + recoveryScanIntervalMilliseconds;
      }

      const availableCapacity = workerConcurrency - inFlightTasks.size;
      if (availableCapacity <= 0) {
        await waitForWakeSignal(pollMaximumMilliseconds);
        continue;
      }

      const claimLimit = Math.max(1, Math.min(claimBatchSize, availableCapacity));
      const claimedRecognitions = await recognitionService.claimQueuedRecognitions({
        workerIdentifier,
        claimBatchSize: claimLimit,
      });

      if (claimedRecognitions.length === 0) {
        await waitForWakeSignal(pollMaximumMilliseconds);
        continue;
      }

      workerLog.info(
        { count: claimedRecognitions.length, taskIds: claimedRecognitions.map((r) => r.id) },
        "tasks claimed",
      );
      for (const recognition of claimedRecognitions) {
        if (!shouldKeepRunning) break;
        trackInFlightTask(
          processRecognition(recognitionService, placesService, recognition, googlePlacesClient, googlePhotoMediaClient, evidenceJobs, workerLog),
        );
      }
    } catch (error) {
      workerLog.error({ err: error }, "loop error");
      await waitForWakeSignal(pollMinimumMilliseconds);
    }
  }

  if (inFlightTasks.size > 0) {
    await Promise.allSettled(Array.from(inFlightTasks));
  }
  await evidenceJobs.stop();

  if (realtimeClient && realtimeChannel) {
    await realtimeClient.removeChannel(realtimeChannel);
  }
  workerLog.info("shutdown complete");
}

if (ownProcessSignals) {
  process.on("SIGTERM", () => requestWorkerShutdown());
  process.on("SIGINT", () => requestWorkerShutdown());
}

void runWorker().catch((error) => {
  rootLogger.fatal({ err: error }, "worker fatal error");
  process.exit(1);
});
