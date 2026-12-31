import type { Recognition, RecognitionSource } from "../stashh/client.ts";

/**
 * Every word Stashh says in a DM, in Turkish. Discovery voice: plain, warm, "sen",
 * no emoji, no exclamation marks. Kept in one file so a second language is a copy
 * of this file, not a hunt through the code.
 */

/** What the person shared, so the reply names it the way they would. */
export type SourceKind = "reel" | "video" | "post" | "story";

const NOUN: Record<SourceKind, { nominative: string; locative: string; accusative: string }> = {
  reel: { nominative: "Reel", locative: "Reel'de", accusative: "Reel'i" },
  video: { nominative: "video", locative: "videoda", accusative: "videoyu" },
  post: { nominative: "gönderi", locative: "gönderide", accusative: "gönderiyi" },
  story: { nominative: "hikâye", locative: "hikâyede", accusative: "hikâyeyi" },
};

/** Where the shared thing lives; a "video" is a TikTok link. */
const platformOf = (kind: SourceKind) => (kind === "video" ? "TikTok" : "Instagram");

export function sourceKindOf(source: RecognitionSource): SourceKind {
  if (source.kind === "instagram_media") return source.format;
  if (/tiktok\.com/i.test(source.url)) return "video";
  if (/instagram\.com\/(?:[A-Za-z0-9._]+\/)?reels?\//i.test(source.url)) return "reel";
  return "post";
}

const ratingFormat = new Intl.NumberFormat("tr-TR", { minimumFractionDigits: 1, maximumFractionDigits: 1 });
const relativeFormat = new Intl.RelativeTimeFormat("tr-TR", { numeric: "always" });

/** "3 saat sonra", "40 dakika sonra": when the next free analysis comes back, rounded up. */
export function untilText(at: Date, now: Date): string {
  const minutes = Math.max(1, Math.ceil((at.getTime() - now.getTime()) / 60_000));
  return minutes < 60 ? relativeFormat.format(minutes, "minute") : relativeFormat.format(Math.ceil(minutes / 60), "hour");
}

export const copy = {
  found: (count: number, kind: SourceKind) => `Bu ${NOUN[kind].locative} ${count} mekân var, hepsini haritana ekledik.`,
  empty: (kind: SourceKind) =>
    `Bu ${NOUN[kind].locative} bir mekân bulamadık. Başka bir Reel gönder, içindekileri çıkaralım.`,
  failed: (kind: SourceKind) => `Bu ${NOUN[kind].accusative} okurken bir sorun çıktı. Birazdan tekrar gönderir misin?`,
  /** The reply for a failed recognition, worded from the backend's `error_code`. */
  failedBecause: (code: Recognition["error_code"], kind: SourceKind): string => {
    if (code === "private")
      return `Bu ${NOUN[kind].nominative} gizli bir hesaptan, açamadık. Herkese açık bir ${NOUN[kind].nominative} gönderirsen içindeki mekânları çıkarırız.`;
    if (code === "temporarily_unavailable")
      return `${platformOf(kind)} bu ${NOUN[kind].accusative} şu an bize açmıyor. Birkaç dakika sonra tekrar gönderir misin?`;
    return copy.failed(kind);
  },
  /**
   * A feed post shared in a DM reaches us as one of its pages; the model saw a venue in it whose
   * name is on the pages we were not given. The link is read whole.
   */
  postNeedsLink:
    "Instagram paylaşılan gönderinin bize yalnızca bir sayfasını gösteriyor ve o sayfada mekânın adı yok. Gönderinin linkini atarsan tüm sayfalarını okuyalım: gönderide Paylaş, sonra Bağlantıyı kopyala.",
  /** The same, when the page we got named some of the venues: they are saved, the rest may follow from the link. */
  foundSomeNeedsLink: (count: number) =>
    `Bu gönderide ${count} mekân bulduk, haritana ekledik. Instagram paylaşılan gönderinin bize yalnızca bir sayfasını gösteriyor, diğer mekânlar kalan sayfalarda olabilir. Gönderinin linkini atarsan tüm sayfalarını okuyalım: gönderide Paylaş, sonra Bağlantıyı kopyala.`,
  help: "Instagram'da gördüğün mekânları kaydedemiyorsun ya 😅 Bir Reel'i ya da postu arkadaşına atar gibi bana at, içindeki tüm mekânları bulup sana özel haritana koyayım. Sonra liste yap, şehre ya da türe göre filtrele, istediğin an buradan ulaş.",
  unsupported:
    "Bunu okuyamıyorum 😅 İçinde mekân geçen bir Reel, post ya da hikâye at, ya da bir Instagram / TikTok linki yapıştır; içindeki yerleri bulup haritana koyayım.",
  erased: "Stashh'teki verilerini sildik.",
  /**
   * A share with nothing left to pay for it (`RECOGNITION_QUOTA`): the day's free analyses are
   * used up and there are no credits. `until` is when the next free one comes back.
   */
  quotaReached: (limit: number | null, until: string | null) =>
    `Bugünkü ${limit === null ? "" : `${limit} `}ücretsiz analizin bitti, kredin de kalmadı 😅 ` +
    (until ? `Yenisi ${until} açılıyor. ` : "Yarın yenileri açılıyor. ") +
    "Kaydettiklerin haritanda duruyor.",
  /**
   * Free plan only, above the button to the paywall: what Premium changes, with Premium's daily
   * allowance when it could be read.
   */
  quotaPremium: (premiumLimit: number | null) =>
    `Beklemek istemezsen Premium'la ${premiumLimit === null ? "her gün çok daha fazla" : `günde ${premiumLimit}`} analiz yaparsın, istediğin an iptal edersin.`,
  /** The button to the paywall, through the person's sign-in link: the paywall's own button says the same. */
  seePremium: "Premium'a geç",
  /** After places paid for with a credit. */
  creditUsed: (left: number) => (left > 0 ? `Bunun için 1 kredi kullandık, ${left} kredin kaldı.` : "Bunun için son kredini kullandık."),
  /** With a fresh sign-in link, when someone writes "harita". */
  mapLink: "Kaydettiğin mekânlar haritanda. Bu link sadece sana özel, yedi gün içinde bir kez açılır.",
  /** The personal sign-in link to the web map. */
  openMyMap: "Haritanda aç",
  /** The reply to "uygulama", for someone with the iOS app. */
  appLink: "Dokun, Stashh giriş yapmış olarak açılsın. Bu link sadece sana özel.",
  openInApp: "Uygulamada aç",
  /** Quick replies under a finished recognition (`RECOGNITION_SUGGESTED_REPLIES`); the assistant takes the tap. */
  addToList: "Listeye koy",
  openMyMapQuick: "Haritamı aç",
  /** The assistant could not answer (backend down, model unavailable). */
  assistantUnavailable: "Şu an cevap veremiyorum, birazdan tekrar yazar mısın?",
  /** A card's link to the place on Google Maps. */
  openInMaps: "Google Maps'te aç",
  instagram: "Instagram",
  rating: (rating: number) => `★ ${ratingFormat.format(rating)}`,
} as const;
