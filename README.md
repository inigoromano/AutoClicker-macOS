# AutoClicker

A native macOS 14+ SwiftUI autoclicker for personal use.

## Features

- Current-pointer and fixed-position click modes
- Left or right clicks
- 1–60,000 ms intervals or up to 1,000 clicks per second
- Unlimited or fixed-count runs
- Configurable global start/stop shortcut
- Multi-display position picker
- Menu bar controls
- Persistent settings
- Automatic stopping on sleep, session lock, logout, permission loss, or display removal

## Run

1. Open `AutoClicker.xcodeproj` in Xcode and run the `AutoClicker` scheme, or open the built app in `outputs`.
2. Select **Request Access**.
3. Enable AutoClicker in **System Settings → Privacy & Security → Accessibility**.
4. Return to AutoClicker. The permission status refreshes automatically.
5. Configure the click target and speed, then use **Start Clicking** or `Control-Option-C`.

The 1 ms / 1,000 CPS setting is best effort. macOS and target applications may coalesce or drop events at high rates.

This personal build is ad-hoc signed. Rebuilding or replacing `AutoClicker.app` changes
its macOS security identity. If permission stops working, remove the old AutoClicker
entry from Accessibility, add the current app again, enable it, and relaunch it.

## Development

```sh
xcodebuild \
  -project AutoClicker.xcodeproj \
  -scheme AutoClicker \
  -derivedDataPath work/DerivedData \
  test
```
