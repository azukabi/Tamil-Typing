#!/bin/sh
# Packages Tamil-Windows.zip from ../shared/web. Runs on the Mac.
set -e
cd "$(dirname "$0")"; T=$(mktemp -d); P="$T/Tamil-Windows"
cp -R package "$P"; cp -R ../shared/web "$P/web"
swiftc -O ../shared/make_icon.swift -o "$T/make_icon"
for s in 16 24 32 48 64 128 256; do "$T/make_icon" "$T/i$s.png" $s mac; done
python3 - "$T" "$P/Tamil.ico" <<'PY'
import struct, sys
d, out = sys.argv[1:]; sizes = [16, 24, 32, 48, 64, 128, 256]
data = [open(f"{d}/i{s}.png", "rb").read() for s in sizes]
off = 6 + 16 * len(sizes); ents = b""
for s, b in zip(sizes, data):
    ents += struct.pack("<BBBBHHII", s % 256, s % 256, 0, 0, 1, 32, len(b), off); off += len(b)
open(out, "wb").write(struct.pack("<HHH", 0, 1, len(sizes)) + ents + b"".join(data))
PY
printf '@echo off\r\npowershell -NoProfile -ExecutionPolicy Bypass -File "%%~dp0install.ps1"\r\nif errorlevel 1 pause\r\n' > "$P/Install Tamil.cmd"
for f in "$P"/*.ps1; do perl -pi -e 's/\r?\n/\r\n/' "$f"; done
rm -f Tamil-Windows.zip; (cd "$T" && zip -qrX out.zip Tamil-Windows); mv "$T/out.zip" Tamil-Windows.zip; rm -rf "$T"
echo "Built: $(pwd)/Tamil-Windows.zip"
