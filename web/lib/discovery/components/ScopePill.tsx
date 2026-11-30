'use client';

import * as React from 'react';
import { BUTTON_RESET, usePressable } from '../use-pressable';

/** The `sm` pill's height, in px: drawn smaller, its target still `--hit-min` tall. */
const SM_HEIGHT = 36;

type ScopePillProps = Omit<React.ComponentPropsWithoutRef<'button'>, 'style'> & {
  active: boolean;
  /** `sm`: a smaller pill and label (a bar's filter chips); the target stays 44px. */
  size?: 'md' | 'sm';
  /** Leading glyph, drawn in the label colour. */
  icon?: React.ReactNode;
  style?: React.CSSProperties;
};

/**
 * One of the home scope chips (All · Saved · Lists · Nearby): a 44px pill,
 * glossy cobalt when active, grey-100 otherwise. A toggle, so it reports
 * `aria-pressed`.
 */
export function ScopePill({ active, size = 'md', icon = null, children, style, ...rest }: ScopePillProps) {
  const press = usePressable<HTMLButtonElement>(rest);
  const sm = size === 'sm';
  const pill: React.CSSProperties = {
    display: 'inline-flex',
    alignItems: 'center',
    gap: sm ? 'var(--sp-2)' : 'var(--sp-3)',
    height: sm ? SM_HEIGHT : 'var(--hit-min)',
    padding: sm ? '0 var(--sp-6)' : '0 var(--sp-7)',
    borderRadius: 'var(--r-pill)',
    background: active ? 'var(--fill-primary)' : 'var(--surface-sunken-on-white)',
    color: active ? 'var(--text-on-brand)' : 'var(--text-primary)',
    boxShadow: 'var(--gloss-top)',
    fontFamily: 'var(--font-display)',
    fontSize: sm ? 'var(--fs-caption)' : 'var(--fs-label)',
    lineHeight: sm ? 'var(--lh-caption)' : 'var(--lh-label)',
    fontWeight: 'var(--fw-semibold)',
    letterSpacing: 'var(--tr-tight)',
    whiteSpace: 'nowrap',
  };
  const content = (
    <>
      {icon ? <span style={{ display: 'flex', alignItems: 'center' }}>{icon}</span> : null}
      {children}
    </>
  );
  return (
    <button
      type="button"
      aria-pressed={active}
      {...rest}
      {...press.handlers}
      style={
        sm
          ? // The button is the 44px target; the pill drawn inside it is smaller.
            { ...BUTTON_RESET, display: 'inline-flex', alignItems: 'center', flex: '0 0 auto', height: 'var(--hit-min)', borderRadius: 'var(--r-pill)', ...press.style, ...style }
          : { ...BUTTON_RESET, ...pill, flex: '0 0 auto', ...press.style, ...style }
      }
    >
      {sm ? <span style={pill}>{content}</span> : content}
    </button>
  );
}
