"use client";

import * as React from "react";
import type { LucideIcon } from "lucide-react";
import { Glyph } from "@/lib/discovery/components/Glyph";
import { BUTTON_RESET, usePressable } from "@/lib/discovery/use-pressable";

/**
 * A round icon button: on its own a grey disc; `plain` draws only the glyph, for
 * inside the search field. `dot` marks it as on (a filter is applied).
 */
export function CircleButton({
  icon,
  label,
  dot = false,
  plain = false,
  onClick,
}: {
  icon: LucideIcon;
  label: string;
  dot?: boolean;
  plain?: boolean;
  onClick: () => void;
}) {
  const press = usePressable<HTMLButtonElement>({}, "var(--press-scale-tight)");
  return (
    <button
      type="button"
      aria-label={label}
      onClick={onClick}
      {...press.handlers}
      style={{
        ...BUTTON_RESET,
        position: "relative",
        display: "grid",
        placeItems: "center",
        flex: "0 0 auto",
        width: "var(--hit-min)",
        height: "var(--hit-min)",
        borderRadius: "var(--r-circle)",
        background: plain ? "transparent" : "var(--surface-sunken-on-white)",
        color: "var(--text-primary)",
        ...press.style,
      }}
    >
      <Glyph icon={icon} />
      {dot ? (
        <span
          aria-hidden="true"
          style={{
            position: "absolute",
            top: "var(--sp-3)",
            right: "var(--sp-3)",
            width: "var(--sp-4)",
            height: "var(--sp-4)",
            borderRadius: "var(--r-circle)",
            background: "var(--cobalt-500)",
            // A ring in the colour behind the button, so the dot reads as cut out of it.
            boxShadow: `0 0 0 var(--sp-1) ${plain ? "var(--surface-field-on-white)" : "var(--surface-sunken-on-white)"}`,
          }}
        />
      ) : null}
    </button>
  );
}

/** The dashed tile's disc and edge, in px, as the design draws its "New list". */
const DASHED = { disc: 34, edge: 2 } as const;

/**
 * Starts something the section is still waiting for — a first list, the
 * reader's position: the design's dashed tile, a cobalt glyph on a grey disc
 * and the label beside it, across the section.
 */
export function DashedTile({ icon, label, disabled = false, onClick }: { icon: LucideIcon; label: string; disabled?: boolean; onClick: () => void }) {
  const press = usePressable<HTMLButtonElement>();
  return (
    <button
      type="button"
      disabled={disabled}
      onClick={onClick}
      {...press.handlers}
      style={{
        ...BUTTON_RESET,
        display: "flex",
        alignItems: "center",
        gap: "var(--sp-5)",
        width: "100%",
        minHeight: "var(--hit-min)",
        padding: "var(--sp-4) var(--sp-6)",
        borderRadius: "var(--r-field)",
        border: `${DASHED.edge}px dashed var(--grey-300)`,
        textAlign: "left",
        cursor: disabled ? "default" : "pointer",
        opacity: disabled ? 0.4 : 1,
        ...press.style,
      }}
    >
      <span
        aria-hidden="true"
        style={{
          display: "grid",
          placeItems: "center",
          flex: "0 0 auto",
          width: DASHED.disc,
          height: DASHED.disc,
          borderRadius: "var(--r-circle)",
          background: "var(--grey-100)",
          color: "var(--cobalt-500)",
        }}
      >
        <Glyph icon={icon} />
      </span>
      <span
        style={{
          minWidth: 0,
          overflow: "hidden",
          textOverflow: "ellipsis",
          whiteSpace: "nowrap",
          fontFamily: "var(--font-display)",
          fontSize: "var(--fs-body)",
          lineHeight: "var(--lh-label)",
          fontWeight: "var(--fw-bold)",
          letterSpacing: "var(--tr-tight)",
          color: "var(--text-primary)",
        }}
      >
        {label}
      </span>
    </button>
  );
}
