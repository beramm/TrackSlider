# Feasibility

**Verdict.** A local menu-bar prototype now opens the built-in trackpad and controls the keyboard backlight on the target M5. All ten settings produced ordered readbacks. Trackpad feel and actual light visibility still require hands-on acceptance.

## Evidence and remaining questions

**Physical position across apps.** AppKit exposes normalized trackpad coordinates, but ordinary touch delivery follows the view under the pointer. A global contact feed is a better candidate for this shortcut. OpenMultitouchSupport demonstrates global contact positions and finger identity through Apple’s private `MultitouchSupport.framework`. Its wrapper listens to the default device and requires App Sandbox to be disabled. Verify which device provides each contact when an external trackpad is attached. [Apple’s touch delivery model](https://developer.apple.com/documentation/appkit/nstouch) · [OpenMultitouchSupport](https://github.com/Kyome22/OpenMultitouchSupport)

**Keyboard backlight.** Dim Keys reports changing the physical keyboard illumination on an M5 Pro using `CoreBrightness.framework` and the `KeyboardBacklightBrightness` property. It also reports a setter that returned success without moving the lights, and a manual override that affected ambient-light adjustment. Test on this M5 in stable, dim light. Compare hardware readback with the illuminated keys and check how automatic control resumes. [Dim Keys hardware findings](https://github.com/dmartoon/MacBook-Keyboard-Backlight-Limiter#the-constraint-everything-else-follows-from)

**Built-in display.** TrackSlider selects the online display identified as built-in by Core Graphics. It loads the brightness getter and setter from DisplayServices at runtime. On this M5, a bottom-edge replay reached two requested display levels while the keyboard readback stayed constant. See the [measurements](task.md) and the [DisplayServices declarations used by brightness](https://github.com/nriley/brightness/blob/master/brightness.c).

**Haptic steps.** AppKit’s `NSHapticFeedbackManager` offers an alignment pulse suited to slider detents. Its default performer depends on the input device and user settings. Check that the pulse is felt under a lightly sliding finger with another app focused. Count a slow sweep by feel, then repeat faster to find when pulses merge. [Apple’s haptic feedback manager](https://developer.apple.com/documentation/appkit/nshapticfeedbackmanager) · [Alignment feedback](https://developer.apple.com/documentation/appkit/nshapticfeedbackmanager/feedbackpattern/alignment)

## Target Mac

The M5 exposes a built-in haptic actuator through the same device connection used for touch input. TrackSlider scales the amplitude of a six-millisecond pulse with the strength slider. The upper endpoint uses the previously tested Strong amplitude (35). At 0% the app skips the pulse. System uses AppKit's alignment pattern. [Subsurface actuator interface](https://github.com/mrkai77/Subsurface/blob/main/Sources/Subsurface/SubsurfaceActuator.swift)

The local system reports Apple M5, model `Mac17,2`, macOS 27.2.1, build `26B131`. The running app registered as an I/O client of the built-in touch pad. A background capture received full-width sweeps in the upper strip in both directions. The brightness probe verified ten distinct levels and restored the original setting. Both probes ran under the logged-in account. See [task.md](task.md) for the measurements and remaining physical checks.

Start with a local build. Either private interface may change with a macOS update. Keep each behind a small adapter and record the tested OS build in [task.md](task.md). If a required capability is unavailable, leave the shortcut inactive and report which capability failed.
