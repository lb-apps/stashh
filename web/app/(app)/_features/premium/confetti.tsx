"use client";

import * as React from "react";
import { useReducedMotion } from "motion/react";

/**
 * Confetti is art, so it may use Discovery's art colours beside cobalt; UI never does. Read from
 * the live tokens when the burst fires, never retyped.
 */
const COLOR_TOKENS = ["--cobalt-500", "--cobalt-300", "--art-acid", "--art-magenta", "--art-yellow"];

/**
 * One burst, in px and seconds. `pieces` are fired from the origin at `speed`, most of them
 * upwards within `cone` radians either side of straight up and the rest all round; air slows
 * them by `drag` per second and `gravity` pulls them down, so they shoot out, hang, then fall,
 * fluttering side to side by `sway` and flipping over as they go. Each lives `life`, fading over
 * its last `fade` share.
 */
const BURST = {
  pieces: 150,
  upwards: 0.8,
  cone: Math.PI * 0.42,
  speed: [700, 1500],
  drag: 2.4,
  gravity: 1100,
  sway: 34,
  swayRate: [3, 6],
  spin: [-9, 9],
  flipRate: [5, 11],
  life: [2.4, 3.4],
  fade: 0.3,
  ribbon: { width: 8, height: 15 },
  dot: 9,
} as const;

interface Piece {
  color: string;
  dot: boolean;
  x: number;
  y: number;
  vx: number;
  vy: number;
  rotation: number;
  spin: number;
  flip: number;
  flipRate: number;
  swayPhase: number;
  swayRate: number;
  life: number;
  age: number;
}

const between = ([low, high]: readonly [number, number]) => low + Math.random() * (high - low);

function firePieces(x: number, y: number, colors: string[]): Piece[] {
  return Array.from({ length: BURST.pieces }, (_, i) => {
    const angle =
      Math.random() < BURST.upwards ? -Math.PI / 2 + (Math.random() * 2 - 1) * BURST.cone : Math.random() * Math.PI * 2;
    const speed = between(BURST.speed);
    return {
      color: colors[i % colors.length],
      dot: i % 4 === 0,
      x,
      y,
      vx: Math.cos(angle) * speed,
      vy: Math.sin(angle) * speed,
      rotation: Math.random() * Math.PI * 2,
      spin: between(BURST.spin),
      flip: Math.random() * Math.PI * 2,
      flipRate: between(BURST.flipRate),
      swayPhase: Math.random() * Math.PI * 2,
      swayRate: between(BURST.swayRate),
      life: between(BURST.life),
      age: 0,
    };
  });
}

/** Moves every piece on by `dt` seconds; false once all have faded. */
function step(pieces: Piece[], dt: number): boolean {
  const slow = Math.exp(-BURST.drag * dt);
  let alive = false;
  for (const p of pieces) {
    p.age += dt;
    if (p.age >= p.life) continue;
    alive = true;
    p.vx *= slow;
    p.vy = p.vy * slow + BURST.gravity * dt;
    p.swayPhase += p.swayRate * dt;
    p.x += (p.vx + Math.sin(p.swayPhase) * BURST.sway) * dt;
    p.y += p.vy * dt;
    p.rotation += p.spin * dt;
    p.flip += p.flipRate * dt;
  }
  return alive;
}

function draw(context: CanvasRenderingContext2D, pieces: Piece[]) {
  for (const p of pieces) {
    if (p.age >= p.life) continue;
    const left = 1 - p.age / p.life;
    context.globalAlpha = Math.min(1, left / BURST.fade);
    context.fillStyle = p.color;
    context.save();
    context.translate(p.x, p.y);
    context.rotate(p.rotation);
    // Turning over in the air: the piece narrows to an edge and widens again.
    context.scale(Math.cos(p.flip), 1);
    if (p.dot) {
      context.beginPath();
      context.arc(0, 0, BURST.dot / 2, 0, Math.PI * 2);
      context.fill();
    } else {
      const { width, height } = BURST.ribbon;
      context.beginPath();
      context.roundRect(-width / 2, -height / 2, width, height, width / 3);
      context.fill();
    }
    context.restore();
  }
  context.globalAlpha = 1;
}

/**
 * A single burst of confetti, `delay` seconds after it mounts, from the point `style` places it
 * at. The pieces fly over the whole sheet, drawn on one canvas so a hundred and fifty stay smooth.
 * Decoration only, so hidden from assistive tech, and absent for people who ask for reduced motion.
 */
export function ConfettiBurst({ delay = 0, style }: { delay?: number; style?: React.CSSProperties }) {
  const reduceMotion = useReducedMotion();
  const origin = React.useRef<HTMLSpanElement>(null);
  const canvas = React.useRef<HTMLCanvasElement>(null);

  React.useEffect(() => {
    const from = origin.current;
    const surface = canvas.current;
    const context = surface?.getContext("2d");
    if (reduceMotion || !from || !surface || !context) return;

    let frame = 0;
    const timer = window.setTimeout(() => {
      const box = surface.getBoundingClientRect();
      const ratio = window.devicePixelRatio || 1;
      surface.width = Math.round(box.width * ratio);
      surface.height = Math.round(box.height * ratio);
      context.scale(ratio, ratio);

      const at = from.getBoundingClientRect();
      const styles = getComputedStyle(document.documentElement);
      const colors = COLOR_TOKENS.map((name) => styles.getPropertyValue(name).trim());
      const pieces = firePieces(at.left - box.left, at.top - box.top, colors);

      let last = performance.now();
      const tick = (now: number) => {
        // A dropped frame or a hidden tab must not teleport the pieces.
        const dt = Math.min((now - last) / 1000, 1 / 30);
        last = now;
        const alive = step(pieces, dt);
        context.clearRect(0, 0, box.width, box.height);
        if (!alive) return;
        draw(context, pieces);
        frame = requestAnimationFrame(tick);
      };
      frame = requestAnimationFrame(tick);
    }, delay * 1000);

    return () => {
      window.clearTimeout(timer);
      cancelAnimationFrame(frame);
    };
  }, [delay, reduceMotion]);

  if (reduceMotion) return null;
  return (
    <span aria-hidden="true" ref={origin} style={{ position: "absolute", width: 0, height: 0, pointerEvents: "none", ...style }}>
      {/* Over the whole sheet: fixed to the sheet, whose transform makes it the canvas's frame. */}
      <canvas ref={canvas} style={{ position: "fixed", inset: 0, width: "100%", height: "100%", pointerEvents: "none", zIndex: 2 }} />
    </span>
  );
}
