import { config } from "../../config.js";
import { AppHttpError } from "../../errors/appHttpError.js";
import type { Logger } from "../../lib/logger.js";
import type { Json } from "../../types/database.js";
import type { AIAnalysisResult, RecognitionPipelineResponse, MatchedPlace, VenueRecommendation, SourceContent } from "../../types/schemas.js";
import type { RecognitionRepository, RecognitionSummaryRow, RecognitionWithResult, SavedResultPlace } from "./repository.js";
import type { RecognitionRunInsert } from "./run-record.js";
import type {
  RecognitionResultRow,
  RecognitionSource,
  RecognitionStage,
  RecognitionTaskOptions,
  RecognitionTaskRow,
  SharedMediaFormat,
} from "./types.js";

interface RecognitionBackoffResult {
  retryCount: number;
  delayMilliseconds: number;
}

function stripTrailingSlash(pathname: string): string {
  if (pathname.length > 1 && pathname.endsWith("/")) {
    return pathname.slice(0, -1);
  }
  return pathname;
}

function normalizeInstagramSourceUrl(rawUrl: string): string {
  const parsed = new URL(rawUrl);
  parsed.protocol = "https:";
  parsed.hostname = parsed.hostname.toLowerCase().replace(/^www\./, "");
  parsed.pathname = stripTrailingSlash(parsed.pathname);
  parsed.hash = "";
  parsed.search = "";
  return parsed.toString();
}

/** Result-cache key of a post or story shared in an Instagram DM, which has no URL. */
function instagramMediaKey(format: SharedMediaFormat, mediaId: string): string {
  return format === "story" ? `instagram-story:${mediaId}` : `instagram-media:${mediaId}`;
}

interface EnqueueRecognitionParams {
  ownerUserId: string;
  source: RecognitionSource;
  options?: RecognitionTaskOptions;
  /**
   * Caller-supplied key (e.g. the channel's message id). A repeat with the same key
   * for the same owner returns the original task instead of creating (or charging) a second one.
   */
  idempotencyKey?: string;
}

interface ProcessRecognitionSuccessParams {
  recognitionId: string;
  resultId: string;
}

interface ProcessRecognitionFailureParams {
  recognition: RecognitionTaskRow;
  error: unknown;
}

// 5 s, 15 s, 45 s: the media downloader throttles for 20–30 s at a time, so the retries
// have to outlast it, and the last one still lands well inside the DM's five-minute wait.
const MINIMUM_BACKOFF_MILLISECONDS = 5_000;
const BACKOFF_FACTOR = 3;
const MAXIMUM_BACKOFF_MILLISECONDS = 60_000;

export interface RecognitionResultPlace {
  google_place_id: string;
  name: string;
  address: string;
  location: { latitude: number; longitude: number } | null;
  rating: number | null;
  thumbnail_url: string | null;
  instagram_username: string | null;
  recommendations: VenueRecommendation[];
}

/**
 * Each result place with its canonical row's rating. The search leaves the rating out (one
 * Enterprise field bills the whole search as Enterprise); Place Details fills the row's when the
 * place is first seen, so the DM card and the stored result read the same value the app shows.
 */
export function withRowRatings(
  places: RecognitionResultPlace[],
  rows: Map<string, { rating: number | null }>,
): RecognitionResultPlace[] {
  return places.map((place) => ({ ...place, rating: rows.get(place.google_place_id)?.rating ?? null }));
}

function normalizeErrorMessage(error: unknown): string {
  if (error instanceof Error) return error.message;
  if (typeof error === "string") return error;
  if (error && typeof error === "object") {
    const candidate = error as {
      message?: unknown;
      code?: unknown;
      details?: unknown;
      hint?: unknown;
    };
    const parts = [
      candidate.message,
      candidate.code,
      candidate.details,
      candidate.hint,
    ].filter((v): v is string => typeof v === "string" && v.length > 0);
    if (parts.length > 0) return parts.join(" | ");
    try {
      return JSON.stringify(error);
    } catch {
      return "[unserializable error object]";
    }
  }
  return "Unexpected recognition processing error";
}

export function calculateRetryBackoff(
  currentRetryCount: number,
): RecognitionBackoffResult {
  const retryCount = currentRetryCount + 1;
  const exponentialDelay = MINIMUM_BACKOFF_MILLISECONDS * (BACKOFF_FACTOR ** (retryCount - 1));
  const delayMilliseconds = Math.min(exponentialDelay, MAXIMUM_BACKOFF_MILLISECONDS);
  return {
    retryCount,
    delayMilliseconds,
  };
}

export class RecognitionService {
  constructor(private readonly recognitionRepository: RecognitionRepository) {}

  async enqueueRecognition(params: EnqueueRecognitionParams): Promise<RecognitionTaskRow> {
    const { source } = params;
    const sourceUrl = source.kind === "url" ? normalizeInstagramSourceUrl(source.url) : instagramMediaKey(source.format, source.mediaId);
    const sourceMedia =
      source.kind === "shared_media"
        ? { media_url: source.mediaUrl, caption: source.caption, platform: source.provider, source_type: source.format }
        : source.caption
          ? { caption: source.caption }
          : null;
    const outcome = await this.recognitionRepository.createRecognitionTask({
      ownerUserId: params.ownerUserId,
      sourceUrl,
      sourceMedia,
      options: (params.options ?? {}) as Json,
      idempotencyKey: params.idempotencyKey ?? null,
    });
    if (outcome.status === "quota") {
      // Neither the day's free analyses nor a credit is left; the details say when one comes back.
      throw new AppHttpError(429, "No free analyses or credits left", "RECOGNITION_QUOTA", outcome.quota);
    }
    return outcome.task;
  }

  async getRecognition(recognitionId: string, ownerUserId: string): Promise<RecognitionWithResult | null> {
    return this.recognitionRepository.getRecognitionByIdForOwner(recognitionId, ownerUserId);
  }

  /** The owner's latest recognitions, newest first. */
  async listRecognitions(ownerUserId: string, limit: number): Promise<RecognitionSummaryRow[]> {
    return this.recognitionRepository.listRecognitionsForOwner(ownerUserId, limit);
  }

  async getRecognitionResultForOwner(
    resultId: string,
    ownerUserId: string,
  ): Promise<RecognitionResultRow | null> {
    return this.recognitionRepository.getRecognitionResultByIdForOwner(resultId, ownerUserId);
  }

  async commitRecognition(
    recognitionId: string,
    ownerUserId: string,
  ): Promise<RecognitionTaskRow | null> {
    return this.recognitionRepository.markRecognitionCommitted(recognitionId, ownerUserId);
  }

  /** Atomically claims queued tasks for this worker (`FOR UPDATE SKIP LOCKED`). */
  async claimQueuedRecognitions(
    params: Parameters<RecognitionRepository["claimQueuedRecognitions"]>[0],
  ): Promise<RecognitionTaskRow[]> {
    return this.recognitionRepository.claimQueuedRecognitions(params);
  }

  /** Requeues tasks whose worker stopped heartbeating past the claim timeout. */
  async recoverStaleRecognitions(
    params: Parameters<RecognitionRepository["recoverStaleRecognitions"]>[0],
  ): Promise<RecognitionTaskRow[]> {
    return this.recognitionRepository.recoverStaleRecognitions(params);
  }

  /**
   * An earlier result for the same source, when it found something. An empty result is
   * not served again: the next share runs afresh, so a post the pipeline could not read
   * yesterday gets another chance once it can.
   */
  async getCachedResult(sourceUrl: string): Promise<{ id: string; places: RecognitionResultPlace[] } | null> {
    const cachedResult = await this.recognitionRepository.getRecognitionResultBySourceUrl(sourceUrl);
    if (!cachedResult) return null;
    const places = Array.isArray(cachedResult.places) ? (cachedResult.places as unknown as RecognitionResultPlace[]) : [];
    if (places.length === 0) return null;
    return { id: cachedResult.id, places };
  }

  /**
   * Records the step a processing task is on, for clients showing live progress. Like
   * metrics, an observer: a failed write is logged and swallowed.
   */
  async setStage(recognitionId: string, stage: RecognitionStage, log: Logger): Promise<void> {
    try {
      await this.recognitionRepository.setStage(recognitionId, stage);
    } catch (error) {
      log.warn({ err: error, stage }, "recognition stage not recorded");
    }
  }

  mapPipelineResultToStoredPlaces(
    result: RecognitionPipelineResponse,
    thumbnailUrls: Map<string, string>,
  ): RecognitionResultPlace[] {
    return result.extracted_places
      .filter((entry): entry is typeof entry & { matched_place: MatchedPlace } => Boolean(entry.matched_place))
      .map((entry) => {
        const { matched_place } = entry;
        const { first_photo_name: _, ...place } = matched_place;
        return {
          ...place,
          // The search does not ask for ratings; `withRowRatings` adds each place's once its row exists.
          rating: null,
          thumbnail_url: thumbnailUrls.get(place.google_place_id) ?? null,
          instagram_username: entry.instagram_username,
          recommendations: entry.recommendations,
        };
      });
  }

  /**
   * Saves what an analysis found, with its transcript and each place's evidence, in one write.
   * `resultPlaces` are the canonical rows of `places`, in post order.
   */
  async saveRecognitionResult(
    sourceUrl: string,
    places: RecognitionResultPlace[],
    resultPlaces: SavedResultPlace[],
    sourceContent: SourceContent,
    analysis: Pick<AIAnalysisResult, "video_url" | "names_elsewhere" | "transcript" | "transcript_failed" | "addresses_the_ai">,
    sourceThumbnailUrl: string | null,
  ): Promise<string> {
    return this.recognitionRepository.saveRecognitionResult({
      sourceUrl,
      places: places as unknown as Json,
      namesElsewhere: analysis.names_elsewhere,
      // The first video the model read; null for a photo post or a carousel of photos.
      videoUrl: analysis.video_url,
      caption: sourceContent.caption,
      sourceType: sourceContent.source_type,
      sourceThumbnailUrl,
      authorUsername: sourceContent.author_username ?? null,
      addressesTheAi: analysis.addresses_the_ai,
      transcript: analysis.transcript_failed ? "keep" : analysis.transcript,
      resultPlaces,
    });
  }

  /**
   * Records how one attempt went. Metrics are an observer: a failed write is logged
   * and swallowed so it can never fail or retry the recognition itself.
   */
  async recordRun(run: RecognitionRunInsert, log: Logger): Promise<void> {
    try {
      await this.recognitionRepository.insertRun(run);
    } catch (error) {
      log.warn({ err: error, outcome: run.outcome }, "recognition run not recorded");
    }
  }

  async processRecognitionSuccess(params: ProcessRecognitionSuccessParams): Promise<void> {
    await this.recognitionRepository.completeRecognition({
      recognitionId: params.recognitionId,
      resultId: params.resultId,
    });
  }

  async processRecognitionFailure(params: ProcessRecognitionFailureParams, log?: Logger): Promise<void> {
    const normalizedErrorMessage = normalizeErrorMessage(params.error);
    const nextRetryCount = params.recognition.retry_count + 1;

    if (nextRetryCount <= config.RECOGNITIONS_MAX_RETRIES) {
      const backoff = calculateRetryBackoff(params.recognition.retry_count);
      log?.warn(
        { retryCount: nextRetryCount, maxRetries: config.RECOGNITIONS_MAX_RETRIES, delayMs: backoff.delayMilliseconds, reason: normalizedErrorMessage },
        "retrying",
      );
      // The task waits in the queue (`available_at`), not in this worker slot.
      await this.recognitionRepository.requeueRecognition({
        recognitionId: params.recognition.id,
        errorMessage: normalizedErrorMessage,
        backoff,
      });
      return;
    }

    log?.error(
      { retryCount: params.recognition.retry_count, maxRetries: config.RECOGNITIONS_MAX_RETRIES, reason: normalizedErrorMessage },
      "giving up",
    );
    await this.recognitionRepository.failRecognition({
      recognitionId: params.recognition.id,
      errorMessage: normalizedErrorMessage,
    });
  }
}
