# Novrin Kit

The shared base of the Novrin Mac apps, in Swift. It follows the design of Memory Guard for Mac 1.3.

- **NovrinKit**: private app folder, safe JSON files, system-wide shortcuts, open at login.
- **NovrinUI**: section colours, glass emblems, the window with its sidebar, cards, the round button, the light list panel.

Start an app, run it, package it:

```
scripts/new-app.sh Weather ../novrin-weather/macos
(cd ../novrin-weather/macos && swift run)
scripts/package-app.sh ../novrin-weather/macos
```

Test: `swift test` and `scripts/test-template.sh`. Needs macOS 14 or later and Xcode.

A debug build keeps its data in `$NOVRIN_DATA` when that is set, so trying things out never touches real data.
Apps are signed for the Mac that built them. Other Macs ask once, in Privacy & Security, before opening one.
