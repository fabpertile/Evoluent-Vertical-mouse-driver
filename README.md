# Evoluent Control

A native macOS utility for the wired Evoluent VerticalMouse 4 (Small), targeting macOS Ventura 13 and later.

## Current milestone

Version 0.2 retains the working HID button tester and adds an active, pass-through Quartz event tap for calibration.

The calibration monitor reports the Quartz button number and down/up event type that macOS assigns to each physical mouse action. **It currently passes every event through unchanged. It does not yet suppress or remap clicks.** This calibration is deliberate: the HID usage numbers must be matched to the actual Quartz events on the target Mac before remapping is enabled.

| Physical control | HID usage |
|---|---:|
| Left click | 1 |
| Right click | 2 |
| Middle click | 3 |
| Upper thumb | 4 |
| Wheel click | 5 |
| Lower thumb | 6 |

Confirmed on hardware: USB vendor ID 0x1A7C, product ID 0x0191.

## Build

Requires Xcode 15.2 or later and Swift 5.9 or later.

```sh
swift build -c release
./scripts/package-app.sh
```

The app bundle is created at `build/Evoluent Control.app`.

## Permissions

- **Input Monitoring** may be required for the direct HID button tester.
- **Accessibility** permission is required for the active Quartz event tap. In the app, choose **Start event monitor**, then grant Evoluent Control access under **System Settings → Privacy & Security → Accessibility**. If necessary, add the app manually and press Start again.

The event tap is active but pass-through only in this milestone. No physical click is blocked or replaced.

## Roadmap

- [x] Identify all six HID button usages on the wired VM4 Small.
- [x] Live button monitor.
- [x] Add a pass-through Quartz event tap for button-number calibration.
- [ ] Validate the physical-button-to-Quartz-button mapping on Ventura.
- [ ] Add configurable actions and safe event suppression/remapping.
- [ ] Add persistent profiles and scroll-wheel preferences.

The original Evoluent installer and driver files, if present in this repository, are retained unchanged.
