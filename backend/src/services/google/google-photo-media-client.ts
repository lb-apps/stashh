import type { Logger } from "../../lib/logger.js";
import type { GoogleApiMeter, GoogleCallOptions } from "./usage.js";

export interface IGooglePhotoMediaClient {
  /** A photo's address at `maxWidth` (a Place Details Photos call); null when the call failed. */
  resolvePhotoUri(photoName: string, maxWidth?: number, options?: GoogleCallOptions): Promise<string | null>;
}

export class GooglePhotoMediaClient implements IGooglePhotoMediaClient {
  constructor(
    private readonly apiKey: string,
    private readonly meter: GoogleApiMeter,
    private readonly log?: Logger,
  ) {}

  async resolvePhotoUri(photoName: string, maxWidth = 400, options: GoogleCallOptions = {}): Promise<string | null> {
    const url = new URL(`https://places.googleapis.com/v1/${photoName}/media`);
    url.searchParams.set("key", this.apiKey);
    url.searchParams.set("maxWidthPx", String(maxWidth));
    url.searchParams.set("skipHttpRedirect", "true");

    const response = await fetch(url);
    if (!response.ok) {
      this.log?.debug({ photoName, status: response.status }, "photo URI resolve failed");
      return null;
    }
    if (!options.reserved) this.meter.count("place_details_photos");

    const data = (await response.json()) as { photoUri?: string };
    return data.photoUri ?? null;
  }
}
