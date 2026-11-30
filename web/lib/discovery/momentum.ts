/** Apple's scroll deceleration rate, used to project where a released gesture is heading. */
const DECELERATION = 0.998;

/**
 * Where a release at `velocity` px/s comes to rest beyond where the finger let
 * go — Apple's projection (Designing Fluid Interfaces). A gesture picks its
 * target from this point, so a flick carries further than a slow drag.
 */
export function project(velocity: number): number {
  return ((velocity / 1000) * DECELERATION) / (1 - DECELERATION);
}
