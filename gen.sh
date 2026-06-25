#!/usr/bin/env bash
# Regenerate LeTiroir.xcodeproj from project.yml (the .xcodeproj is gitignored).
# Requires XcodeGen: brew install xcodegen
set -euo pipefail
cd "$(dirname "$0")"
xcodegen generate
echo "Generated LeTiroir.xcodeproj — open it or build with:"
echo "  xcodebuild -scheme LeTiroir -destination 'platform=iOS Simulator,name=iPhone 17' build"
