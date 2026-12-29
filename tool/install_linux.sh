#!/usr/bin/env bash
# Builds the app and its alarm daemon, installs both for the current user and
# starts the daemon now and at every login.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v paplay > /dev/null; then
  echo "paplay is missing. Run: sudo apt install pulseaudio-utils" >&2
  exit 1
fi

target="$HOME/.local/lib/threshold"
units="$HOME/.config/systemd/user"
launchers="$HOME/.local/share/applications"

flutter pub get
(cd app && flutter build linux --release)
mkdir -p build
dart compile exe daemon/bin/threshold_alarmd.dart -o build/threshold-alarmd

rm -rf "$target"
mkdir -p "$target" "$units" "$launchers"
cp -r app/build/linux/x64/release/bundle/. "$target"
cp build/threshold-alarmd "$target"

cat > "$units/threshold-alarmd.service" << EOF
[Unit]
Description=Threshold alarms
StartLimitIntervalSec=0

[Service]
ExecStart="$target/threshold-alarmd" "$target/data/flutter_assets/assets/sounds/alarm.wav"
Restart=always
RestartSec=2

[Install]
WantedBy=default.target
EOF

cat > "$launchers/app.threshold.system.desktop" << EOF
[Desktop Entry]
Type=Application
Name=Threshold
Exec="$target/threshold"
Icon=alarm-symbolic
Categories=Utility;
EOF

systemctl --user daemon-reload
systemctl --user enable threshold-alarmd.service
systemctl --user restart threshold-alarmd.service
echo "Installed. Open Threshold from the menu."
