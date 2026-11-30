/** Copy for the live map's own controls and the map screen's sheet. */
export const mapCopy = {
  en: {
    recenter: "Show my location",
    places: (n: string, count: number) => (count === 1 ? "1 place" : `${n} places`),
  },
  tr: {
    recenter: "Konumumu göster",
    places: (n: string) => `${n} mekan`,
  },
};
