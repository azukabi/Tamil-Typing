#!/bin/sh
# Builds the .deb, .rpm and .AppImage for Intel/AMD and ARM. Run on Linux with Node 22+ and the "rpm" package.
# GitHub does this for us: .github/workflows/linux.yml
set -e
cd "$(dirname "$0")"
V=$(tr -d '[:space:]' < ../shared/version.txt)
npm ci
rm -rf out font; mkdir font
cp node_modules/@fontsource/noto-sans-tamil/files/noto-sans-tamil-tamil-400-normal.woff2 font/tamil.woff2
cp node_modules/@fontsource/noto-sans-tamil/LICENSE font/LICENSE-NotoSansTamil.txt
npx electron-builder --linux deb rpm AppImage --x64 --arm64 --publish never -c.extraMetadata.version="$V.0"
cd out
for f in *.deb *.rpm *.AppImage; do
  case "$f" in *arm64*|*aarch64*) A=ARM64;; *) A=x64;; esac
  mv "$f" "Tamil-Typing-$V-Linux-$A.${f##*.}"
done
ls -lh *.deb *.rpm *.AppImage
