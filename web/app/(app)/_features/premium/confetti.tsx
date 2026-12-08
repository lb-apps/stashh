"use client";

import * as React from "react";
import { motion, useReducedMotion } from "motion/react";
import { motionToken } from "@/lib/discovery/token-values";

/**
 * Confetti is art, so it may use Discovery's art colours beside cobalt; UI never does.
 * Pieces are rounded, as everything in Discovery is.
 */
const COLORS = ["var(--cobalt-500)", "var(--cobalt-300)", "var(--art-acid)", "var(--art-magenta)", "var(--art-yellow)"];

/**
 * One burst: `pieces` bits thrown up to between `rise` px above the origin and as far as
 * `spread` px to either side, then falling `fall` px past it while they spin and fade, each
 * over `seconds`, the throws spread over `stagger` seconds. Sizes are px.
 */
const BURST = {
  pieces: 72,
  spread: 190,
  rise: [110, 260],
  fall: [260, 460],
  spin: [360, 1080],
  seconds: [1.5, 2.3],
  stagger: 0.12,
  ribbon: { width: 7, height: 15, radius: 3 },
  dot: 9,
} as const;

interface Piece {
  color: string;
  width: number;
  height: number;
  radius: number;
  x: number;
  rise: number;
  fall: number;
  spin: number;
  seconds: number;
  delay: number;
}

const between = ([low, high]: readonly [number, number]) => low + Math.random() * (high - low);

function throwPieces(): Piece[] {
  return Array.from({ length: BURST.pieces }, (_, i) => {
    const dot = i % 3 === 0;
    return {
      color: COLORS[i % COLORS.length],
      width: dot ? BURST.dot : BURST.ribbon.width,
      height: dot ? BURST.dot : BURST.ribbon.height,
      radius: dot ? BURST.dot / 2 : BURST.ribbon.radius,
      x: (Math.random() * 2 - 1) * BURST.spread,
      rise: between(BURST.rise),
      fall: between(BURST.fall),
      spin: between(BURST.spin) * (Math.random() < 0.5 ? -1 : 1),
      seconds: between(BURST.seconds),
      delay: Math.random() * BURST.stagger,
    };
  });
}

/**
 * A single burst of confetti from the point `style` places it at, `delay` seconds after it
 * mounts: up and out on Discovery's ease-out, then down while spinning and fading. Decoration
 * only, so hidden from assistive tech, and absent for people who ask for reduced motion.
 */
export function ConfettiBurst({ delay = 0, style }: { delay?: number; style?: React.CSSProperties }) {
  const reduceMotion = useReducedMotion();
  const [pieces] = React.useState(throwPieces);
  if (reduceMotion) return null;

  const rise = motionToken("--dur", "--ease-out").ease;
  const fall = motionToken("--dur", "--ease-in-out").ease;
  return (
    <div aria-hidden="true" style={{ position: "absolute", width: 0, height: 0, pointerEvents: "none", zIndex: 2, ...style }}>
      {pieces.map((piece, i) => (
        <motion.span
          key={i}
          style={{
            position: "absolute",
            width: piece.width,
            height: piece.height,
            marginLeft: -piece.width / 2,
            marginTop: -piece.height / 2,
            borderRadius: piece.radius,
            background: piece.color,
          }}
          initial={{ x: 0, y: 0, rotate: 0, scale: 0.3, opacity: 0 }}
          animate={{
            x: [0, piece.x * 0.7, piece.x],
            y: [0, -piece.rise, piece.fall],
            rotate: [0, piece.spin * 0.35, piece.spin],
            scale: [0.3, 1, 1],
            opacity: [1, 1, 0],
          }}
          transition={{ duration: piece.seconds, delay: delay + piece.delay, times: [0, 0.3, 1], ease: [rise, fall] }}
        />
      ))}
    </div>
  );
}
