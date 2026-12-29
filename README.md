# Threshold

Time, tasks and goals as an RPG, for Linux Mint and Android. Offline, no account.

**Status: phase 0.** The app only contains an alarm test screen.

## Layout

| Folder | Contents |
|---|---|
| `packages/core` | Rules in plain Dart: when an alarm waits, rings or is missed |
| `app` | Flutter app. The Android alarm code is Kotlin, in `app/android` |
| `daemon` | Linux background process that rings alarms |
| `tool` | Install script |

## Set up the computer once

```bash
sudo apt install git curl unzip xz-utils clang cmake ninja-build pkg-config \
  libgtk-3-dev liblzma-dev libstdc++-14-dev openjdk-21-jdk pulseaudio-utils adb
```

Install [Flutter](https://docs.flutter.dev/install) 3.50.4 or newer. For Android builds,
also install [Android Studio](https://developer.android.com/studio), open it once so it
downloads the SDK, then run `flutter doctor`.

## Linux

```bash
./tool/install_linux.sh
```

This builds and installs everything for your user. Run it again to update. Then open
Threshold from the menu.

```bash
systemctl --user status threshold-alarmd     # is it running?
journalctl --user -u threshold-alarmd -n 50  # what went wrong?
```

To remove it (your data stays in `~/.local/share/threshold`):

```bash
systemctl --user disable --now threshold-alarmd
rm -r ~/.local/lib/threshold ~/.config/systemd/user/threshold-alarmd.service \
  ~/.local/share/applications/app.threshold.system.desktop
```

## Android

Create your signing key once. Back up the `.jks` file and its password: without them you
can only update the app by uninstalling it, which deletes its data.

```bash
keytool -genkeypair -v -keystore ~/threshold-key.jks -alias threshold \
  -keyalg RSA -keysize 4096 -validity 20000
```

Create `app/android/key.properties`. Git ignores this file.

```properties
storeFile=/home/YOU/threshold-key.jks
storePassword=YOUR_PASSWORD
keyAlias=threshold
keyPassword=YOUR_PASSWORD
```

Turn on USB debugging on the phone, connect it, then:

```bash
cd app
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## Tests

```bash
flutter analyze
(cd packages/core && dart test)
(cd daemon && dart test)
```
