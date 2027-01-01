# Tamil

Speak Tamil, read English. Works fully offline: speech is recognised and translated on the device.

| Device | File | How to install |
|---|---|---|
| **Mac** (macOS 13.3+) | `macOS/Tamil.app` | Drag it into Applications. For another Mac send `Tamil-macOS.zip`; there, allow it once in System Settings > Privacy & Security > Open Anyway. |
| **Android** (8.1+) | `Android/Tamil.apk` | Send it to the phone, tap it, allow "install unknown apps". |
| **Windows** 10/11 | `Windows/Tamil-Windows.zip` | Extract everything, double-click **Install Tamil.cmd** (SmartScreen: More info > Run anyway). Uses Microsoft Edge. |
| **iPhone / iPad** (iOS 16.4+) | `iOS/Tamil.xcodeproj` or `iOS/Tamil.ipa` | See below. |

## iPhone
1. Open **Xcode-26** > Settings > Accounts > **+** > Apple ID, and sign in.
2. Plug in the iPhone, open `iOS/Tamil.xcodeproj`, pick the iPhone at the top, press Run.
3. First time: on the iPhone, Settings > General > VPN & Device Management > trust your Apple ID.

Or drop `Tamil.ipa` into Sideloadly. With a free Apple ID the app stops after 7 days and must be installed again.

## Using it
- Press **Speak**, allow the microphone, talk, press **Stop**. Short pauses between sentences give better translations.
- Tap the Tamil text to correct a wrong word; the English updates.
- **Open audio** translates a recording or voice note.
- Recognition is not perfect (tinyasr's own benchmark: about 1 Tamil word in 4 has some error). Don't rely on it for medical, legal or safety decisions.

## Building from GitHub
The repository holds the source only. After cloning, run `sh shared/fetch-models.sh` once (downloads about 230 MB), then the `build.sh` of the platform you want; that makes the files in the table above. Needs a Mac with Xcode; Android also needs the Android SDK and Android Studio.

## Changing it
Everything shared is in `shared/web`. After editing, run `sh macOS/build.sh`, `sh Android/build.sh`, `sh iOS/build.sh`, `sh Windows/build.sh`.
Back up `Android/keys/` and keep it private: Android updates must be signed with it.

## Made with
tinyasr (Apache-2.0), IndicTrans2 by AI4Bharat (MIT; int8 ONNX export by hari31416), ONNX Runtime Web (MIT).
