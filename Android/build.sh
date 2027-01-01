#!/bin/sh
# Builds Tamil-Typing-<version>-Android.apk with the Android SDK tools (no Gradle). Keep keys/: updates must be signed with the same key.
set -e
cd "$(dirname "$0")"
SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"; BT="$SDK/build-tools/36.0.0"; JAR="$SDK/platforms/android-36/android.jar"
export JAVA_HOME="${JAVA_HOME:-/Applications/Android Studio.app/Contents/jbr/Contents/Home}"; J="$JAVA_HOME/bin"
T=$(mktemp -d); VERSION=$(cat ../shared/version.txt); CODE=$(echo "$VERSION" | awk -F. '{print $1*100+$2}'); OUT=Tamil-Typing-$VERSION-Android.apk; rm -f Tamil-Typing*.apk
if [ ! -f keys/release.jks ]; then
  mkdir -p keys; (umask 077; LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32 > keys/password.txt)
  "$J/keytool" -genkeypair -keystore keys/release.jks -storepass:file keys/password.txt -alias app -keyalg RSA -keysize 3072 -validity 10950 -dname "CN=Tamil"
fi
"$BT/aapt2" compile --dir res -o "$T/res.zip"
mkdir "$T/assets"; cp -R ../shared/web "$T/assets/web"
"$BT/aapt2" link -o "$T/a.apk" -I "$JAR" --manifest AndroidManifest.xml -A "$T/assets" -0 data -0 gz \
  --min-sdk-version 27 --target-sdk-version 34 --version-code "$CODE" --version-name "$VERSION" "$T/res.zip"
"$J/javac" -nowarn -source 11 -target 11 -classpath "$JAR" -d "$T/classes" $(find src -name '*.java') 2>&1 | grep -v '^warning\|^Note\|warnings\?$' || true
"$BT/d8" --release --min-api 27 --lib "$JAR" --output "$T" $(find "$T/classes" -name '*.class')
(cd "$T" && zip -q a.apk classes.dex)
"$BT/zipalign" -f 4 "$T/a.apk" "$T/b.apk"
"$BT/apksigner" sign --ks keys/release.jks --ks-pass file:keys/password.txt --out "$OUT" "$T/b.apk"
"$BT/apksigner" verify "$OUT" && rm -rf "$T" "$OUT.idsig"
echo "Built: $(pwd)/$OUT"
