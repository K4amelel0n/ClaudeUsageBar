# ClaudeUsageBar

A minimal macOS menu bar app (SwiftUI, `MenuBarExtra`) that shows your Claude usage limits (5-hour session and weekly). No external dependencies.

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

The Claude Code OAuth token is read from the Keychain (item `Claude Code-credentials`) on every refresh (every 2 minutes), so after switching accounts the app shows the new account's data. Data comes from the undocumented endpoint `api.anthropic.com/api/oauth/usage`. The app reads only that single Keychain item and sends the token only to `api.anthropic.com`.

## Limitations

- The endpoint is undocumented and may change without notice.
- Expired token (HTTP 401): run Claude Code, which refreshes it. The app does not refresh the token itself.
- Does not work with API key, Bedrock or Vertex AI authentication (no subscription limits).
- Shows only the currently logged-in account.
