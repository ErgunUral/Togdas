#!/usr/bin/env bash
set -u
check() { if command -v "$1" >/dev/null 2>&1; then printf '[OK] %s: %s\n' "$1" "$(command -v "$1")"; else printf '[MISSING] %s\n' "$1"; fi; }
for x in xcodebuild xcrun swift opencode node npx; do check "$x"; done
if command -v xcodebuild >/dev/null 2>&1; then xcodebuild -version; fi
if command -v xcrun >/dev/null 2>&1; then xcrun simctl list devices available | head -30; fi
printf '\nRepo root: %s\n' "$(pwd)"
if command -v xcodebuild >/dev/null 2>&1; then xcodebuild -list 2>&1 | head -70; fi
