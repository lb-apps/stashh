/** Copy for a page of places (a category's, the newest saves) and its filter sheets. */
export const categoryCopy = {
  en: {
    filters: "Filters",
    openNow: "Open now",
    noMatch: "No places match these filters.",
    /** How many places the page lists, under its chips. */
    places: (n: string, count: number) => (count === 1 ? "1 place" : `${n} places`),
    /** Each filter's chip and its sheet's title. */
    params: { category: "Category", district: "Neighbourhood", price: "Price", rating: "Rating", visit: "Been there" },
    /** A set list filter (neighbourhoods, categories) on its chip: the first one, and how many more. */
    districts: (first: string, more: number) => (more ? `${first} +${more}` : first),
    anyRating: "Any",
    atLeast: (rating: string) => `${rating}+`,
  },
  tr: {
    filters: "Filtreler",
    openNow: "Şimdi açık",
    noMatch: "Bu filtrelere uyan mekan yok.",
    places: (n: string) => `${n} mekan`,
    params: { category: "Kategori", district: "Semt", price: "Fiyat", rating: "Puan", visit: "Ziyaret" },
    districts: (first: string, more: number) => (more ? `${first} +${more}` : first),
    anyRating: "Hepsi",
    atLeast: (rating: string) => `${rating}+`,
  },
};
