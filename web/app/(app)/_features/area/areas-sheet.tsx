"use client";

import * as React from "react";
import { ScreenBar } from "@/lib/discovery/components/Screen";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount } from "@/lib/stashh/format";
import { usePlaces } from "@/lib/stashh/queries";
import { neighbourhoods } from "@/lib/stashh/selectors";
import { homeCopy } from "../home/copy";
import { MapCredit, NeighbourhoodTile } from "../home/neighbourhood-tile";
import { SheetBody } from "../shell/sheet-parts";
import { useOpenArea } from "./use-open-area";

/**
 * Every neighbourhood with saved places, pushed from home's Neighbourhoods
 * header, titled in its bar: home's map tiles two to a row, the most saved
 * first, each opening its own page. Static maps carry no credit of their own, so Mapbox's sits under them.
 */
export function AreasSheet() {
  const copy = useCopy(homeCopy);
  const locale = useIntlLocale();
  const openArea = useOpenArea("areas");
  const places = usePlaces().data;
  const areas = React.useMemo(() => (places ? neighbourhoods(places) : []), [places]);
  const n = (count: number) => formatCount(count, locale);

  return (
    <>
      <ScreenBar title={copy.neighbourhoods} />
      {areas.length ? (
        <SheetBody gap="var(--sp-6)">
          <div style={{ display: "grid", gridTemplateColumns: "repeat(2, minmax(0, 1fr))", gap: "var(--sp-6)" }}>
            {areas.map((area) => (
              <NeighbourhoodTile
                key={area.name}
                area={area}
                variant="grid"
                meta={copy.spots(n(area.count), area.count)}
                label={`${area.name}, ${copy.spots(n(area.count), area.count)}`}
                onOpen={() => openArea(area.name, area.count)}
              />
            ))}
          </div>
          <MapCredit />
        </SheetBody>
      ) : null}
    </>
  );
}
