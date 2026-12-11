#!/bin/bash
# Creates build/ClaudeUsageBar.zip, ready to attach to a GitHub Release.
set -euo pipefail
cd "$(dirname "$0")/.."
./Scripts/build-app.sh
rm -f build/ClaudeUsageBar.zip
ditto -c -k --norsrc --keepParent build/ClaudeUsageBar.app build/ClaudeUsageBar.zip
echo "Done: build/ClaudeUsageBar.zip"
