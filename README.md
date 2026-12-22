# Evoluent Control

A native macOS utility for the wired Evoluent VerticalMouse 4 Small, targeting macOS Ventura 13 and later.

## Current safety milestone

Version 0.3 removes direct device access through `IOHIDManager`. The previous HID monitor attempted to open the mouse and reported `Could not open the mouse (error -536870174)`. Because Noo is also used for thumb-button Back/Forward, direct HID opening is no longer part of this app.

The existing Noo assignments are to be preserved:

| Physical control | Existing action |
|---|---|
| Thumb up | Forward |
| Thumb down | Back |

The app does not launch an event monitor automatically. The optional Quartz observer starts only when the user presses **Start observer**. It passes observed events through unchanged; it does not block, replace, or remap clicks. Press **Stop observer** to remove the event tap immediately.

## Important limitations

- The Quartz observer is diagnostic only, not a remapper.
- Noo may transform or consume thumb-button events before they reach the Quartz observer. If those events are not visible, that does not mean the physical buttons are defective.
- Do not run exclusive HID capture alongside Noo. Any replacement/remapping design must be tested with Noo stopped first and must include a reliable bypass/quit path.
- Input Monitoring permission for direct HID access is no longer requested or used. Accessibility permission is needed only if the optional Quartz observer is started.

## Build

Requires Xcode 15.2 or later and Swift 5.9 or later.

```sh
swift build -c release
./scripts/package-app.sh
```

The app bundle is created at `build/Evoluent Control.app`.

## Confirmed hardware

- Evoluent VerticalMouse 4 Small, wired
- USB vendor ID: `0x1A7C`
- USB product ID: `0x0191`
- Previously identified HID usages: left 1, right 2, middle 3, upper thumb 4, wheel 5, lower thumb 6.

## Roadmap

- [x] Identify all six physical HID usages using a standalone diagnostic.
- [x] Remove direct HID opening from the app to avoid conflicts with Noo.
- [x] Preserve Noo's Back/Forward thumb-button assignments.
- [x] Make Quartz observation opt-in and pass-through only.
- [ ] Verify observer coexistence with Noo on Ventura.
- [ ] Design safe remapping with a reliable bypass.
