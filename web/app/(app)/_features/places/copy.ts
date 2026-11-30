/** Copy for the place cards, tiles and rows. */
export const placeCopy = {
  en: {
    open: "Open",
    closed: "Closed",
    /** Spoken name of the star rating. */
    rated: (rating: string) => `Rated ${rating}`,
    /** …and with the number of reviews it rests on. */
    ratedWithCount: (rating: string, count: string) => `Rated ${rating}, ${count} reviews`,
    /** Google's price level as currency marks. A relative scale, so one mark serves every city. */
    priceMark: "$",
    priceLabel: (level: number) => `Price level ${level} of 4`,
  },
  tr: {
    open: "Açık",
    closed: "Kapalı",
    rated: (rating: string) => `${rating} puan`,
    ratedWithCount: (rating: string, count: string) => `${rating} puan, ${count} değerlendirme`,
    priceMark: "₺",
    priceLabel: (level: number) => `Fiyat seviyesi 4 üzerinden ${level}`,
  },
};
