# ClaudeUsageBar

A minimal macOS menu bar app (SwiftUI + AppKit `NSStatusItem`) that shows your Claude usage limits (5-hour session and weekly). The menu bar shows only an icon; click it or hover over it to see the limits, which refreshes them. The icon turns red when any limit reaches 85%. You can pick the menu bar icon in the popover: a ring or bars that show the current usage percentage, or choose any SF Symbol available on your macOS under "More…" (the list is read from the system's internal CoreGlyphs bundle, so it may stop working on a future macOS; the quick picks keep working). No external dependencies.

## Requirements

- macOS 13 or later (Intel and Apple Silicon),
- Claude Code installed and logged in (Pro/Max/Team subscription account).

## Installation

### Prebuilt app

1. Download `ClaudeUsageBar.zip` from the Releases page and unzip it.
2. Move `ClaudeUsageBar.app` to `/Applications`.
3. The app is only ad-hoc signed, so Gatekeeper will block it. Remove the quarantine flag:
   ```bash
   xattr -dr com.apple.quarantine /Applications/ClaudeUsageBar.app
   ```
   or right-click the app and choose "Open".
4. On first launch macOS asks for access to the Keychain item `Claude Code-credentials`. Choose "Always Allow".

### From source

Requires Xcode or Command Line Tools (Swift 5.9+).

```bash
./Scripts/build-app.sh      # universal build (arm64 + x86_64) -> build/ClaudeUsageBar.app
./Scripts/package.sh        # also creates build/ClaudeUsageBar.zip
open build/ClaudeUsageBar.app
```

## How it works

The Claude Code OAuth token is read from the Keychain (item `Claude Code-credentials`) on every refresh (when the popover opens, at most once every 30 seconds, plus a background refresh at the interval chosen in the popover: off or 1–30 minutes, 5 by default), so after switching accounts the app shows the new account's data. Data comes from the undocumented endpoint `api.anthropic.com/api/oauth/usage`. The app reads only that single Keychain item and sends the token only to `api.anthropic.com`.

## Limitations

- The endpoint is undocumented and may change without notice.
- Expired token (HTTP 401): run Claude Code, which refreshes it. The app does not refresh the token itself.
- Does not work with API key, Bedrock or Vertex AI authentication (no subscription limits).
- Shows only the currently logged-in account.
