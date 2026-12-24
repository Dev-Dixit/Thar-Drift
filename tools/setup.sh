#!/usr/bin/env bash
# Installs Godot and everything needed to test, screenshot and export the game
# for Android and web on a fresh Ubuntu cloud machine. Safe to run again.
# Usage: bash tools/setup.sh
set -euo pipefail

V=4.7.2
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOME_DIR="${GODOT_HOME:-$HOME/godot-tools}"
SDK="$HOME_DIR/android-sdk"
TEMPLATES="$HOME/.local/share/godot/export_templates/$V.stable"
BASE="https://github.com/godotengine/godot/releases/download/$V-stable"
KEYSTORE="$ROOT/tools/debug.keystore"
SUDO=""; [ "$(id -u)" -eq 0 ] || SUDO="sudo"
mkdir -p "$HOME_DIR" "$TEMPLATES"

fetch() { # url, output file
  if ! curl -fsSL --retry 3 -o "$2" "$1"; then
    echo "SETUP FAILED: could not download $1"
    echo "Allow github.com and release-assets.githubusercontent.com in this cloud environment's network access."
    exit 1
  fi
}

# 1. System packages: virtual screen, software OpenGL, Android signing tools
need=()
command -v Xvfb       >/dev/null || need+=(xvfb)
command -v apksigner  >/dev/null || need+=(apksigner)
command -v zipalign   >/dev/null || need+=(zipalign)
command -v adb        >/dev/null || need+=(adb)
command -v keytool    >/dev/null || need+=(openjdk-21-jdk-headless)
command -v unzip      >/dev/null || need+=(unzip)
ldconfig -p | grep -q libGL.so.1 || need+=(libgl1 libgl1-mesa-dri)
if [ "${#need[@]}" -gt 0 ]; then
  $SUDO apt-get update -qq || true
  $SUDO apt-get install -y -qq "${need[@]}" >/dev/null
fi

# 2. Godot editor binary
if [ ! -x "$HOME_DIR/godot-$V" ]; then
  fetch "$BASE/Godot_v$V-stable_linux.x86_64.zip" "$HOME_DIR/godot.zip"
  unzip -oq "$HOME_DIR/godot.zip" -d "$HOME_DIR"
  mv "$HOME_DIR/Godot_v$V-stable_linux.x86_64" "$HOME_DIR/godot-$V"
  rm -f "$HOME_DIR/godot.zip"
fi
$SUDO ln -sf "$HOME_DIR/godot-$V" /usr/local/bin/godot

# 3. Export templates (only the ones we use)
if [ ! -f "$TEMPLATES/version.txt" ]; then
  fetch "$BASE/Godot_v$V-stable_export_templates.tpz" "$HOME_DIR/templates.tpz"
  unzip -ojq "$HOME_DIR/templates.tpz" \
    templates/web_nothreads_release.zip templates/web_nothreads_debug.zip \
    templates/android_release.apk templates/android_debug.apk \
    templates/version.txt -d "$TEMPLATES"
  rm -f "$HOME_DIR/templates.tpz"
fi

# 4. Small Android SDK folder built from the Ubuntu packages
mkdir -p "$SDK/platform-tools" "$SDK/build-tools/36.0.0"
ln -sf "$(command -v adb)"       "$SDK/platform-tools/adb"
ln -sf "$(command -v apksigner)" "$SDK/build-tools/36.0.0/apksigner"
ln -sf "$(command -v zipalign)"  "$SDK/build-tools/36.0.0/zipalign"

# 5. Test signing key. Committed on purpose, so each new APK installs over the
#    last one. It is NOT for the Play Store.
if [ ! -f "$KEYSTORE" ]; then
  keytool -genkeypair -keystore "$KEYSTORE" -storepass android -keypass android \
    -alias androiddebugkey -dname "CN=Android Debug,O=Android,C=US" \
    -keyalg RSA -keysize 2048 -validity 10000 2>/dev/null
fi

# 6. Tell Godot where everything is
JAVA_DIR="$(dirname "$(dirname "$(readlink -f "$(command -v keytool)")")")"
mkdir -p "$HOME/.config/godot"
cat > "$HOME/.config/godot/editor_settings-${V%.*}.tres" <<EOF
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_DIR"
export/android/android_sdk_path = "$SDK"
export/android/debug_keystore = "$KEYSTORE"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
EOF

# 7. Signing details for release builds, read by tools/export.sh
cat > "$HOME_DIR/env.sh" <<EOF
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYSTORE"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="androiddebugkey"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="android"
EOF

echo "SETUP OK: Godot $(godot --version --headless 2>/dev/null | tail -1)"
echo "Before exporting an APK run: source $HOME_DIR/env.sh"
