#!/usr/bin/env bash
# Build DeepFocus and install it on the iPhone (USB or Wi-Fi), then launch it.
# Usage: ./deploy.sh            (default iPhone XR)
#        DEVICE_ID=<id> ./deploy.sh
set -euo pipefail

DEVICE_ID="${DEVICE_ID:-D0674857-3A16-50D9-969F-FCB14758D431}"
BUNDLE_ID="com.votiendat.deepfocus"
cd "$(dirname "$0")"

echo "▶ Generating project…"
xcodegen generate --quiet

echo "▶ Building…"
xcodebuild -project DeepFocus.xcodeproj -scheme DeepFocus \
  -destination "id=$DEVICE_ID" \
  -derivedDataPath build -allowProvisioningUpdates \
  ENTITLEMENTS_SUFFIX=-PersonalTeam build -quiet

echo "▶ Installing…"
xcrun devicectl device install app --device "$DEVICE_ID" \
  build/Build/Products/Debug-iphoneos/DeepFocus.app 2>&1 | grep -v "No provider was found" || true

echo "▶ Launching…"
xcrun devicectl device process launch --terminate-existing \
  --device "$DEVICE_ID" "$BUNDLE_ID" 2>&1 | grep -v "No provider was found"

echo "✅ Done"
