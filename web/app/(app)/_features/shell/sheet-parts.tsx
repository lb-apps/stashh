"use client";

import * as React from "react";
import { ScreenBar } from "@/lib/discovery/components/Screen";
import { MicroLabel } from "@/lib/discovery/components/MicroLabel";
import { ScopePill } from "@/lib/discovery/components/ScopePill";
import { SectionHeader } from "@/lib/discovery/components/SectionHeader";
import { TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import type { SavedPlace } from "@/lib/stashh/types";
import type { KnownFact } from "../places/place-meta";
import { PlaceListRow } from "../places/place-row";
import { PlaceTile } from "../places/place-tile";
import { PagedList } from "./paged-list";

/**
 * The parts every sheet screen is built from, so a title, a section or a
 * stack of places is drawn one way everywhere: the title in the bar, the
 * scrolling body, and the two kinds of section. A section of content —
 * places, lists, neighbourhoods — takes a title (`ContentSection`); a form's
 * group or a field takes an uppercase label (`Section`).
 */

/**
 * The screen's title ("My places", "Filter"), in the navigation bar from the
 * start — centred, no large title, so the content gets the height — and an
 * optional grey line that opens the content under it.
 */
export function SheetTitle({ title, sub }: { title: string; sub?: React.ReactNode }) {
  return (
    <>
      <ScreenBar title={title} />
      {sub ? (
        <p className="ds-body-lg" style={{ margin: 0, padding: "var(--sp-4) var(--gutter) 0", color: TEXT_SECONDARY_STRONG }}>
          {sub}
        </p>
      ) : null}
    </>
  );
}

/**
 * The sheet's scrolling content: inset by the gutter, its blocks spaced by `gap`, clear of the footer's fade.
 * `end` is the room under the last block; a sheet that must fit one screen can take it down to the fade's own
 * height (`--sp-10`), and no further, or its last block sits under the fade. A short sheet that is one moment
 * rather than a list can `center` its blocks in the height the sheet has.
 */
export function SheetBody({
  children,
  gap = "var(--sp-10)",
  end = "var(--sp-12)",
  center = false,
}: {
  children: React.ReactNode;
  gap?: string;
  end?: string;
  center?: boolean;
}) {
  return (
    <div
      style={{
        display: "flex",
        flexDirection: "column",
        gap,
        padding: `var(--sp-4) var(--gutter) ${end}`,
        ...(center ? { flexGrow: 1, justifyContent: "center" } : null),
      }}
    >
      {children}
    </div>
  );
}

/** An uppercase label for a form's group or a field ("DISTANCE", "SETTINGS", "YOUR NOTE"). */
export function SectionLabel({ as = "h3", id, children }: { as?: "h2" | "h3"; id?: string; children: React.ReactNode }) {
  return (
    <MicroLabel as={as} id={id} style={{ margin: "0 0 var(--sp-5)" }}>
      {children}
    </MicroLabel>
  );
}

/** A labelled group of a form or a settings screen: its uppercase label, then its controls. */
export function Section({
  label,
  as,
  style,
  children,
}: {
  label: React.ReactNode;
  as?: "h2" | "h3";
  style?: React.CSSProperties;
  children: React.ReactNode;
}) {
  const id = React.useId();
  return (
    <section aria-labelledby={id} style={style}>
      <SectionLabel as={as} id={id}>
        {label}
      </SectionLabel>
      {children}
    </section>
  );
}

/** Place rows stacked with the row gap. `trailing` puts a control at the end of each row. */
export function PlaceRows({
  places,
  onOpen,
  trailing,
}: {
  places: SavedPlace[];
  onOpen: (place: SavedPlace) => void;
  trailing?: (place: SavedPlace) => React.ReactNode;
}) {
  return (
    <PagedList items={places} style={{ display: "flex", flexDirection: "column", gap: "var(--sp-6)" }}>
      {(place) => <PlaceListRow key={place.id} place={place} onOpen={onOpen} trailing={trailing?.(place)} />}
    </PagedList>
  );
}

/** Places as home's tiles, two to a row, in the order given; a long grid is drawn a page at a time. */
export function PlaceGrid({ places, onOpen, known }: { places: SavedPlace[]; onOpen: (place: SavedPlace) => void; known?: KnownFact }) {
  return (
    <PagedList items={places} style={{ display: "grid", gridTemplateColumns: "repeat(2, minmax(0, 1fr))", columnGap: "var(--sp-6)", rowGap: "var(--sp-9)" }}>
      {(place) => <PlaceTile key={place.id} place={place} onOpen={onOpen} variant="grid" known={known} />}
    </PagedList>
  );
}

/** A line of grey helper text standing in for an empty section. */
export function QuietNote({ children }: { children: React.ReactNode }) {
  return (
    <p className="ds-caption" style={{ margin: 0, color: TEXT_SECONDARY_STRONG }}>
      {children}
    </p>
  );
}

/**
 * A section of content: the heavy title (a button with a chevron when
 * `onMore` is set), its count, then the content. Under a screen's own title
 * it is an `h3`.
 */
export function ContentSection({
  title,
  meta,
  onMore,
  as,
  style,
  children,
}: {
  title: string;
  meta?: string;
  onMore?: () => void;
  as?: "h2" | "h3";
  style?: React.CSSProperties;
  children: React.ReactNode;
}) {
  return (
    <section style={{ display: "flex", flexDirection: "column", gap: "var(--sp-6)", ...style }}>
      <SectionHeader title={title} meta={meta} onClick={onMore} as={as} />
      {children}
    </section>
  );
}

/**
 * Choices as wrapping pills; a chosen one is glossy cobalt. One of many or
 * several at once — the caller says which are on and what a tap does.
 */
export function ChoicePills<V extends string>({
  options,
  isOn,
  onPick,
}: {
  options: Array<{ value: V; label: string }>;
  isOn: (value: V) => boolean;
  onPick: (value: V) => void;
}) {
  return (
    <div style={{ display: "flex", flexWrap: "wrap", gap: "var(--sp-5)" }}>
      {options.map((o) => (
        <ScopePill key={o.value} active={isOn(o.value)} onClick={() => onPick(o.value)}>
          {o.label}
        </ScopePill>
      ))}
    </div>
  );
}
