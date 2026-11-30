'use client';

import * as React from 'react';
import {
  AnimatePresence,
  animate,
  motion,
  motionValue,
  useMotionValue,
  usePresence,
  useReducedMotion,
  useTransform,
  type MotionValue,
} from 'motion/react';
import { project } from '../momentum';
import { motionToken } from '../token-values';
import { useElementSize } from '../use-element-size';
import { BackButton, NavigationBar } from './NavigationBar';
import { ScreenScroll, scrollEdge, type NavTitle } from './Screen';

/** How far (%) a covered screen slides left under the one pushed over it — UIKit's parallax. */
const PARALLAX = 30;
/** How dark a covered screen gets, as a share of the scrim. */
const DIM = 0.4;
/** The strip (px) along the left edge where a drag takes the screen back; narrower than the gutter, so content stays tappable. */
const EDGE = 20;
/** A drag shorter than this (px) is still a tap. */
const SLOP = 10;
/** Pointer samples older than this (ms) don't count toward the release velocity. */
const VELOCITY_WINDOW = 100;

export interface StackScreen {
  key: React.Key;
  /** The screen's name while its large title is in view (the bar shows none then). */
  label?: string;
  /** The screen: `ScreenHeader` (with a `navTitle`) and its content. */
  content: React.ReactNode;
}

/**
 * The page and the screens pushed onto it, the way a UIKit navigation stack
 * moves: a pushed screen slides in from the right while the one under it
 * slides a third of the way left and dims; going back reverses it. A drag from
 * the left edge takes the screen back under the finger, and its release
 * velocity decides whether it goes or stays. Every move starts from where the
 * screens are on screen, so a push or a pop can be caught mid-flight.
 *
 * `screens` are bottom to top; `onPop(depth)` asks to drop the screen at
 * `depth` and everything above it. Covered screens keep their scroll and take
 * no input. With reduced motion, screens cross-fade in place.
 */
export function NavigationStack({
  root,
  screens,
  onPop,
  backLabel = 'Back',
}: {
  root: React.ReactNode;
  screens: StackScreen[];
  onPop: (depth: number) => void;
  /** The back button's accessible name. */
  backLabel?: string;
}) {
  // How far each layer is covered by the one over it (0–1): layer 0 is the page, layer d + 1 the screen at depth d.
  const [covers] = React.useState(() => new Map<number, MotionValue<number>>());
  const cover = (layer: number) => {
    let value = covers.get(layer);
    if (!value) covers.set(layer, (value = motionValue(0)));
    return value;
  };

  return (
    <div style={{ position: 'absolute', inset: 0, overflow: 'hidden', isolation: 'isolate', background: 'var(--surface-card)' }}>
      <Layer cover={cover(0)} covered={screens.length > 0}>
        {root}
      </Layer>
      <AnimatePresence>
        {screens.map((screen, depth) => (
          <PushedScreen
            key={screen.key}
            label={screen.label}
            under={cover(depth)}
            cover={cover(depth + 1)}
            covered={depth < screens.length - 1}
            backLabel={backLabel}
            onBack={() => onPop(depth)}
          >
            {screen.content}
          </PushedScreen>
        ))}
      </AnimatePresence>
    </div>
  );
}

/** The page at the bottom of the stack: it parallaxes and dims as a screen covers it. */
function Layer({ cover, covered, children }: { cover: MotionValue<number>; covered: boolean; children: React.ReactNode }) {
  const reduceMotion = useReducedMotion();
  const x = useTransform(cover, (c) => (reduceMotion ? '0%' : `${-PARALLAX * c}%`));
  return (
    <motion.div inert={covered} style={{ position: 'absolute', inset: 0, x }}>
      {children}
      <Dim cover={cover} />
    </motion.div>
  );
}

/** The shade over a covered screen, deepening as the screen over it comes in. */
function Dim({ cover }: { cover: MotionValue<number> }) {
  const reduceMotion = useReducedMotion();
  const opacity = useTransform(cover, (c) => (reduceMotion ? 0 : c * DIM));
  return (
    <motion.div
      aria-hidden="true"
      style={{ position: 'absolute', inset: 0, zIndex: 3, background: 'var(--scrim)', opacity, pointerEvents: 'none' }}
    />
  );
}

/**
 * One pushed screen. `shown` is how far it has come in (0 off to the right, 1
 * in place); the screen under it is covered by exactly that much, so one value
 * drives both through a push, a pop and a drag.
 */
function PushedScreen({
  label,
  under,
  cover,
  covered,
  backLabel,
  onBack,
  children,
}: {
  label?: string;
  /** The cover of the screen under this one, which this one drives. */
  under: MotionValue<number>;
  /** This screen's own cover, driven by the screen pushed over it. */
  cover: MotionValue<number>;
  covered: boolean;
  backLabel: string;
  onBack: () => void;
  children: React.ReactNode;
}) {
  const reduceMotion = useReducedMotion();
  const [isPresent, safeToRemove] = usePresence();
  const shown = useMotionValue(0);
  const x = useTransform(() => (reduceMotion ? '0%' : `${(1 - shown.get()) * 100 - PARALLAX * cover.get()}%`));
  const opacity = useTransform(shown, (s) => (reduceMotion ? s : 1));
  /** The velocity (in `shown` per second) a swipe back let go with, for the pop to carry on from. */
  const releaseVelocity = React.useRef(0);
  const sectionRef = React.useRef<HTMLElement>(null);
  const openerRef = React.useRef<HTMLElement | null>(null);
  const titleId = React.useId();
  const [navTitle, setNavTitle] = React.useState<NavTitle>(null);
  const [barRef, bar] = useElementSize<HTMLDivElement>();
  /** Where the screen docks controls under the bar's title (`ScreenBar`): a node, so it is state, set as it mounts. */
  const [barSlot, setBarSlot] = React.useState<HTMLDivElement | null>(null);
  /** Where the screen puts its own bar item, across from back (`ScreenBar`'s `trailing`). */
  const [barTrailing, setBarTrailing] = React.useState<HTMLSpanElement | null>(null);
  /** Content has gone under the bar: the bar takes its surface and edge — at rest it has neither. */
  const [solid, setSolid] = React.useState(false);
  /** The screen's content runs under the bar from the start: back goes on glass. */
  const [glass, setGlass] = React.useState(false);

  const transition = React.useCallback(
    (velocity = 0) => {
      if (reduceMotion) return motionToken('--dur', '--ease-out');
      // Critically damped: a push settles without overshoot, as UIKit's does.
      return { type: 'spring' as const, bounce: 0, duration: motionToken('--dur-sheet', '--ease-out').duration, velocity };
    },
    [reduceMotion],
  );

  // The screen under this one is covered exactly as far as this one is shown.
  React.useEffect(() => shown.on('change', (value) => under.set(value)), [shown, under]);

  // In while present, out once popped — each from wherever the screen is now.
  React.useEffect(() => {
    if (isPresent) {
      const controls = animate(shown, 1, transition());
      return () => controls.stop();
    }
    const controls = animate(shown, 0, transition(releaseVelocity.current));
    releaseVelocity.current = 0;
    // Pushed again before it was gone: the pop was interrupted, the screen stays.
    let interrupted = false;
    controls.then(() => {
      if (!interrupted) safeToRemove?.();
    });
    return () => {
      interrupted = true;
      controls.stop();
    };
  }, [isPresent, safeToRemove, shown, transition]);

  // Focus is a DOM fact: it moves onto the screen when it is pushed, back to what pushed it when it goes.
  React.useEffect(() => {
    const section = sectionRef.current;
    const active = document.activeElement;
    if (active instanceof HTMLElement && !section?.contains(active)) openerRef.current = active;
    section?.focus({ preventScroll: true });
    return () => {
      const opener = openerRef.current;
      if (opener?.isConnected) opener.focus({ preventScroll: true });
    };
  }, []);

  const swipe = useEdgeSwipe({
    disabled: covered || !isPresent || !!reduceMotion,
    shown,
    onRelease: (velocity, back) => {
      if (back) {
        releaseVelocity.current = velocity;
        onBack();
      } else {
        animate(shown, 1, transition(velocity));
      }
    },
  });

  return (
    <motion.section
      ref={sectionRef}
      tabIndex={-1}
      inert={covered || !isPresent}
      aria-labelledby={navTitle ? titleId : undefined}
      aria-label={navTitle ? undefined : label}
      style={{
        position: 'absolute',
        inset: 0,
        display: 'flex',
        flexDirection: 'column',
        background: 'var(--surface-card)',
        boxShadow: reduceMotion ? 'none' : 'var(--sh-card-lg)',
        outline: 'none',
        x,
        opacity,
      }}
    >
      <ScreenScroll mode="push" topInset={bar?.height ?? 0} setNavTitle={setNavTitle} barSlot={barSlot} barTrailing={barTrailing} onUnder={setSolid} setBarGlass={setGlass}>
        {children}
      </ScreenScroll>
      {/*
        iOS 26's bar floats over the content, clear but for its glass buttons, until content goes under it.
        It sits right under the status bar, or under the browser's own chrome where there is none — no floor of its own.
      */}
      <div
        ref={barRef}
        style={{ position: 'absolute', top: 0, insetInline: 0, zIndex: 2, paddingTop: 'env(safe-area-inset-top)', pointerEvents: 'none' }}
      >
        <div
          aria-hidden="true"
          style={{
            position: 'absolute',
            inset: 0,
            background: 'var(--surface-card)',
            opacity: solid ? 1 : 0,
            transition: 'opacity var(--dur-fast) var(--ease-out)',
          }}
        >
          <div style={scrollEdge('down')} />
        </div>
        <NavigationBar
          floating
          title={navTitle}
          titleId={titleId}
          leading={<BackButton glass={glass} label={backLabel} onClick={onBack} />}
          trailing={<span ref={setBarTrailing} style={{ display: 'flex' }} />}
        />
        <div ref={setBarSlot} style={{ position: 'relative' }} />
      </div>
      {/* Under the bar (its z-index is higher), so the back button keeps its whole target. */}
      <div aria-hidden="true" {...swipe} style={{ position: 'absolute', top: 0, bottom: 0, left: 0, width: EDGE, zIndex: 1, touchAction: 'none' }} />
      <Dim cover={cover} />
    </motion.section>
  );
}

/**
 * The swipe back from the left edge: the screen follows the finger 1:1, and on
 * release the momentum is projected forward — past half the width it goes
 * back, otherwise it settles in place. Velocity is handed on in `shown` units.
 */
function useEdgeSwipe({
  disabled,
  shown,
  onRelease,
}: {
  disabled: boolean;
  shown: MotionValue<number>;
  onRelease: (velocity: number, back: boolean) => void;
}) {
  const drag = React.useRef<{ pointerId: number; startX: number; width: number; samples: Array<{ x: number; t: number }> } | null>(null);

  const end = (event: React.PointerEvent<HTMLElement>) => {
    const current = drag.current;
    if (!current || current.pointerId !== event.pointerId) return;
    drag.current = null;
    const dx = Math.max(0, event.clientX - current.startX);
    if (dx < SLOP && shown.get() === 1) return;
    const recent = current.samples.filter((s) => event.timeStamp - s.t <= VELOCITY_WINDOW);
    const first = recent[0];
    const last = recent.at(-1);
    const elapsed = first && last ? last.t - first.t : 0;
    const velocity = first && last && elapsed > 0 ? ((last.x - first.x) / elapsed) * 1000 : 0;
    const back = event.type === 'pointerup' && dx + project(velocity) > current.width / 2;
    onRelease(-velocity / current.width, back);
  };

  return {
    onPointerDown: (event: React.PointerEvent<HTMLElement>) => {
      if (disabled || event.button !== 0) return;
      const width = event.currentTarget.parentElement?.clientWidth ?? window.innerWidth;
      event.currentTarget.setPointerCapture(event.pointerId);
      // Caught mid-flight: the screen stops where it is and follows the finger from there.
      shown.stop();
      const startX = event.clientX - (1 - shown.get()) * width;
      drag.current = { pointerId: event.pointerId, startX, width, samples: [{ x: event.clientX, t: event.timeStamp }] };
    },
    onPointerMove: (event: React.PointerEvent<HTMLElement>) => {
      const current = drag.current;
      if (!current || current.pointerId !== event.pointerId) return;
      const dx = Math.max(0, event.clientX - current.startX);
      shown.set(1 - Math.min(dx, current.width) / current.width);
      current.samples.push({ x: event.clientX, t: event.timeStamp });
      if (current.samples.length > 8) current.samples.shift();
    },
    onPointerUp: end,
    onPointerCancel: end,
  };
}
