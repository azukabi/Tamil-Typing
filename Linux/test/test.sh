#!/bin/bash
# Installs the app for real, opens it as a normal user, plays speech into a fake microphone, checks that text
# appears, and removes the app again.   test.sh <file.deb|file.rpm|file.AppImage> [recording.wav]
# The free espeak voice is too robotic to be understood as Tamil, so with it any written text counts. With a real
# Tamil recording the text must contain one of the words in shared/test/drive.mjs.
set -e
F=$(realpath "$1"); HERE=$(cd "$(dirname "$0")" && pwd); W=$(mktemp -d); chmod 755 "$W"
if [ -n "$2" ]; then cp "$2" "$W/say.wav"; HEARD="wrote the Tamil words"
else export EXPECT="\\S{3}"; HEARD="heard speech and wrote text"; espeak-ng -v ta -s 125 -w "$W/say.wav" "இன்று மழை பெய்கிறது. குழந்தைகள் வீட்டில் விளையாடுகிறார்கள்."; fi
chmod 644 "$W/say.wav"
case "$F" in
  *.deb) apt-get install -y "$F" >/dev/null; RUN=tamil-typing;;
  *.rpm) dnf install -y -q "$F" >/dev/null; RUN=tamil-typing;;
  *.AppImage) cp "$F" "$W/app.AppImage"; chmod 755 "$W/app.AppImage"; RUN="$W/app.AppImage";;
esac
# a container shares the kernel of its Ubuntu host; real Fedora does not have this Ubuntu-only restriction
[ ! -e /etc/fedora-release ] || sysctl -qw kernel.apparmor_restrict_unprivileged_userns=0 || true
id tester >/dev/null 2>&1 || useradd -m tester
su tester -c "cd; env -i HOME=/home/tester USER=tester LANG=C.UTF-8 PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin xvfb-run -a '$RUN' --enable-logging=stderr --remote-debugging-port=9222 --use-fake-device-for-media-stream --use-file-for-fake-audio-capture='$W/say.wav'" > "$W/log" 2>&1 &
OK=0; node "$HERE/../../shared/test/drive.mjs" speech || OK=1
pgrep -u tester -af 'type=renderer' | grep -o -- '--no-sandbox' | sort -u | sed 's/^/note: started with /' || true
pkill -u tester || true; sleep 2
[ $OK = 0 ] || { echo "--- app log"; tail -40 "$W/log"; echo "--- system"; dmesg 2>/dev/null | grep -iE 'apparmor.*(tamil|userns)|trap' | tail -8; ls -l /etc/apparmor.d/tamil* /opt/Tamil*/chrome-sandbox 2>/dev/null; exit 1; }
case "$F" in
  *.deb) apt-get remove -y tamil-typing >/dev/null;;
  *.rpm) dnf remove -y -q tamil-typing >/dev/null;;
esac
if command -v tamil-typing; then echo "uninstall left the app behind"; exit 1; fi
echo "$(basename "$F"): started, $HEARD, removed: OK"
