#!/bin/sh
# Builds Tamil-Typing-<version>-iPhone.ipa for real iPhones/iPads. Sideloadly (or Xcode's Run button) signs it with your Apple ID.
set -e
cd "$(dirname "$0")"; TMP=$(mktemp -d); OUT="Tamil-Typing-$(cat ../shared/version.txt)-iPhone.ipa"
xcodebuild -project Tamil-Typing.xcodeproj -scheme Tamil -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath "$TMP/dd" CODE_SIGNING_ALLOWED=NO MARKETING_VERSION="$(cat ../shared/version.txt)" build | grep -E 'error:|BUILD'
mkdir "$TMP/Payload"; cp -R "$TMP/dd/Build/Products/Release-iphoneos/Tamil Typing.app" "$TMP/Payload/"
rm -f Tamil-Typing*.ipa; (cd "$TMP" && zip -qry out.ipa Payload); mv "$TMP/out.ipa" "$OUT"; rm -rf "$TMP"
echo "Built: $(pwd)/$OUT"
