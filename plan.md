# Project plan

The [requirements](requirements.md) define the interaction. The [feasibility assessment](feasibility.md) explains the candidate macOS interfaces. Record actual results and the next action in [task.md](task.md).

## Phase 0 — Planning

Document the gesture, scale, tactile behavior, evidence, and hardware acceptance checks. Finish when the project has a reviewable scope and a live task list.

## Phase 1 — Prove the hardware path

1. Capture a short slide from the built-in trackpad with another app focused. Identify both top corners and record the coordinate orientation, reachable range, device identity, and permissions actually needed.
2. Save the original keyboard level. Exercise off, full, and intermediate values in dim light. Verify ordered readbacks for all ten levels and visually confirm the endpoints and a midpoint. Restore the original level after the probe and check ambient-light behavior.
3. Request alignment ticks as a finger crosses test markers. Verify nine felt ticks over a slow sweep while another app has focus. Check for cursor interference and merged pulses on faster sweeps.

Proceed when the built-in device, real keyboard changes, and perceptible background haptics are demonstrated on the recorded build. If a probe fails, record what happened and investigate that capability before building the utility around it.

## Phase 2 — Build the top-edge gesture

Use the measured range to recognize a single-finger horizontal slide and map it to ten zones. Add a small boundary tolerance to prevent jitter. Handle reversals, multi-zone jumps between samples, cancellation, and both endpoints. Verify the level and crossing sequence with recorded or synthetic coordinates, including a full sweep each way.

## Phase 3 — Connect the macOS utility

Connect the recognizer to the verified backlight and haptic interfaces in a lightweight background utility. Add a way to quit. Write brightness on activation and level changes. Deliver ticks in crossing order while the finger is down and stop pending feedback on cancellation or failure. Verify operation across apps and check ordinary pointer behavior and external system brightness adjustments.

## Phase 4 — Tune and accept on the M5

Run the [acceptance checks](requirements.md#acceptance-on-the-target-mac) on the built-in hardware. Tune the strip and boundary tolerance using intentional slides and everyday pointing. Repeat after sleep and wake. Record the working parameters, perceptible tick cadence, setup steps, and any remaining limitations before marking the release complete.

## Bottom-edge display slider

Mirror the top strip along the bottom edge and use the same gesture and haptic settings. Bind each touch to its starting edge, route bottom-edge writes to the built-in display, and keep either slider usable if the other output is unavailable. Verify both routes in replay, check display readback on the M5, and repeat the physical acceptance checks on both edges.

## Relative brightness wheels

Replace absolute zones on both edges with signed horizontal steps. Start each swipe from a fresh brightness read, count each applied step once, and allow lift and repositioning anywhere. Exercise short strokes, reversals, external adjustments, and travel beyond the limits. Verify pickup and repeated swipes against both hardware readbacks before hands-on tuning.

## Notch feedback

Show the active wheel’s brightness at pickup and after each successful change. Position the readout below the camera using the built-in display’s safe area. Verify the percentage and bar, rapid switching between edges, dismissal, and focus preservation.

Animate the readout opening from the notch with a small spring overshoot and returning with a short, uninterrupted inward slide. Match both sides to the camera band on the backing-pixel grid. Check the rendered joint, intermediate frames, interruption, and the Reduce Motion fade in a logged-in session.
