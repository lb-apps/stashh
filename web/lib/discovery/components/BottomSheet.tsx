'use client';

import * as React from 'react';
import { createPortal } from 'react-dom';
import { motion, useDragControls, useReducedMotion } from 'motion/react';
import { motionToken } from '../token-values';

/** Above the screens, their bars and the + button. */
const LAYER = 50;
/** A drag down dismisses the sheet past this distance (px) or flick speed (px/s) — `PageSheet`'s. */
const DISMISS_OFFSET = 120;
const DISMISS_VELOCITY = 600;
/** What a sheet focuses as it opens: the control marked `data-autofocus`, else the first it holds. */
const AUTOFOCUS = '[data-autofocus]';
const FOCUSABLE = 'button:not([disabled]), [href], input:not([disabled]), select, textarea, [tabindex]:not([tabindex="-1"])';
/** Where a press never starts the sheet's drag: its controls, and its scrolling body. */
const NO_DRAG = '[data-sheet-body], button, a, input, select, textarea, [role="button"], [role="radio"], [role="switch"]';

type BottomSheetProps = {
  onClose: () => void;
  /** Names the dialog. */
  'aria-label': string;
  /** The surface: a Discovery `Sheet`, fitted to its content. */
  children: React.ReactNode;
};

/**
 * A sheet fitted to its content, presented from the bottom over everything —
 * iOS's sheet at a content-height detent, for a short task (create, one
 * filter). A scrim dims what is under it; dragging the sheet down or flicking
 * it, a tap on the scrim and Escape dismiss it. The sheet drags from its own
 * surface — grabber, title, padding; its controls stay taps, and a part
 * marked `data-sheet-body` scrolls instead. It slides up from the bottom
 * (fades, with reduced motion), focuses its `data-autofocus` control or its first, and hands focus
 * back to whatever opened it. Mount it inside `AnimatePresence` so it slides away.
 */
export function BottomSheet({ onClose, 'aria-label': ariaLabel, children }: BottomSheetProps) {
  const reduceMotion = useReducedMotion();
  const sheet = motionToken('--dur-sheet', '--ease-out');
  const scrim = motionToken('--dur', '--ease-out');
  const hidden = reduceMotion ? { opacity: 0 } : { y: '100%' };
  const shown = reduceMotion ? { opacity: 1 } : { y: 0 };
  const drag = useDragControls();

  // Focus moves into the sheet as it opens and returns to the opener when it goes — a DOM sync, not state.
  const surface = React.useRef<HTMLDivElement>(null);
  React.useEffect(() => {
    const opener = document.activeElement instanceof HTMLElement ? document.activeElement : null;
    const first = surface.current?.querySelector<HTMLElement>(AUTOFOCUS) ?? surface.current?.querySelector<HTMLElement>(FOCUSABLE);
    first?.focus({ preventScroll: true });
    return () => opener?.focus({ preventScroll: true });
  }, []);

  return createPortal(
    <div
      role="presentation"
      onKeyDown={(event) => {
        if (event.key === 'Escape') onClose();
      }}
      style={{ position: 'fixed', inset: 0, zIndex: LAYER }}
    >
      <motion.div
        aria-hidden="true"
        onClick={onClose}
        initial={{ opacity: 0 }}
        animate={{ opacity: 1 }}
        exit={{ opacity: 0 }}
        transition={{ duration: scrim.duration, ease: scrim.ease }}
        style={{ position: 'absolute', inset: 0, background: 'var(--scrim)' }}
      />
      <motion.div
        ref={surface}
        role="dialog"
        aria-modal="true"
        aria-label={ariaLabel}
        initial={hidden}
        animate={shown}
        exit={hidden}
        transition={{ duration: sheet.duration, ease: sheet.ease }}
        drag={reduceMotion ? false : 'y'}
        dragControls={drag}
        dragListener={false}
        onPointerDown={(event) => {
          // A drag captures the pointer, so it never starts on a control — a press there must stay a tap.
          if (!(event.target instanceof Element && event.target.closest(NO_DRAG))) drag.start(event);
        }}
        dragConstraints={{ top: 0, bottom: 0 }}
        dragElastic={{ top: 0, bottom: 1 }}
        onDragEnd={(_event, info) => {
          if (info.offset.y > DISMISS_OFFSET || info.velocity.y > DISMISS_VELOCITY) onClose();
        }}
        style={{ position: 'absolute', insetInline: 0, bottom: 0, touchAction: 'none' }}
      >
        {children}
      </motion.div>
    </div>,
    document.body,
  );
}
