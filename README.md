# Evoluent Control

A native macOS utility for the wired Evoluent VerticalMouse 4 (Small), targeting macOS Ventura 13 and later.

## Current milestone

Version 0.1 is a live HID button tester. It monitors the six standard HID button usages exposed by the mouse and displays the physical controls as they are pressed.

| Physical control | HID usage |
|---|---:|
| Left click | 1 |
| Right click | 2 |
| Middle click | 3 |
| Upper thumb button | 4 |
| Wheel click | 5 |
| Lower thumb button | 6 |

Confirmed on hardware: USB vendor ID 0x1A7C, product ID 0x0191.

## Build

Requires Xcode Command Line Tools and Swift 5.9 or later.

```sh
swift build -c release
./scripts/package-app.sh
```

The app bundle is created at `build/Evoluent Control.app`.

## Permissions

macOS may require **System Settings → Privacy & Security → Input Monitoring** permission for Evoluent Control. Quit and reopen the app after granting permission.

## Roadmap

- [x] Identify all six HID button usages on the wired VM4 Small.
- [x] Live button monitor (initial implementation).
- [ ] Validate event interception and safe remapping on Ventura.
- [ ] Configurable actions and persistent profiles.
- [ ] Scroll-wheel preferences.

The original Evoluent installer and driver files, if present in this repository, are retained unchanged.
