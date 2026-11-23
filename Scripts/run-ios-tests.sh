#!/usr/bin/env bash
set -euo pipefail
# EXAMPLE: IOS_PROJECT=MyApp.xcodeproj IOS_SCHEME=MyApp IOS_SIMULATOR='iPhone 17 Pro' ./scripts/run-ios-tests.sh
: "${IOS_PROJECT:?Set IOS_PROJECT to your existing .xcodeproj path}"
: "${IOS_SCHEME:?Set IOS_SCHEME to an existing shared scheme}"
: "${IOS_SIMULATOR:?Set IOS_SIMULATOR to an installed simulator name}"
mkdir -p .artifacts
xcodebuild test -project "$IOS_PROJECT" -scheme "$IOS_SCHEME" -destination "platform=iOS Simulator,name=$IOS_SIMULATOR" -resultBundlePath ".artifacts/TestResults-$(date +%Y%m%d%H%M%S).xcresult" -enableCodeCoverage YES
