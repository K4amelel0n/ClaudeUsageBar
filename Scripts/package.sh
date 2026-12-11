#!/bin/bash
# Tworzy build/ClaudeUsageBar.zip gotowy do dołączenia do GitHub Release.
set -euo pipefail
cd "$(dirname "$0")/.."
./Scripts/build-app.sh
rm -f build/ClaudeUsageBar.zip
ditto -c -k --keepParent build/ClaudeUsageBar.app build/ClaudeUsageBar.zip
echo "Gotowe: build/ClaudeUsageBar.zip"
