"use client";

import * as React from "react";

/** How many items a long list draws at first, and adds each time the reader nears its end. */
const PAGE = 20;
/** How far before the end, in px, the next page is drawn: early enough that scrolling never meets the gap. */
const AHEAD = 800;

/**
 * A long list drawn a page at a time — infinite scroll over a list already in
 * hand: the first page, then the next as the reader scrolls within reach of
 * the end. The data is whole (counts and filters read all of it); only the
 * tiles and their photos wait until they are near. `style` lays the items out
 * (a grid, a column); `children` draws one, with its key.
 */
export function PagedList<T>({ items, style, children }: { items: T[]; style: React.CSSProperties; children: (item: T) => React.ReactNode }) {
  const [shown, setShown] = React.useState(PAGE);
  const end = React.useRef<HTMLSpanElement>(null);
  const more = items.length > shown;

  // Whether the end is in reach is a fact of the scroll position, not state of ours. Observed again after every
  // page, so a page that still leaves the end in reach is followed by the next straight away.
  React.useEffect(() => {
    const node = end.current;
    if (!more || !node) return;
    const observer = new IntersectionObserver((entries) => {
      if (entries.some((entry) => entry.isIntersecting)) setShown((count) => count + PAGE);
    });
    observer.observe(node);
    return () => observer.disconnect();
  }, [more, shown]);

  return (
    <div style={{ position: "relative", ...style }}>
      {items.slice(0, shown).map(children)}
      {more ? (
        // Out of the layout: the last `AHEAD` px of the list (all of a shorter one). A band, not a point, so a fling
        // that jumps past a point between two frames still lands inside it.
        <span
          ref={end}
          aria-hidden="true"
          style={{ position: "absolute", left: 0, width: 1, top: `max(0px, calc(100% - ${AHEAD}px))`, bottom: 0, pointerEvents: "none" }}
        />
      ) : null}
    </div>
  );
}
