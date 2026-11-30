'use client';

import * as React from 'react';
import { animate, motion, useMotionValue, useMotionValueEvent, useReducedMotion, type AnimationPlaybackControls } from 'motion/react';
import { project } from '../momentum';
import { lengthToken, motionToken } from '../token-values';
import { useElementSize } from '../use-element-size';
import { scrollEdge } from './Screen';

/** The heights a sheet rests at, smallest first: its header alone, about half the screen, nearly all of it. */
export type Detent = 'peek' | 'half' | 'full';
const ORDER: readonly Detent[] = ['peek', 'half', 'full'];

/** A press travels this far (px) before it is a drag; less, and it stays a tap. */
const SLOP = 8;
/** Pointer samples older than this (ms) don't count toward the release velocity. */
const VELOCITY_WINDOW = 100;
/** A pause this long (ms) between wheel events ends a trackpad or wheel gesture. */
const WHEEL_END = 140;
/** How long (s) flicked content takes to coast to a stop. */
const COAST_DURATION = 0.9;

/** The further past an end, the less the sheet follows — Apple's rubber band. */
function rubberband(overshoot: number, dimension: number, constant = 0.55): number {
  return (overshoot * dimension * constant) / (dimension + constant * Math.abs(overshoot));
}

/** One gesture's running account: where the sheet would be without the rubber band, and what it has moved. */
interface Travel {
  raw: number;
  sheetMoved: boolean;
  scrolled: boolean;
}

interface PointerGesture extends Travel {
  pointerId: number;
  /** `sheet`: the grabber or header moves the sheet alone. `content`: the sheet first, then the content. */
  mode: 'sheet' | 'content';
  startY: number;
  lastY: number;
  dragging: boolean;
  samples: Array<{ y: number; t: number }>;
}

interface WheelGesture extends Travel {
  /** Scrolling up lowers the sheet only in a gesture that began with the content at its top — not a scroll's momentum. */
  fromTop: boolean;
}

/**
 * Discovery's bottom sheet over a full-screen map, the way Apple Maps holds a
 * place card. It rests at `peek` (its header), `half` or `full`, and opens at
 * `half`.
 *
 * One interactive model for a finger, a trackpad and a wheel, as UIKit's sheet:
 * moving the content up first raises the sheet under the finger, and once it is
 * `full` the same gesture goes on scrolling the content. Moving it down scrolls
 * the content back to its top first, and only then does the sheet follow. The
 * grabber and `SheetHeader` move the sheet alone. Nothing moves on its own:
 * only on release does the sheet settle on the detent its momentum projects
 * to (a spring carrying the release velocity), and content flicked at `full`
 * coasts to a stop; a trackpad's own momentum arrives as wheel events, so after
 * one the sheet settles on the nearest detent. Past either end the sheet
 * rubber-bands. A press that never travels stays a tap.
 *
 * It reports what it covers every frame, for the map to keep its logo and
 * attribution in view.
 */
export function DetentSheet({
  initialDetent = 'half',
  half = 0.5,
  topInset,
  onCoverChange,
  children,
  'aria-label': ariaLabel,
}: {
  initialDetent?: Detent;
  /** The share of the screen the sheet covers at `half`. */
  half?: number;
  /** Space (px) kept above the sheet at `full`, so a floating bar's buttons stay over the map. */
  topInset?: number;
  /** What the sheet covers (px from the bottom), every frame. */
  onCoverChange?: (coveredPx: number) => void;
  /** `SheetHeader`, then the content. */
  children?: React.ReactNode;
  'aria-label'?: string;
}) {
  const reduceMotion = useReducedMotion();
  const [containerRef, container] = useElementSize<HTMLDivElement>();
  const [grabberRef, grabber] = useElementSize<HTMLDivElement>();
  const [safeAreaRef, safeArea] = useElementSize<HTMLDivElement>();
  const [headerHeight, setHeaderHeight] = React.useState(0);
  const sectionRef = React.useRef<HTMLElement>(null);
  const contentRef = React.useRef<HTMLDivElement>(null);
  const y = useMotionValue(0);
  /** The content's scroll position while the sheet drives it. */
  const scroll = useMotionValue(0);
  const [detent, setDetent] = React.useState<Detent>(initialDetent);
  const placed = React.useRef(false);
  const sheetMotion = React.useRef<AnimationPlaybackControls | null>(null);
  const scrollMotion = React.useRef<AnimationPlaybackControls | null>(null);
  const pointer = React.useRef<PointerGesture | null>(null);
  const wheel = React.useRef<WheelGesture | null>(null);
  const wheelEnd = React.useRef<number | undefined>(undefined);
  /** When the last wheel event anywhere came, and who the gesture it belongs to started on. */
  const lastWheel = React.useRef({ at: Number.NEGATIVE_INFINITY, owner: 'elsewhere' as 'sheet' | 'elsewhere' });
  /** The press became a drag (or caught coasting content): its click must not open what is under it. */
  const swallowClick = React.useRef(false);

  const height = container?.height ?? 0;
  const offsets = React.useMemo(() => {
    const full = topInset ?? lengthToken('--sheet-top-inset');
    const halfOffset = Math.max(full, height * (1 - half));
    // At `peek` the header sits whole above the home indicator.
    const peek = Math.max(halfOffset, height - (grabber?.height ?? 0) - headerHeight - (safeArea?.height ?? 0));
    return { peek, half: halfOffset, full } satisfies Record<Detent, number>;
  }, [height, half, topInset, grabber, headerHeight, safeArea]);

  useMotionValueEvent(y, 'change', (latest) => onCoverChange?.(Math.max(0, height - latest)));
  useMotionValueEvent(scroll, 'change', (latest) => {
    if (contentRef.current) contentRef.current.scrollTop = latest;
  });

  const settleTo = React.useCallback(
    (next: Detent, velocity = 0) => {
      setDetent(next);
      sheetMotion.current?.stop();
      // A thrown sheet lands with a touch of give; a sheet set down settles flat.
      const { duration } = motionToken('--dur-sheet', '--ease-out');
      sheetMotion.current = animate(
        y,
        offsets[next],
        reduceMotion ? motionToken('--dur', '--ease-out') : { type: 'spring', bounce: velocity ? 0.12 : 0, duration, velocity },
      );
      return sheetMotion.current;
    },
    [offsets, reduceMotion, y],
  );

  /** On release: the detent nearest to where the sheet's momentum would carry it. `velocity` is px/s, downward positive. */
  const settleNearest = (velocity: number) => {
    const projected = y.get() + project(velocity);
    const nearest = ORDER.reduce((best, d) => (Math.abs(projected - offsets[d]) < Math.abs(projected - offsets[best]) ? d : best), detent);
    settleTo(nearest, velocity);
  };

  // A new layout re-places the sheet at its detent: at once the first time (the screen is arriving
  // anyway), gliding after. A detent change animates from where it was asked for, not from here.
  const place = React.useEffectEvent(() => {
    if (placed.current) return settleTo(detent);
    placed.current = true;
    y.set(offsets[detent]);
    onCoverChange?.(Math.max(0, height - offsets[detent]));
    return null;
  });
  React.useEffect(() => {
    if (!container) return;
    const placing = place();
    return () => placing?.stop();
  }, [container, offsets]);

  const maxScroll = () => {
    const content = contentRef.current;
    return content ? Math.max(0, content.scrollHeight - content.clientHeight) : 0;
  };

  /** Shows the sheet at `raw`, rubber-banding past `full` and `peek`. */
  const showSheetAt = (raw: number) => {
    const { full, peek } = offsets;
    y.set(raw < full ? full - rubberband(full - raw, height) : raw > peek ? peek + rubberband(raw - peek, height) : raw);
  };

  /**
   * Moves the content up by `rise` px (down when negative): up raises the sheet
   * to `full` first, then scrolls; down scrolls back to the top first, then
   * lowers the sheet — if `canLower`.
   */
  const flow = (travel: Travel, rise: number, canLower: boolean) => {
    if (rise > 0) {
      const take = Math.min(rise, Math.max(0, travel.raw - offsets.full));
      if (take) {
        travel.raw -= take;
        showSheetAt(travel.raw);
        travel.sheetMoved = true;
      }
      const left = rise - take;
      if (left > 0) {
        scroll.set(Math.min(maxScroll(), scroll.get() + left));
        travel.scrolled = true;
      }
    } else if (rise < 0) {
      const take = Math.min(-rise, scroll.get());
      if (take) {
        scroll.set(scroll.get() - take);
        travel.scrolled = true;
      }
      const left = -rise - take;
      if (left > 0 && canLower) {
        travel.raw += left;
        showSheetAt(travel.raw);
        travel.sheetMoved = true;
      }
    }
  };

  /** Stops whatever is moving and reads where things are — a gesture always starts from what is on screen. */
  const catchMotion = () => {
    const coasting = Boolean(scrollMotion.current);
    sheetMotion.current?.stop();
    scrollMotion.current?.stop();
    scrollMotion.current = null;
    scroll.set(contentRef.current?.scrollTop ?? 0);
    return coasting;
  };

  const atRest = () => ORDER.some((d) => Math.abs(y.get() - offsets[d]) < 0.5);

  const begin = (event: React.PointerEvent, mode: PointerGesture['mode']) => {
    if (event.button !== 0 || pointer.current) return;
    // A touch that stops coasting content is only that, as on iOS: it opens nothing.
    swallowClick.current = catchMotion();
    // Followed on the window until it lifts: a mouse can leave the sheet mid-drag, and a lost
    // release would leave the gesture open.
    const onMove = (next: PointerEvent) => move(next);
    const onEnd = (next: PointerEvent) => {
      if (next.pointerId !== event.pointerId) return;
      window.removeEventListener('pointermove', onMove);
      window.removeEventListener('pointerup', onEnd);
      window.removeEventListener('pointercancel', onEnd);
      end(next);
    };
    window.addEventListener('pointermove', onMove);
    window.addEventListener('pointerup', onEnd);
    window.addEventListener('pointercancel', onEnd);
    pointer.current = {
      pointerId: event.pointerId,
      mode,
      startY: event.clientY,
      lastY: event.clientY,
      dragging: false,
      raw: y.get(),
      sheetMoved: false,
      scrolled: false,
      samples: [{ y: event.clientY, t: event.timeStamp }],
    };
  };

  const move = (event: PointerEvent) => {
    const gesture = pointer.current;
    if (!gesture || gesture.pointerId !== event.pointerId) return;
    if (!gesture.dragging) {
      const travelled = event.clientY - gesture.startY;
      if (Math.abs(travelled) < SLOP) return;
      gesture.dragging = true;
      swallowClick.current = true;
      // Tracking starts at the slop's edge, so the distance past it moves things at once.
      gesture.lastY = gesture.startY + Math.sign(travelled) * SLOP;
      if (sectionRef.current?.isConnected) sectionRef.current.setPointerCapture(event.pointerId);
    }
    const rise = gesture.lastY - event.clientY;
    gesture.lastY = event.clientY;
    gesture.samples.push({ y: event.clientY, t: event.timeStamp });
    if (gesture.samples.length > 8) gesture.samples.shift();
    if (gesture.mode === 'sheet') {
      gesture.raw -= rise;
      showSheetAt(gesture.raw);
      gesture.sheetMoved = true;
    } else {
      flow(gesture, rise, true);
    }
  };

  const end = (event: PointerEvent) => {
    const gesture = pointer.current;
    if (!gesture || gesture.pointerId !== event.pointerId) return;
    pointer.current = null;
    if (!gesture.dragging) return;
    const recent = gesture.samples.filter((s) => event.timeStamp - s.t <= VELOCITY_WINDOW);
    const first = recent[0];
    const last = recent.at(-1);
    const elapsed = first && last ? last.t - first.t : 0;
    // px/s the content was moving up when the finger let go.
    const rising = first && last && elapsed > 0 ? ((first.y - last.y) / elapsed) * 1000 : 0;
    const atFull = Math.abs(y.get() - offsets.full) < 0.5;
    if (gesture.mode === 'content' && atFull && gesture.scrolled) {
      // Coasts to where Apple's projection puts it, carrying the release velocity, and stops at the ends.
      const target = Math.min(maxScroll(), Math.max(0, scroll.get() + project(rising)));
      scrollMotion.current = animate(scroll, target, {
        ...(reduceMotion ? motionToken('--dur', '--ease-out') : { type: 'spring', bounce: 0, duration: COAST_DURATION, velocity: rising }),
        onComplete: () => {
          scrollMotion.current = null;
        },
      });
    } else {
      settleNearest(-rising);
    }
  };

  /**
   * A wheel or trackpad gesture belongs to where it started, as a browser latches a scroll: one that
   * starts on the sheet stays the sheet's even once the sheet has moved out from under the pointer —
   * the map under it never sees it — and one that starts on the map stays the map's.
   */
  const onWheel = React.useEffectEvent((event: WheelEvent) => {
    const over = sectionRef.current?.contains(event.target as Node) ?? false;
    const continuing = event.timeStamp - lastWheel.current.at < WHEEL_END;
    lastWheel.current = { at: event.timeStamp, owner: continuing ? lastWheel.current.owner : over ? 'sheet' : 'elsewhere' };
    if (lastWheel.current.owner !== 'sheet') return;
    event.preventDefault();
    event.stopPropagation();
    // A pinch over the sheet moves nothing.
    if (event.ctrlKey) return;
    const unit = event.deltaMode === 1 ? 16 : event.deltaMode === 2 ? height : 1;
    const rise = event.deltaY * unit;
    let gesture = wheel.current;
    if (!gesture) {
      catchMotion();
      gesture = wheel.current = { raw: y.get(), sheetMoved: false, scrolled: false, fromTop: scroll.get() <= 0 };
    }
    flow(gesture, rise, gesture.fromTop);
    window.clearTimeout(wheelEnd.current);
    // A trackpad delivers its own momentum as wheel events, so once they stop the sheet settles where it
    // stands — projecting again would count the momentum twice.
    wheelEnd.current = window.setTimeout(() => {
      wheel.current = null;
      if (!atRest()) settleNearest(0);
    }, WHEEL_END);
  });

  // On the window, capturing and not passive: it sees a gesture's every event before the map can,
  // wherever the pointer has drifted.
  React.useEffect(() => {
    const listener = (event: WheelEvent) => onWheel(event);
    window.addEventListener('wheel', listener, { passive: false, capture: true });
    return () => {
      window.removeEventListener('wheel', listener, { capture: true });
      window.clearTimeout(wheelEnd.current);
    };
  }, []);

  const context = { beginSheet: (event: React.PointerEvent) => begin(event, 'sheet'), setHeaderHeight };

  return (
    <div ref={containerRef} style={{ position: 'absolute', inset: 0, pointerEvents: 'none' }}>
      {/* Measures the home indicator's inset; a frame cannot set env(), so the preview sets the variable. */}
      <div
        ref={safeAreaRef}
        aria-hidden="true"
        style={{ position: 'absolute', bottom: 0, width: 0, height: 'var(--safe-area-bottom, env(safe-area-inset-bottom))', visibility: 'hidden' }}
      />
      <motion.section
        ref={sectionRef}
        aria-label={ariaLabel}
        onClickCapture={(event) => {
          if (!swallowClick.current) return;
          swallowClick.current = false;
          event.preventDefault();
          event.stopPropagation();
        }}
        style={{
          y,
          position: 'absolute',
          left: 0,
          right: 0,
          top: 0,
          height: Math.max(0, height - offsets.full),
          display: 'flex',
          flexDirection: 'column',
          pointerEvents: 'auto',
          touchAction: 'none',
          background: 'var(--surface-card)',
          borderTopLeftRadius: 'var(--r-sheet)',
          borderTopRightRadius: 'var(--r-sheet)',
          boxShadow: 'var(--sh-sheet)',
          visibility: container ? 'visible' : 'hidden',
        }}
      >
        <div
          ref={grabberRef}
          onPointerDown={(event) => begin(event, 'sheet')}
          style={{ flex: '0 0 auto', display: 'grid', placeItems: 'center', padding: 'var(--sp-5) 0 var(--sp-3)', cursor: 'grab' }}
        >
          <span
            aria-hidden="true"
            style={{ width: 'var(--grabber-w)', height: 'var(--grabber-h)', borderRadius: 'var(--r-pill)', background: 'var(--grey-300)' }}
          />
        </div>
        <SheetContext value={context}>
          {/* Scrolled by the sheet's own gestures, never natively, so a scroll can hand over to the sheet mid-gesture. */}
          <div
            ref={contentRef}
            onPointerDown={(event) => begin(event, 'content')}
            className="ds-scroll-hide"
            style={{ flex: '1 1 auto', minHeight: 0, display: 'flex', flexDirection: 'column', overflowY: 'hidden' }}
          >
            {children}
          </div>
        </SheetContext>
      </motion.section>
    </div>
  );
}

const SheetContext = React.createContext<{ beginSheet: (event: React.PointerEvent) => void; setHeaderHeight: (height: number) => void }>({
  beginSheet: () => {},
  setHeaderHeight: () => {},
});

/**
 * Pinned to the top of the sheet while its content scrolls, and a handle that
 * moves the sheet alone at every detent; at `peek` it is all that shows. Put
 * the screen's title here. A control inside it keeps its own pointer.
 */
export function SheetHeader({ children, style }: { children: React.ReactNode; style?: React.CSSProperties }) {
  const { beginSheet, setHeaderHeight } = React.use(SheetContext);
  const [ref, size] = useElementSize<HTMLDivElement>();
  const measured = size?.height ?? 0;
  React.useEffect(() => setHeaderHeight(measured), [measured, setHeaderHeight]);

  return (
    <div
      ref={ref}
      onPointerDown={(event) => {
        if ((event.target as HTMLElement).closest('button, a, input, textarea, [role="button"]')) return;
        // The content under it would start a scroll; the header moves the sheet instead.
        event.stopPropagation();
        beginSheet(event);
      }}
      style={{
        position: 'sticky',
        top: 0,
        zIndex: 1,
        flex: '0 0 auto',
        paddingInline: 'var(--gutter)',
        background: 'var(--surface-card)',
        ...style,
      }}
    >
      {children}
      <div aria-hidden="true" style={scrollEdge('down')} />
    </div>
  );
}
