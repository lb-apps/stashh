'use client';

import * as React from 'react';
import { ChevronDown } from 'lucide-react';
import { Glyph } from './Glyph';
import { ScopePill } from './ScopePill';

/** The chevron after the label, in px: smaller than a row chevron, at the label's weight. */
const CHEVRON = { size: 16, sm: 14, stroke: 2.75 } as const;

type FilterChipProps = Omit<React.ComponentPropsWithoutRef<'button'>, 'style' | 'children' | 'value'> & {
  /** What the chip filters by ("Neighbourhood"). */
  label: string;
  /** What it is set to ("Kadıköy +1"); none while the filter is off. */
  value?: string | null;
  /** Its sheet is open. */
  expanded?: boolean;
  /** `sm`: a bar's chip — smaller pill and label, the same 44px target. */
  size?: 'md' | 'sm';
  style?: React.CSSProperties;
};

/**
 * One filter, as a pill with a chevron: a tap opens its settings in a sheet.
 * Off, it names what it filters by; once set it turns glossy cobalt and shows
 * the setting instead, and a screen reader hears both. A filter that only
 * switches on and off is a `ScopePill`, no sheet.
 */
export function FilterChip({ label, value, expanded = false, size = 'md', ...rest }: FilterChipProps) {
  const on = value != null && value !== '';
  return (
    <ScopePill
      active={on}
      size={size}
      aria-pressed={undefined}
      aria-haspopup="dialog"
      aria-expanded={expanded}
      aria-label={on ? `${label}: ${value}` : undefined}
      {...rest}
    >
      {on ? value : label}
      <Glyph icon={ChevronDown} size={size === 'sm' ? CHEVRON.sm : CHEVRON.size} strokeWidth={CHEVRON.stroke} />
    </ScopePill>
  );
}
