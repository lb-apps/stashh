'use client';

import * as React from 'react';
import { ChevronLeft, X, type LucideIcon } from 'lucide-react';
import { GlassButton } from './Glass';
import { IconButton } from './IconButton';
import { Glyph } from './Glyph';
import { scrollEdge, type NavTitle } from './Screen';

/**
 * The bar on top of a page sheet or a pushed screen: a button at each end
 * (back is a plain chevron, close a glass circle) and, once the screen's large title has scrolled away — or from the start
 * on a screen without one — that title inline in the middle. On a sheet the bar is solid and, once content scrolls
 * under it, content dissolves into it through the soft scroll edge. A `floating` bar is clear, iOS 26's:
 * content runs under it, only its buttons and title take touches, and whoever
 * hosts it draws the edge.
 */
export function NavigationBar({
  title,
  titleId,
  leading,
  trailing,
  floating = false,
  edge = false,
  onPointerDown,
  style,
}: {
  title: NavTitle;
  /** Names the dialog or region the bar belongs to. */
  titleId: string;
  leading?: React.ReactNode;
  trailing?: React.ReactNode;
  floating?: boolean;
  /** Content is under a solid bar: it shows its soft scroll edge. At rest, nothing. */
  edge?: boolean;
  /** A page sheet starts its drag-to-dismiss here. */
  onPointerDown?: (event: React.PointerEvent) => void;
  style?: React.CSSProperties;
}) {
  const item = (node: React.ReactNode) => <span style={{ display: 'flex', pointerEvents: 'auto' }}>{node ?? null}</span>;
  return (
    <div
      onPointerDown={onPointerDown}
      style={{
        position: 'relative',
        zIndex: 2,
        flex: '0 0 auto',
        display: 'grid',
        gridTemplateColumns: 'var(--hit-min) minmax(0, 1fr) var(--hit-min)',
        alignItems: 'center',
        gap: 'var(--sp-4)',
        padding: 'var(--sp-5) var(--sp-7) var(--sp-4)',
        background: floating ? 'transparent' : 'var(--surface-card)',
        pointerEvents: floating ? 'none' : undefined,
        ...style,
      }}
    >
      {item(leading)}
      {/* A large title is read where it stands, and this copy only names the dialog or region; an inline title is the heading. */}
      <span
        id={titleId}
        aria-hidden={title?.inline ? undefined : 'true'}
        role={title?.inline ? 'heading' : undefined}
        aria-level={title?.inline ? 2 : undefined}
        // iOS's inline title: 17 semibold, a step under a headline.
        className="ds-label"
        style={{
          color: 'var(--text-primary)',
          textAlign: 'center',
          whiteSpace: 'nowrap',
          overflow: 'hidden',
          textOverflow: 'ellipsis',
          opacity: title?.shown ? 1 : 0,
          transition: 'opacity var(--dur-fast) var(--ease-out)',
        }}
      >
        {title?.title}
      </span>
      {item(trailing)}
      {floating || !edge ? null : <div aria-hidden="true" style={scrollEdge('down')} />}
    </div>
  );
}

/** Closes a page sheet — an icon in a glass circle, as every iOS 26 bar item is. */
export function CloseButton({ label, onClick }: { label: string; onClick: () => void }) {
  return (
    <GlassButton shape="circle" label={label} onClick={onClick}>
      <Glyph icon={X} />
    </GlassButton>
  );
}

/** The back chevron, in px: a bar's leading glyph, heavier than a row's. */
const BACK = { size: 26, stroke: 2.5 } as const;

/**
 * A bar item drawn as its glyph alone, as iOS's plain bar buttons are: no
 * circle, the 44px target kept, the glyph on the content's edge at its end of
 * the bar (`start`: leading, `end`: trailing).
 */
export function PlainBarButton({
  icon,
  label,
  onClick,
  edge,
  size = 22,
  strokeWidth,
}: {
  icon: LucideIcon;
  label: string;
  onClick: () => void;
  edge: 'start' | 'end';
  size?: number;
  strokeWidth?: number;
}) {
  // The glyph sits centred in its 44px target; the target moves out by the difference so the glyph meets the edge.
  const out = `calc((var(--hit-min) - ${size}px) / 2)`;
  return (
    <IconButton
      variant="plain"
      label={label}
      onClick={onClick}
      style={{ color: 'var(--text-primary)', marginInlineStart: edge === 'start' ? `calc(-1 * ${out})` : out }}
    >
      <Glyph icon={icon} size={size} strokeWidth={strokeWidth} />
    </IconButton>
  );
}

/**
 * Goes back one screen on a navigation stack, without the previous title: the
 * chevron alone on white, in a glass circle over a screen whose content runs
 * under the bar (a map), where a bare glyph would not read.
 */
export function BackButton({ label, onClick, glass = false }: { label: string; onClick: () => void; glass?: boolean }) {
  if (glass) {
    return (
      <GlassButton shape="circle" label={label} onClick={onClick}>
        <Glyph icon={ChevronLeft} />
      </GlassButton>
    );
  }
  return <PlainBarButton icon={ChevronLeft} label={label} onClick={onClick} edge="start" size={BACK.size} strokeWidth={BACK.stroke} />;
}
