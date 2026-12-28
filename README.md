# TrackSlider

Use either edge of the built-in trackpad like a brightness wheel. The **top edge** adjusts the keyboard backlight and the **bottom edge** adjusts the built-in display. Start anywhere on the edge. Slide right to brighten or left to dim from the current setting.

## Install on a MacBook

**[Download TrackSlider 0.9.1 for Apple Silicon (.dmg)](https://github.com/beramm/TrackSlider/releases/download/v0.9.1/TrackSlider-0.9.1-arm64.dmg)**

The app targets macOS 14 or later and uses the built-in trackpad, keyboard backlight, and display. Hardware testing so far covers the M5 MacBook Pro. Compatibility with other models and macOS versions depends on private Apple interfaces.

1. Open the downloaded disk image and drag **TrackSlider** to **Applications**.
2. Open **TrackSlider** from Applications. Look for the keyboard icon in the menu bar.

Version 0.9.1 uses an ad-hoc signature and has no Apple notarization. If macOS blocks the first launch because it cannot verify the developer, review the release and its checksum. If you trust this copy, choose **System Settings → Privacy & Security → Open Anyway** after the first launch attempt. [Release notes and SHA-256 checksum](https://github.com/beramm/TrackSlider/releases/tag/v0.9.1) · [Apple’s first-launch guidance](https://support.apple.com/en-us/102445)

## Use the app

The three-page guide opens automatically the first time you use it. Swipe the **top edge** and lift to move from the keyboard lesson to the display lesson. Swipe the **bottom edge** and lift to reach the controls page, then choose **Done**. You can also use **Next** or **Skip tour**. Choose **Quick Guide…** in the keyboard menu to replay it anytime.

1. Place one finger anywhere within the top or bottom tenth of the pad. Touching down keeps the current brightness.
2. Slide horizontally. Each tenth of the pad’s width changes brightness by about 11 percentage points, with one tick per step. At minimum or maximum, further travel in the same direction stays quiet.
3. Lift and start again wherever you have room. Repeated short swipes continue from the current setting, including changes you made in macOS. Leaving the strip or adding a second finger ends the gesture.

When you start a swipe, the readout springs down from the camera notch and settles into place. It shows **Keyboard** or **Display**, the brightness percentage, and a bar that follows each step. The readout extends 34 points below the notch. Shortly after you lift, it tucks straight back in over 0.20 seconds. With macOS Reduce Motion enabled, the readout fades. On a screen without a notch, it appears near the top center. The pointer can move during a slide.

To adjust the ticks, open the keyboard menu, choose **Haptic Strength**, and drag the slider. The readout shows the strength in 1% steps. Moving the slider previews the tick while the shortcut is active. **0%** silences the ticks, and **100%** matches the former Strong setting. **System** restores the macOS tick. TrackSlider remembers your selection after quitting.

Use **Pause Shortcuts** to pause both edges, or choose **Quit TrackSlider**. If one brightness control becomes unavailable, the other edge keeps working. Choose **Retry Brightness Controls** to reconnect. A trackpad connection failure shows **Retry Shortcuts**.

## Build and check

On the target Mac, with Xcode or the Command Line Tools installed, run these from the project directory.

| Command | Result |
| --- | --- |
| `make run` | Build, locally sign and open the menu-bar app. |
| `make test` | Replay gesture and session tests with simulated contacts and outputs. |
| `make test-hud` | Check the animated notch readout in a logged-in desktop session. |
| `make test-guide` | Check automatic and manual guide navigation in a logged-in desktop session. |
| `make probe-trackpad` | Listen for 30 seconds and print normalized start and end coordinates per single-finger sequence. |
| `make probe-light` | Briefly sweep all ten brightness levels, print two readbacks, and restore the starting level. |

Pause the shortcuts for isolated hardware probes. The app uses the built-in keyboard, display and trackpad, leaves system haptic preferences in control, and reopens the device connections on wake. Runtime support depends on the private macOS interfaces available on the target OS build. See the [hardware findings and progress](task.md) and [acceptance checks](requirements.md#acceptance-on-the-target-mac).
