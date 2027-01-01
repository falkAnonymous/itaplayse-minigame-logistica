#!/usr/bin/env bash
# Rebuild do APK Android 3D (joystick virtual). Usa as ferramentas já
# baixadas para a versão Quest em ../../quest-logistica-tools.
set -euo pipefail
BASE="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$BASE/../../quest-logistica-tools"
export JAVA_HOME="$TOOLS/jdk17"
export ANDROID_HOME="$TOOLS/android-sdk"
export PATH="$JAVA_HOME/bin:$PATH"
cd "$BASE/jogo"
"$TOOLS/godot/Godot_v4.3-stable_linux.x86_64" --headless --path . --import
"$TOOLS/godot/Godot_v4.3-stable_linux.x86_64" --headless --path . \
  --export-debug "Android" "$BASE/ItaplayseMinigameLogistica-Android.apk"
"$ANDROID_HOME/build-tools/34.0.0/apksigner" verify \
  "$BASE/ItaplayseMinigameLogistica-Android.apk"
ls -lh "$BASE/ItaplayseMinigameLogistica-Android.apk"
