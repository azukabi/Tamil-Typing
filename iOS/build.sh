#!/bin/sh
# Builds Tamil.ipa for real iPhones/iPads. Sideloadly (or Xcode's Run button) signs it with your Apple ID.
set -e
cd "$(dirname "$0")"; TMP=$(mktemp -d)
xcodebuild -project Tamil.xcodeproj -scheme Tamil -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath "$TMP/dd" CODE_SIGNING_ALLOWED=NO MARKETING_VERSION="$(cat ../shared/version.txt)" build | grep -E 'error:|BUILD'
mkdir "$TMP/Payload"; cp -R "$TMP/dd/Build/Products/Release-iphoneos/Tamil.app" "$TMP/Payload/"
rm -f Tamil.ipa; (cd "$TMP" && zip -qry out.ipa Payload); mv "$TMP/out.ipa" Tamil.ipa; rm -rf "$TMP"
echo "Built: $(pwd)/Tamil.ipa"
