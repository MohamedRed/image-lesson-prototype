#!/usr/bin/env bash
# Device-only offline build for a test lab that re-signs uploaded apps.
set -euo pipefail

cd "$(dirname "$0")/../../.."
grep -Fq 'LiiveRideFeature.mockAppView()' image-lesson-prototype/image_lesson_prototypeApp.swift
grep -Fq 'RideSharingView(service: MockRideSharingService()' Packages/RideSharingFeature/Sources/RideSharingFeature/RideSharingFeature.swift

work=$(mktemp -d "$RUNNER_TEMP/ride-device.XXXXXX")
xcodebuild -quiet build -project Packages/RideSharingFeature/ci/RideReference.xcodeproj \
    -scheme RideReference -configuration Debug -sdk iphoneos \
    -destination 'generic/platform=iOS' -derivedDataPath "$work/build" \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO

app="$work/build/Build/Products/Debug-iphoneos/RideReference.app"
[[ "$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")" == com.liive.ride.reference ]]
[[ "$(plutil -extract CFBundleSupportedPlatforms.0 raw "$app/Info.plist")" == iPhoneOS ]]
xcrun lipo "$app/RideReference" -verify_arch arm64
xcrun vtool -show-build "$app/RideReference" | grep -E 'platform +IOS$'
test ! -f "$app/embedded.mobileprovision"
test -n "$(find "$app" -name schibsted_grotesk_variable.ttf -print)"

mkdir "$work/Payload"
ditto "$app" "$work/Payload/RideReference.app"
cd "$work"
ipa="$RUNNER_TEMP/LiiveRide-offline-unsigned.ipa"
ditto -c -k --norsrc --keepParent Payload "$ipa"
unzip -tq "$ipa"
echo "Verified unsigned arm64 iPhoneOS package for lab re-signing"
