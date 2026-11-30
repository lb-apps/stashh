'use client';

import * as React from 'react';
import { createPortal } from 'react-dom';

/** Room above a page's content: the safe area under a notch, never less than the token. */
export const SCREEN_TOP = 'max(env(safe-area-inset-top), var(--sp-8))';

/**
 * A screen's title for the navigation bar above it. `shown`: the bar shows it —
 * once the large title has scrolled out of view, or from the start on an
 * `inline` screen, which has none and whose bar title is its heading.
 */
export type NavTitle = { title: string; shown: boolean; inline?: boolean } | null;

interface ScreenScope {
  /**
   * `page`: the root screen, its header pinned. `sheet`: a `PageSheet`; `push`: a screen pushed on a
   * `NavigationStack` — both under a navigation bar that takes the large title over once it scrolls away.
   */
  mode: 'page' | 'sheet' | 'push';
  /** Height (px) of a floating bar over the content's top; the content starts under it. */
  topInset: number;
  scrollToTop: () => void;
  scrollRoot: React.RefObject<HTMLDivElement | null>;
  setNavTitle: (title: NavTitle) => void;
  /** Where a floating bar docks a screen's controls under its title (`ScreenBar`); none without such a bar. */
  barSlot: HTMLElement | null;
  /** Where a floating bar takes a screen's own item at its end, across from back (`ScreenBar`'s `trailing`). */
  barTrailing: HTMLElement | null;
  /** Content has scrolled up under the top: pinned chrome shows its edge only then. */
  under: boolean;
  /** The screen's content runs under its bar from the start (`useBarOverContent`): the bar's items go on glass. */
  setBarGlass: (glass: boolean) => void;
}

const noop = () => {};
const ScreenContext = React.createContext<ScreenScope>({
  mode: 'page',
  topInset: 0,
  scrollToTop: noop,
  scrollRoot: { current: null },
  setNavTitle: noop,
  barSlot: null,
  barTrailing: null,
  under: false,
  setBarGlass: noop,
});

/**
 * The height (px) of the floating bar over a pushed screen. Content starts
 * under it; a hero that should run up to the very top (a map, a photo) pulls
 * itself up by this much, and the bar's glass buttons float over it.
 */
export function useScreenTopInset(): number {
  return React.use(ScreenContext).topInset;
}

/**
 * Says the screen's content runs under its floating bar from the start — a map,
 * a photo — so the bar draws its items on glass circles, which read over it.
 * Elsewhere they are bare glyphs on white.
 */
export function useBarOverContent(): void {
  const { setBarGlass } = React.use(ScreenContext);
  React.useEffect(() => {
    setBarGlass(true);
    return () => setBarGlass(false);
  }, [setBarGlass]);
}

/** Scrolls the screen's content back to its top — for a screen that swaps what it shows in place. */
export function useScreenScroll(): () => void {
  return React.use(ScreenContext).scrollToTop;
}

/**
 * The scrolling content of a page, a page sheet or a pushed screen, and what
 * `ScreenHeader` and `useScreenScroll` need to know about it. Used by `Screen`,
 * `PageSheet` and `NavigationStack`.
 */
export function ScreenScroll({
  mode,
  topInset = 0,
  setNavTitle = noop,
  barSlot = null,
  barTrailing = null,
  onUnder,
  setBarGlass = noop,
  children,
}: {
  mode: ScreenScope['mode'];
  /** A floating bar's height (px): the content starts under it and scrolls beneath it. */
  topInset?: number;
  setNavTitle?: (title: NavTitle) => void;
  barSlot?: HTMLElement | null;
  barTrailing?: HTMLElement | null;
  /** Hears when content goes under the top and when it comes back: a host's bar shows its edge only between. */
  onUnder?: (under: boolean) => void;
  /** Hears whether the screen's content runs under the bar from the start (`useBarOverContent`). */
  setBarGlass?: (glass: boolean) => void;
  children?: React.ReactNode;
}) {
  const scrollRoot = React.useRef<HTMLDivElement>(null);
  const scrollToTop = React.useCallback(() => scrollRoot.current?.scrollTo({ top: 0 }), []);
  const [under, setUnder] = React.useState(false);
  const report = React.useEffectEvent((next: boolean) => {
    setUnder(next);
    onUnder?.(next);
  });

  // Whether content is under the top is a fact of the scroll container, read as it scrolls.
  React.useEffect(() => {
    const root = scrollRoot.current;
    if (!root) return;
    let last: boolean | null = null;
    const sync = () => {
      const next = root.scrollTop > 0;
      if (next === last) return;
      last = next;
      report(next);
    };
    sync();
    root.addEventListener('scroll', sync, { passive: true });
    return () => root.removeEventListener('scroll', sync);
  }, []);

  const scope = React.useMemo(
    () => ({ mode, topInset, scrollToTop, scrollRoot, setNavTitle, barSlot, barTrailing, under, setBarGlass }),
    [mode, topInset, scrollToTop, setNavTitle, barSlot, barTrailing, under, setBarGlass],
  );
  return (
    <ScreenContext value={scope}>
      {/* The platform's own scroll indicator stays: it shows while the page moves, as on any iOS screen. */}
      <div
        ref={scrollRoot}
        style={{
          flex: '1 1 auto',
          minHeight: 0,
          display: 'flex',
          flexDirection: 'column',
          overflowY: 'auto',
          overscrollBehavior: 'contain',
          WebkitOverflowScrolling: 'touch',
        }}
      >
        {topInset ? <div aria-hidden="true" style={{ flex: '0 0 auto', height: topInset }} /> : null}
        {children}
      </div>
    </ScreenContext>
  );
}

/**
 * The full-page screen everything else is presented over: a white surface over
 * the whole viewport whose content scrolls. It renders `ScreenHeader` (pinned),
 * its content, and optionally `ScreenFooter` (pinned primary action).
 */
export function Screen({ children, 'aria-label': ariaLabel }: { children?: React.ReactNode; 'aria-label'?: string }) {
  return (
    <section
      aria-label={ariaLabel}
      style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column', background: 'var(--surface-card)' }}
    >
      <div aria-hidden="true" style={{ flex: '0 0 auto', height: SCREEN_TOP }} />
      <ScreenScroll mode="page">{children}</ScreenScroll>
    </section>
  );
}

/**
 * The scroll edge's fade, as [position %, cover]: eased, not linear — a linear
 * fade stops at a visible line where it meets the content.
 */
const EDGE_EASE: ReadonlyArray<readonly [number, number]> = [
  [0, 1],
  [19, 0.738],
  [34, 0.541],
  [47, 0.382],
  [56.5, 0.278],
  [65, 0.194],
  [73, 0.126],
  [80.2, 0.075],
  [86.1, 0.042],
  [91, 0.021],
  [95.2, 0.008],
  [98.2, 0.002],
  [100, 0],
];
const EDGE_STOPS = EDGE_EASE.map(([at, cover]) => `color-mix(in srgb, var(--surface-card) ${Math.round(cover * 1000) / 10}%, transparent) ${at}%`).join(', ');

/** Soft scroll edge (Apple's): content dissolves into the screen under pinned chrome, with no line where it starts. */
export function scrollEdge(direction: 'down' | 'up'): React.CSSProperties {
  return {
    position: 'absolute',
    insetInline: 0,
    [direction === 'down' ? 'top' : 'bottom']: '100%',
    height: 'var(--sp-10)',
    background: `linear-gradient(to ${direction === 'down' ? 'bottom' : 'top'}, ${EDGE_STOPS})`,
    pointerEvents: 'none',
  };
}

/**
 * The screen's title and controls. On a page it stays pinned while the content
 * scrolls under it, softened by the scroll edge once anything is under it. In a page sheet or a pushed screen it scrolls away under the
 * navigation bar, which then shows `navTitle` instead — Apple's large title.
 */
export function ScreenHeader({ children, navTitle, style }: { children: React.ReactNode; navTitle?: string; style?: React.CSSProperties }) {
  const { mode, topInset, scrollRoot, setNavTitle, under } = React.use(ScreenContext);
  const ref = React.useRef<HTMLDivElement>(null);
  const inSheet = mode !== 'page';

  // Whether the header is still in view is a fact of the scroll container, not state of ours.
  React.useEffect(() => {
    const header = ref.current;
    const root = scrollRoot.current;
    if (!inSheet || !navTitle || !header || !root) return;
    const observer = new IntersectionObserver(
      (entries) => {
        const entry = entries.at(-1);
        if (entry) setNavTitle({ title: navTitle, shown: !entry.isIntersecting });
      },
      // Gone once it is under a floating bar, not only once it leaves the scroll area.
      { root, rootMargin: `${-topInset}px 0px 0px 0px` },
    );
    observer.observe(header);
    return () => {
      observer.disconnect();
      setNavTitle(null);
    };
  }, [inSheet, navTitle, topInset, scrollRoot, setNavTitle]);

  return (
    <div
      ref={ref}
      style={{
        position: inSheet ? 'relative' : 'sticky',
        top: 0,
        zIndex: 1,
        flex: '0 0 auto',
        paddingInline: 'var(--gutter)',
        background: 'var(--surface-card)',
        ...style,
      }}
    >
      {children}
      {/* The soft edge, once content scrolls under the pinned header — at rest there is nothing under it to soften. */}
      {inSheet || !under ? null : <div aria-hidden="true" style={scrollEdge('down')} />}
    </div>
  );
}

/**
 * A pushed screen or a page sheet titled in its navigation bar from the start,
 * with no large title — iOS's inline title, so the content gets the height. The
 * bar's title is the screen's heading. `children` dock under the title as part
 * of the bar (iOS's bar palette: filter chips), so they stay put as the
 * content scrolls; the bar takes its surface once content goes under it (the host hears that from `ScreenScroll`).
 * Without a floating bar to dock in, they stand where this is. `trailing` is
 * the screen's own bar item, at the end across from back (a pushed screen's).
 */
export function ScreenBar({ title, trailing, children }: { title: string; trailing?: React.ReactNode; children?: React.ReactNode }) {
  const { setNavTitle, barSlot, barTrailing } = React.use(ScreenContext);

  React.useEffect(() => {
    setNavTitle({ title, shown: true, inline: true });
    return () => setNavTitle(null);
  }, [title, setNavTitle]);

  const docked = children == null ? null : <div style={{ paddingInline: 'var(--gutter)', paddingBottom: 'var(--sp-4)', pointerEvents: 'auto' }}>{children}</div>;
  return (
    <>
      {trailing != null && barTrailing ? createPortal(trailing, barTrailing) : null}
      {docked == null ? null : barSlot ? createPortal(docked, barSlot) : docked}
    </>
  );
}

/** Pinned under the content, above the home indicator: the screen's one primary action. */
export function ScreenFooter({ children }: { children: React.ReactNode }) {
  return (
    <div
      style={{
        position: 'sticky',
        bottom: 0,
        zIndex: 1,
        marginTop: 'auto',
        paddingTop: 'var(--sp-6)',
        paddingInline: 'var(--gutter)',
        // Clear of the home indicator, and a step more so the action does not sit on the screen's edge.
        paddingBottom: 'calc(max(var(--safe-area-bottom, env(safe-area-inset-bottom)), var(--sp-7)) + var(--sp-4))',
        background: 'var(--surface-card)',
      }}
    >
      <div aria-hidden="true" style={scrollEdge('up')} />
      {children}
    </div>
  );
}
