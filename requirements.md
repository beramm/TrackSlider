# trackSlider requirements

Use the top and bottom edges of the MacBook Pro M5’s built-in trackpad to adjust the keyboard backlight and built-in display, respectively. The user should be able to find a brightness level by feel while working in another app.

## Edge controls

- Slide one finger along the physical edge nearest the keyboard. Moving right brightens the keys. Moving left dims them.
- Slide one finger along the edge nearest the user to adjust the built-in display. Moving right brightens the display and moving left dims it. Each gesture controls only the device selected at touch-down.
- Use relative horizontal travel. Each swipe starts from the device’s current brightness, including changes made in macOS. Lifting and repositioning allows repeated strokes in the same direction.
- Give one short trackpad tick per applied brightness step in either direction. Holding still or continuing outward at a limit stays quiet.
- When a wheel activates, show the device name, brightness percentage and progress bar immediately below the built-in display’s camera notch. Update on successful steps, keep the readout visible during the swipe, and dismiss it shortly after the gesture ends. Ordinary taps stay quiet and the frontmost app keeps focus.
- The readout opens with a spring from the camera housing, overshoots its resting height slightly, and settles. Both sides of its black background should meet the housing throughout the motion. Animate the progress bar between steps. Keep the readout compact at 34 points tall beneath the camera. On dismissal, slide directly into the notch in 0.20 seconds, moving inward throughout. A swipe during dismissal reopens the readout from its current position. With Reduce Motion enabled, use a short fade and direct bar updates.
- Offer a 0–100% haptic strength slider in the keyboard menu with a percentage readout and live previews. At 0%, silence the ticks. Keep System and Off available and remember the selection between launches.
- The area between the two horizontal strips is reserved for ordinary trackpad use.

## First launch

Show a skippable tour of the two physical edges, swipe direction, relative brightness steps, notch readout, and menu-bar controls. On each gesture page, show the matching wheel’s percentage during the swipe and advance once when the user lifts. Either direction counts, including at a brightness limit. A tap, a wrong-edge swipe, or a cancelled gesture keeps the current page. Keep Back, Next, Skip, and the final Done button available on their respective pages. The tour can be replayed from **Quick Guide…** after dismissal.

## Working defaults

Use **one step per tenth of the trackpad width** on both edges. Each step adds or subtracts one ninth of the normalized brightness range, starting at the actual setting even if it falls between the old levels. Clamp the result to the hardware range. Discard excess outward travel at a limit so one inward step always moves away from it.

A single finger may start anywhere in the strip. Deliberate horizontal travel activates the wheel and reads the selected device. Count travel from touch-down. Wait for a full step before the first brightness write or tick. Keep fractional travel within a swipe and discard it on lift or cancellation.

End the gesture on lift, departure from the strip, or a second contact. Require a fresh touch-down to start again. A finger that starts in the middle of the pad and travels into the strip stays an ordinary pointer gesture. Keep native clicks, drags, and multi-finger gestures usable outside the shortcut.

## Acceptance on the target Mac

| Action | Pass condition |
| --- | --- |
| With another app focused and the keyboard near mid-brightness, touch near the left end of the top edge and slide right by one tenth of the pad. | Touch-down and small movements are silent. The keys brighten by one step, with one tick. The focused app keeps focus. |
| Lift, touch near the middle of the same edge, and slide right by another tenth. Reverse by the same distance. | The second swipe continues from the first setting. Reversing dims the keys by one step. |
| Adjust the display in macOS, then try the same strokes on the bottom edge. | The wheel starts from the new display setting, and only the display changes. |
| Activate the top wheel, hold it still, lift, then swipe the bottom wheel. | The notch readout shows Keyboard on the top edge and Display on the bottom edge. The bar and percentage match the current wheel, stay visible while held, and clear shortly after release. |
| Start at minimum and sweep slowly across the pad. Keep moving after reaching maximum, then reverse by a tenth of the width. Repeat from maximum toward minimum. | A full-range sweep gives nine brightness changes and nine ticks. Continued outward travel stays quiet. One full step inward moves brightness away from either limit. |
| Hold still after one tick and move slightly back and forth. | Small movements cause no repeated ticks or brightness flicker. |
| Drag the strength slider from low to high, stop at 47%, then quit and reopen the app. Try a top-edge sweep at 47% and at 0%. | The preview strength follows the slider and 47% survives relaunch. The sweep uses the selected strength. At 0% the backlight responds silently. |
| Move fast enough to travel several steps between input samples. | Each applied step counts once. Feedback tracks finger travel. Lifting the finger ends feedback immediately. Record the fastest speed at which individual ticks remain perceptible. |
| Tap either strip, enter from the middle of the pad, or slide along a side between the strips. | Both brightness controls and haptics stay idle. |
| Add a second finger or leave the strip mid-slide, then move into the other strip before lifting. Try a normal click, drag, and two-finger scroll elsewhere. | Adjustments and queued feedback stop on cancellation. The other slider requires a fresh touch. Ordinary input works. |
