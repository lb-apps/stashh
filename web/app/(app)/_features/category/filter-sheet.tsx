"use client";

import * as React from "react";
import { BottomSheet } from "@/lib/discovery/components/BottomSheet";
import { Button } from "@/lib/discovery/components/Button";
import { CloseButton } from "@/lib/discovery/components/NavigationBar";
import { SegmentedControl } from "@/lib/discovery/components/SegmentedControl";
import { Sheet } from "@/lib/discovery/components/Sheet";
import { useCopy, useIntlLocale, useT } from "@/lib/i18n/provider";
import { formatCount, formatPriceLevel, formatRating } from "@/lib/stashh/format";
import type { VisitFilter } from "@/lib/stashh/selectors";
import { filterCopy } from "../filter/copy";
import { placeCopy } from "../places/copy";
import { ChoicePills } from "../shell/sheet-parts";
import { categoryCopy } from "./copy";
import { cleared, isSet, RATING_FLOORS, toggled, type FilterOptions, type FilterParam, type GridFilters } from "./filters";

const VISITS: readonly VisitFilter[] = ["all", "togo", "been"];

/**
 * One filter of a page of places, in a bottom sheet: its name, Clear once it
 * is set, and its choices. The choices are a draft — the page behind stays as
 * it is — until the button under them applies them; it says how many places
 * they leave. Closing the sheet any other way drops them.
 */
export function GridFilterSheet({
  param,
  options,
  draft,
  onDraft,
  shown,
  onApply,
  onClose,
}: {
  param: FilterParam;
  options: FilterOptions;
  /** The page's filters with the choices made here so far. */
  draft: GridFilters;
  onDraft: (draft: GridFilters) => void;
  /** Places the draft leaves. */
  shown: number;
  /** Applies the draft and closes the sheet. */
  onApply: () => void;
  onClose: () => void;
}) {
  const t = useT();
  const copy = useCopy(categoryCopy);
  const filter = useCopy(filterCopy);
  const place = useCopy(placeCopy);
  const locale = useIntlLocale();
  const title = copy.params[param];

  const choices = (() => {
    switch (param) {
      case "category":
        return (
          <ChoicePills
            options={options.categories.map((category) => ({ value: category, label: t.categories[category] }))}
            isOn={(category) => draft.categories.includes(category)}
            onPick={(category) => onDraft({ ...draft, categories: toggled(draft.categories, category) })}
          />
        );
      case "district":
        return (
          <ChoicePills
            options={options.districts.map((name) => ({ value: name, label: name }))}
            isOn={(name) => draft.districts.includes(name)}
            onPick={(name) => onDraft({ ...draft, districts: toggled(draft.districts, name) })}
          />
        );
      case "price":
        return (
          <ChoicePills
            options={options.prices.map((level) => ({ value: String(level), label: formatPriceLevel(level, place.priceMark) ?? "" }))}
            isOn={(level) => draft.prices.includes(Number(level))}
            onPick={(level) => onDraft({ ...draft, prices: toggled(draft.prices, Number(level)) })}
          />
        );
      case "rating":
        return (
          <SegmentedControl
            onWhite
            aria-label={title}
            options={[
              { value: "any", label: copy.anyRating },
              ...RATING_FLOORS.map((floor) => ({ value: String(floor), label: copy.atLeast(formatRating(floor, locale)) })),
            ]}
            value={draft.minRating == null ? "any" : String(draft.minRating)}
            onChange={(next) => onDraft({ ...draft, minRating: next === "any" ? null : Number(next) })}
          />
        );
      case "visit":
        return (
          <SegmentedControl
            onWhite
            aria-label={title}
            options={VISITS.map((visit) => ({ value: visit, label: filter.visit[visit] }))}
            value={draft.visit}
            onChange={(next) => onDraft({ ...draft, visit: VISITS.find((visit) => visit === next) ?? "all" })}
          />
        );
    }
  })();

  return (
    <BottomSheet aria-label={title} onClose={onClose}>
      <Sheet
        style={{
          display: "flex",
          flexDirection: "column",
          maxHeight: "calc(100dvh - var(--sp-12))",
          paddingBottom: "max(var(--safe-area-bottom, env(safe-area-inset-bottom)), var(--sp-7))",
        }}
      >
        <div style={{ display: "flex", alignItems: "center", gap: "var(--sp-4)", padding: "var(--sp-2) 0 var(--sp-7)" }}>
          <h2 className="ds-headline" style={{ flex: 1, minWidth: 0, margin: 0 }}>
            {title}
          </h2>
          {isSet(draft, param) ? (
            <Button variant="ghost" size="sm" onClick={() => onDraft(cleared(draft, param))}>
              {filter.clear}
            </Button>
          ) : null}
          <CloseButton label={t.common.close} onClick={onClose} />
        </div>
        <div data-sheet-body style={{ flex: "0 1 auto", minHeight: 0, overflowY: "auto", overscrollBehavior: "contain" }}>
          {choices}
        </div>
        <Button
          variant="primary"
          size="lg"
          shape="pill"
          fullWidth
          disabled={shown === 0}
          onClick={onApply}
          style={{ flex: "0 0 auto", marginTop: "var(--sp-9)" }}
        >
          {shown === 0 ? filter.nothingMatches : filter.show(formatCount(shown, locale), shown)}
        </Button>
      </Sheet>
    </BottomSheet>
  );
}
