import type { ApiPaginationMeta } from "../../http/types.js";
import type { Logger } from "../../lib/logger.js";
import { buildPaginationMeta, decodeOffsetCursor } from "../../lib/pagination.js";
import { googleBillingMonth } from "../../services/google/usage.js";
import type { Json } from "../../types/database.js";
import { categoryGroup, type CategoryGroup } from "../places/mapper.js";
import type { IPlacePhotos, KeptPhoto } from "../places/photos.js";
import type { IPlaceRefresher } from "../places/refresh.js";
import type { BrowsedPlaceRow, PlaceRow, PlacesRepository } from "../places/repository.js";
import { placeTips, type PlaceTip } from "../places/tips.js";
import type { PartnerBrowseQuery } from "./types.js";

/** A photo Stashh keeps for the place, with the credit Google asks for wherever it shows. */
export interface PartnerPhotoDto {
  url: string;
  /** The size of the file `url` serves, in pixels. */
  width: number | null;
  height: number | null;
  author_name: string | null;
  author_uri: string | null;
  from_venue: boolean;
}

/** One place as stored: raw data a partner builds its own pages from. No Stashh text. */
export interface PartnerPlaceDto {
  id: string;
  google_place_id: string | null;
  name: string;
  category: string | null;
  category_group: CategoryGroup;
  types: Json | null;
  address: string | null;
  short_formatted_address: string | null;
  district: string | null;
  city: string | null;
  country: string | null;
  location: Json | null;
  rating: number | null;
  rating_count: number | null;
  price_level: number | null;
  business_status: string | null;
  opening_hours: Json | null;
  utc_offset_minutes: number | null;
  google_maps_uri: string | null;
  website_url: string | null;
  phone_number: string | null;
  instagram_username: string | null;
  google_details_refreshed_at: string | null;
  /** What posts recommend there, as Stashh shows it (`placeTips`). */
  tips: PlaceTip[];
  photos: PartnerPhotoDto[];
}

/** A place a partner's editor can choose: enough to pick it, then read it by id. */
export interface PartnerBrowsedPlaceDto {
  id: string;
  name: string;
  category: string | null;
  category_group: CategoryGroup;
  location: Json | null;
  rating: number | null;
  rating_count: number | null;
  business_status: string | null;
  saves: number;
  distance_m: number;
}

function toPartnerPhoto(photo: KeptPhoto): PartnerPhotoDto {
  return {
    url: photo.url,
    width: photo.width,
    height: photo.height,
    author_name: photo.author_name,
    author_uri: photo.author_uri,
    from_venue: photo.from_venue,
  };
}

export function toPartnerPlace(row: PlaceRow, photos: KeptPhoto[]): PartnerPlaceDto {
  return {
    id: row.id,
    google_place_id: row.google_place_id,
    name: row.name,
    category: row.category,
    category_group: categoryGroup(row.category, row.types),
    types: row.types,
    address: row.address,
    short_formatted_address: row.short_formatted_address,
    district: row.district,
    city: row.city,
    country: row.country,
    location: row.location,
    rating: row.rating,
    rating_count: row.rating_count,
    price_level: row.price_level,
    business_status: row.business_status,
    opening_hours: row.opening_hours,
    utc_offset_minutes: row.utc_offset_minutes,
    google_maps_uri: row.google_maps_uri,
    website_url: row.website_url,
    phone_number: row.phone_number,
    instagram_username: row.instagram_username,
    google_details_refreshed_at: row.google_details_refreshed_at,
    tips: placeTips(row.recommendations),
    photos: photos.map(toPartnerPhoto),
  };
}

function toBrowsedPlace(row: BrowsedPlaceRow): PartnerBrowsedPlaceDto {
  return {
    id: row.id,
    name: row.name,
    category: row.category,
    category_group: categoryGroup(row.category, row.types),
    location: row.location,
    rating: row.rating,
    rating_count: row.rating_count,
    business_status: row.business_status,
    saves: Number(row.saves),
    distance_m: Math.round(row.distance_m),
  };
}

/**
 * What Stashh gives a partner site (MYD Guides): raw place data and the place's tips, read server
 * to server. A tip is the analyzer's sentence about a post, never the post's own words.
 */
export class PartnerPlacesService {
  /** The photo fill running behind an earlier response; one at a time, so no photo is bought twice. */
  private filling: Promise<void> | null = null;
  /**
   * Google's month (`YYYY-MM`) in which the photo limit was reached: until it ends, the fill does not
   * start, so no photo list is asked for that could not be bought.
   */
  private photoLimitReachedIn: string | null = null;

  constructor(
    private readonly repo: Pick<PlacesRepository, "getPlacesByIds" | "browsePlaces" | "reserveGoogleApiCalls">,
    private readonly refresher: Pick<IPlaceRefresher, "refreshForPartner">,
    private readonly photos: Pick<IPlacePhotos, "keptOf" | "fill">,
    /** Place Details Photos calls a month, the ones made for people included; 0 turns the fill off. */
    private readonly photoMonthlyLimit: number,
    private readonly log: Logger,
    private readonly now: () => Date = () => new Date(),
  ) {}

  /**
   * The places asked for, in the order asked; an unknown id is left out. Served as stored; behind
   * the response their Google data is refreshed and their photos kept, within the monthly limits, so
   * a later read has them.
   */
  async getPlaces(placeIds: string[]): Promise<PartnerPlaceDto[]> {
    const ids = [...new Set(placeIds)];
    const rows = await this.repo.getPlacesByIds(ids);
    const byId = new Map(rows.map((row) => [row.id, row]));
    const found = ids.flatMap((id) => {
      const row = byId.get(id);
      return row ? [row] : [];
    });
    const photos = await this.photos.keptOf(found.map((row) => row.id));
    this.keepCurrent(found);
    return found.map((row) => toPartnerPlace(row, photos.get(row.id) ?? []));
  }

  /** Places near a point, nearest or most saved first. Reads stored rows only: never calls Google. */
  async browse(query: PartnerBrowseQuery): Promise<{ data: PartnerBrowsedPlaceDto[]; pagination: ApiPaginationMeta }> {
    const offset = decodeOffsetCursor(query.cursor);
    const rows = await this.repo.browsePlaces({
      latitude: query.latitude,
      longitude: query.longitude,
      radiusM: query.radius_m,
      categories: query.category,
      sort: query.sort,
      limit: query.limit + 1,
      offset,
    });
    return {
      data: rows.slice(0, query.limit).map(toBrowsedPlace),
      pagination: buildPaginationMeta(query.limit, offset, rows.length),
    };
  }

  private keepCurrent(places: PlaceRow[]): void {
    if (places.length === 0) return;
    this.refresher.refreshForPartner(places.map((place) => place.id));
    if (this.photoMonthlyLimit <= 0 || this.filling) return;
    const month = googleBillingMonth(this.now());
    if (this.photoLimitReachedIn === month) return;
    this.filling = this.fillPhotos(places, month)
      .catch((err: unknown) => {
        this.log.warn({ err }, "partner places' photos not filled");
      })
      .finally(() => {
        this.filling = null;
      });
  }

  /** Each place's missing photos in turn, until the month's photo limit is reached. */
  private async fillPhotos(places: PlaceRow[], month: string): Promise<void> {
    let spent = false;
    const reserve = async (wanted: number): Promise<number> => {
      const granted = await this.repo.reserveGoogleApiCalls("place_details_photos", wanted, this.photoMonthlyLimit);
      if (granted < wanted) {
        spent = true;
        this.photoLimitReachedIn = month;
        this.log.info({ month, limit: this.photoMonthlyLimit }, "photo limit reached; partner photos wait for next month");
      }
      return granted;
    };
    for (const place of places) {
      if (spent) break;
      if (!place.google_place_id) continue;
      await this.photos.fill({ id: place.id, google_place_id: place.google_place_id, name: place.name }, reserve);
    }
  }
}
