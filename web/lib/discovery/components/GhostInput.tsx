'use client';

import * as React from 'react';

/**
 * Type per field size, the gap after a prefix, and the prefix underline.
 * `lg` is display type for a screen whose one job is the field; `sm` a form's
 * field (a list's title), with the tracking text that size takes.
 */
const FONT = {
  lg: { size: '52px', lineHeight: '56px', tracking: 'var(--tr-display)' },
  sm: { size: 'var(--fs-headline)', lineHeight: 'var(--lh-headline)', tracking: 'var(--tr-tight)' },
} as const;
const PREFIX_GAP = 12;
const PREFIX_RULE = 3;
/** A centred field is never narrower than this many characters. */
const MIN_CH = 6;

type GhostInputProps = Omit<React.ComponentProps<'input'>, 'style' | 'prefix' | 'size'> & {
  prefix?: React.ReactNode;
  size?: 'lg' | 'sm';
  align?: 'center' | 'left';
  /** Styles the row around the input (prefix and field), not the input itself. */
  style?: React.CSSProperties;
};

/**
 * A borderless field set in display type, for a screen whose one job is to
 * take a name or a link. Every input prop (`id`, `ref`, `onPaste`, …) reaches
 * the `<input>`.
 */
export function GhostInput({
  value,
  placeholder = 'First name',
  prefix,
  size = 'lg',
  align = 'center',
  style,
  ...inputProps
}: GhostInputProps) {
  const font = FONT[size];
  const text = typeof value === 'string' ? value : '';
  return (
    <div style={{ display: 'flex', alignItems: 'baseline', justifyContent: align === 'center' ? 'center' : 'flex-start', gap: PREFIX_GAP, ...style }}>
      {prefix ? (
        <span
          style={{
            fontFamily: 'var(--font-display)',
            fontSize: font.size,
            lineHeight: font.lineHeight,
            fontWeight: 'var(--fw-semibold)',
            letterSpacing: font.tracking,
            color: 'var(--text-primary)',
            borderBottom: `${PREFIX_RULE}px solid var(--text-primary)`,
          }}
        >
          {prefix}
        </span>
      ) : null}
      <input
        value={value}
        placeholder={placeholder}
        {...inputProps}
        style={{
          flex: align === 'center' ? '0 1 auto' : 1,
          width: align === 'center' ? `${Math.max((text || placeholder).length, MIN_CH)}ch` : '100%',
          minWidth: 0,
          border: 'none',
          background: 'transparent',
          // A ghost field has no edge of its own; the caret says where focus is, as in an iOS field.
          outline: 'none',
          boxShadow: 'none',
          padding: 0,
          textAlign: align,
          fontFamily: 'var(--font-display)',
          fontSize: font.size,
          lineHeight: font.lineHeight,
          fontWeight: 'var(--fw-semibold)',
          letterSpacing: font.tracking,
          color: 'var(--text-primary)',
        }}
      />
    </div>
  );
}

/**
 * A borderless multi-line field for prose (a list's description): body type,
 * `rows` lines tall from the start so it reads as room to write, not a line.
 * Every textarea prop reaches the `<textarea>`.
 */
export function GhostTextArea({ rows = 3, style, ...props }: Omit<React.ComponentProps<'textarea'>, 'style'> & { style?: React.CSSProperties }) {
  return (
    <textarea
      rows={rows}
      {...props}
      style={{
        display: 'block',
        width: '100%',
        minWidth: 0,
        border: 'none',
        background: 'transparent',
        outline: 'none',
        boxShadow: 'none',
        padding: 0,
        resize: 'none',
        fontFamily: 'var(--font-text)',
        fontSize: 'var(--fs-body)',
        lineHeight: 'var(--lh-body)',
        fontWeight: 'var(--fw-regular)',
        color: 'var(--text-primary)',
        ...style,
      }}
    />
  );
}
