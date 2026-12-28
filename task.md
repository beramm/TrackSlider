# Project tasks

**TrackSlider 0.9.1 is running on the M5.** The menu opens with Haptic Strength. The updated process is registered with the built-in trackpad.

Next, check the compact readout against the physical housing during a swipe on each edge. Real sleep and wake acceptance remains open.

## Phase 0 — Planning

- [x] Record scope, ten-level working default, and acceptance checks in [requirements.md](requirements.md).
- [x] Document candidate APIs, sources, and the local machine baseline in [feasibility.md](feasibility.md).
- [x] Define the implementation phases in [plan.md](plan.md) and the working agreement in [AGENTS.md](AGENTS.md).

## Phase 1 — Hardware proof

- [x] Identify the built-in trackpad by HID usage and verify the app opens its global listener.
- [x] Capture live one-finger traversals reaching both ends of the configured top strip.
- [x] Verify ten ordered keyboard levels by readback and restore the pre-probe setting.
- [ ] Visually confirm off, a midpoint, and full on the keys. Check ambient behavior after manual adjustment.
- [ ] Feel and count ticks with another app focused. Record pointer behavior and fast-sweep limits.
- [x] Record the OS build, observed access, and hardware probe results below.

## Phase 2 — Gesture

- [x] Implement top-strip activation, absolute level mapping, jitter tolerance, and cancellation.
- [x] Verify level and tick sequences for holds, reversals, skipped samples, and endpoints.
- [x] Replace absolute mapping on both edges with relative wheel steps. Verify silent pickup from the current setting, repeated swipes, reversal at either limit, and isolated keyboard and display adjustments.

## Phase 3 — Integration

- [x] Connect the built-in trackpad, keyboard backlight, and haptics in a background utility.
- [x] Replace the three strength presets with a 0–100% slider, throttled live previews, and saved percentages. Retain the System and Off choices.
- [x] Check quit cleanup, device failure and retry, pause and resume, and handling of external level changes in session replay.
- [x] Show the active wheel’s percentage and progress bar at the notch. Verify placement on the target screen, switching, dismissal, and focus with replayed contacts.
- [x] Animate the readout with an anchored spring, an interruptible dismissal and a progress bar. Check rendered frames and exercise the Reduce Motion fade.
- [x] Add a small visible rebound to dismissal and align the black background to both edges of the camera band. Verify the rendered joint, interruption during the rebound, and the Reduce Motion fade.
- [x] Replace the return rebound with a shorter inward tuck, reduce the readout height, and verify the motion and camera-band alignment in captured frames.
- [ ] Confirm real pointer movement, clicks, drags, scrolling, and external brightness changes during everyday use.

## Phase 4 — Hardware acceptance

- [ ] Run the [acceptance checks](requirements.md#acceptance-on-the-target-mac) and repeat after sleep and wake.
- [ ] Compare low, middle, and high slider settings by feel on the target trackpad.
- [x] Provide build and use instructions in [README.md](README.md).
- [x] Add a skippable illustrated first-launch guide and a persistent Quick Guide menu item. Verify navigation, live reading routing, dismissal and relaunch.
- [x] Advance the keyboard and display lessons on matching swipes. Verify clean lift, cancellation, manual navigation and replay.
- [x] Package the Apple Silicon build as a drag-to-install DMG and verify the mounted app.
- [ ] Record user-tested tuning and fastest distinguishable tick cadence. Close the release after the physical checks pass.

## Progress log

- **Developer ID distribution (0.9.2).** Xcode signed the app with Developer ID Application, enabled the hardened runtime, applied a secure timestamp and uploaded build 11 to Apple for notarization. Gesture, session, HUD and guide tests passed. Validated the stapled ticket, signature and Gatekeeper assessment on the app copied from the [public 0.9.2 disk image](https://github.com/beramm/TrackSlider/releases/tag/v0.9.2). The anonymous download matched the packaged image byte for byte.

- **Public release (0.9.1).** Published the source and installation guide in [beramm/TrackSlider](https://github.com/beramm/TrackSlider). Downloaded the Apple Silicon disk image anonymously from the README link and verified it matched the tested local copy byte for byte. The [release notes](https://github.com/beramm/TrackSlider/releases/tag/v0.9.1) include its SHA-256 checksum.

- **Control menu (0.9.1).** Removed the edge labels, last-swipe readout, and their divider. Checked the visible menu before and after a simulated display swipe and exercised the haptic, pause, resume, and retry controls. Gesture and session tests passed. Verified the mounted [0.9.1 disk image](https://github.com/beramm/TrackSlider/releases/download/v0.9.1/TrackSlider-0.9.1-arm64.dmg) against the running app.

- **Swipe to advance (0.9.0).** Replayed contacts through the app with simulated brightness devices and the actual guide window. Each matching swipe advanced once on lift, including at a brightness limit with haptics muted. Taps, wrong edges, cancelled swipes and failed device reads or writes kept the current lesson. Checked reopening during a swipe, Back, Next and final Done. Gesture, session, HUD and guide tests passed. Verified the mounted 0.9.0 disk image (`build/TrackSlider-0.9.0-arm64.dmg`) against the running build.

- **Onboarding (0.8.0).** The three guide pages explain the keyboard and display wheels, notch readout, and menu-bar settings. Tested first presentation, Back/Next, Skip, Done, window close, manual replay, and a second process launch using an isolated preference domain. Sample brightness observations updated only the matching edge page. The existing gesture, session and HUD tests passed. Verified the mounted disk image (`build/TrackSlider-0.8.0-arm64.dmg`) and captured the guide on the running build (`build/TrackSlider-0.8.0-guide.png`).

- **Compact readout (0.7.0).** Reduced the visible height from 44 to 34 points and the return duration from 0.42 to 0.20 seconds. The captured overlay (`build/TrackSlider-0.7.0-notch.gif`) showed an opening overshoot and a continuously inward return. Both sides met the camera band in the rendered frames. Gesture, session, GUI motion, and isolated Reduce Motion tests passed, including reactivation during dismissal. Verified the mounted 0.7.0 disk image (`build/TrackSlider-0.7.0-arm64.dmg`) and the updated app’s trackpad registration.

- **Notch joint and return bounce (0.6.0).** The previous panel ended at the safe-area boundary. The updated panel spans the screen’s reported 220-point camera band to the top of the built-in display. A fixed black cap covers the labels as they pass into the housing. In the captured readout, both outermost backing-pixel columns were continuously black across the joint at rest and during the opening overshoot. During dismissal the lower edge retreated to 9 points below the band, rebounded to 13 points, and tucked away. Gesture, session, normal HUD motion, and isolated Reduce Motion tests passed, including reactivation during the return. Verified the mounted 0.6.0 disk image (`build/TrackSlider-0.6.0-arm64.dmg`). The captured overlay (`build/TrackSlider-0.6.0-notch.gif`) shows the software rendering. The physical camera cutout requires a visual check on the laptop.

- **Animated notch popup (0.5.0).** Captured the actual AppKit overlay on the M5. Its lower edge moved about six points past the resting position and settled back while the top stayed at the notch. The bar eased between readings and a new swipe interrupted dismissal. Gesture, session, and GUI motion tests passed. A test-process override exercised the Reduce Motion fade without changing the account setting. Verified the mounted disk image (`build/TrackSlider-0.5.0-arm64.dmg`) and the updated process’s trackpad registration. The popup preview (`build/TrackSlider-notch-animation.gif`) shows the captured readout with a simulated brightness change.

- **Notch readout (0.4.0).** Replayed contacts through the app controller with simulated brightness devices and the actual AppKit panel on the M5. The built-in screen reported a 220-point gap and a 38-point top safe area. The panel placed the Keyboard label, 43% value, and corresponding bar beneath the camera. Checked both wheels, the 0% and 100% endpoints, visibility while holding, cancellation, quick reactivation, failed writes, and immediate cleanup on stop. The frontmost application kept focus. Gesture and session tests passed. Verified the mounted 0.4.0 disk image (`build/TrackSlider-0.4.0-arm64.dmg`) and the running app’s trackpad registration. Physical readout and haptic checks remain open.

- **Relative wheels (0.3.0).** The user observed that starting at the left immediately set brightness to the local position. Both edges now read the selected hardware on activation and wait for a tenth of the pad’s width before applying a step. Replay tests passed for starts at different positions, external brightness changes, regripping, jitter, skipped samples, limits, feedback, and cancellation. On the M5, synthetic rightward strokes starting at 15% and 81% of pad width moved the keyboard from 0.32875 to 0.43987 and then 0.55098. The display moved from 0.25477 to 0.36588 and then 0.47699. Pickup preserved the starting level for all four strokes, and the other device stayed fixed. Restored and verified both original settings, relaunched the app, and verified the mounted 0.3.0 disk image (`build/TrackSlider-0.3.0-arm64.dmg`). Physical wheel feel and real sleep and wake remain open.

- **Bottom-edge display slider (0.2.0).** Added a matching strip along the lowest 10% of the pad. Gesture and session replays exercised independent routing, fresh touch-down, cancellation, and haptic pacing. With synthetic contacts fed through the app’s session and real brightness devices connected, the display read back 0.44444 and 0.55556 while the keyboard stayed at 0.66438. A top-edge activation set the keyboard to 0.55556. The check restored and read back the original display level (0.36723) and keyboard level (0.66438). Verified the 0.2.0 disk image (`build/TrackSlider-0.2.0-arm64.dmg`), including the mounted app’s signature and contents. Physical bottom-edge travel, felt ticks, and real sleep and wake remain open.

- **Planning handoff.** Documented the interaction and checked the target’s model, OS build, and framework paths. Implementation and physical tests start in Phase 1.

- **Hardware probes.** On Mac17,2 / 27.2.1 (26B131), all ten requested levels matched normalized readback. The lower-level reading rose strictly from 0 to 14.66. Restored the starting value 0.37701 and its lower-level reading 5.58927. The built-in HID touch pad listener started as the logged-in user. Physical feel and light visibility still need a person.

- **Implementation.** Built and opened the local app. I/O Registry lists TrackSlider as a client of the built-in trackpad. Gesture and session replays passed for jumps, reversals, held positions, pacing and cancellation, failed writes, retry, and external level changes. The first diagnostic window was idle. A second background capture received full-width contact sequences in both directions. One ran from (0.012, 0.995) to (0.999, 0.996) in 127 samples. Another returned from (0.999, 0.990) to (0.000, 0.975) in 127 samples.

- **Lifecycle checks.** A separate app instance opened the real devices as a menu-bar accessory without changing frontmost app. Its pause, resume, failure, retry, and quit cleanup paths passed. Posting workspace sleep and wake notifications to that instance closed and reopened its connection. A real sleep/wake cycle is still pending.
- **Access and tuning.** The current account opened both private interfaces without a new permission grant. The app observes contacts without installing an event tap. Initial settings use the upper 10% of trackpad height, 1.8% of width to activate, 0.6% of width as boundary tolerance, and at least 25 ms between haptic requests. These values await physical feedback.

- **Acceptance handoff.** The user is unable to try a physical slide yet. The app remains running. Gesture and session tests also passed under AddressSanitizer and UndefinedBehaviorSanitizer. Physical acceptance remains open.

- **Haptic strength.** The M5 actuator accepted six-millisecond pulses at three programmed amplitudes (10, 22, and 35). A test instance exercised the actual menu actions, remembered Medium across two processes, and reopened the actuator after a simulated wake. Session tests confirmed that Off allows brightness changes and records zero ticks. The updated app is running. Perceived strength awaits user feedback.

- **Fine adjustment.** In an isolated test instance, a pointer drag in the open menu moved the slider from 29% to 72% and triggered preview ticks. The M5 accepted intermediate values, including 50% and 51%. Tests verified 0% silence, preset migration, the final preview after a fast drag, and restoration of 47% across relaunch and simulated wake. The updated app is running with the user's previous Medium setting migrated to 63%.

- **Disk image.** Created TrackSlider 0.1.0 for Apple Silicon (`build/TrackSlider-0.1.0-arm64.dmg`). Verified the image checksum, mounted it read-only, checked the Applications shortcut, and confirmed that the copied app matches the build and retains its ad-hoc signature.
