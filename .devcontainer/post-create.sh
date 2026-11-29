#!/usr/bin/env bash
# Creates the emulator's AVD and points local.properties at the SDK. Safe to
# re-run.
#
# The SDK comes with the image (ghcr.io/drehtuer/android-emulator): platform
# 37.1, build-tools 37.0.0, the emulator and the API 37 ATD system image are
# already installed, so nothing is downloaded here unless the build has moved
# past the image.
set -euo pipefail

: "${ANDROID_HOME:=/opt/android-sdk}"

# Keep these in step with app/build.gradle.kts. API 37 platforms use Android's
# minor-version scheme (37.0, 37.1, ...), so the platform id carries the minor.
# COMPILE_SDK matches compileSdk's minorApiLevel (Compose 1.13 needs 37.1).
# The emulator image is pinned separately: it is the OS the app runs on, not
# the APIs it compiles against.
COMPILE_SDK=37.1
BUILD_TOOLS=37.0.0
# The automated-test (ATD) image the shared image ships: no Play Store, no
# launcher, made to run headless.
SYSTEM_IMAGE="system-images;android-37.0;google_atd;x86_64"
# The target device is a Pixel 10a on Android 17 (API 37). It has no profile in
# the emulator's device catalogue yet, so pixel_9a is the closest hardware
# match; the API level matches the phone exactly.
AVD_DEVICE=pixel_9a
AVD_NAME=pixel9a-api37

# Only what the image does not have. The SDK is writable for the group
# `toolchain`, which builder is in, so a missing package is installed into this
# container; once more than one repository needs it, it belongs in the image.
missing=()
installed="$(sdkmanager --list_installed 2>/dev/null)"
for pkg in "platforms;android-${COMPILE_SDK}" "build-tools;${BUILD_TOOLS}" "$SYSTEM_IMAGE"; do
  grep -q "^ *${pkg//;/\/} " <<<"$installed" || missing+=("$pkg")
done
if [ "${#missing[@]}" -gt 0 ]; then
  echo "==> Installing what the image lacks: ${missing[*]}"
  sdkmanager --install "${missing[@]}" >/dev/null
fi

# The AVD lives in ~/.android/avd, on the shared `android-user` volume, so it
# survives a container rebuild. One created from the google_apis image before
# the move to the shared image is replaced: that image is no longer installed.
config="${HOME}/.android/avd/${AVD_NAME}.avd/config.ini"
if [ -f "$config" ] && ! grep -q 'google_atd' "$config"; then
  echo "==> Replacing AVD '${AVD_NAME}' (made from an image that is gone)"
  avdmanager delete avd --name "$AVD_NAME" >/dev/null || true
fi
echo "==> Creating AVD '${AVD_NAME}' (if missing)"
if ! avdmanager list avd 2>/dev/null | grep -q "Name: ${AVD_NAME}"; then
  echo "no" | avdmanager create avd \
    --name "$AVD_NAME" \
    --package "$SYSTEM_IMAGE" \
    --device "$AVD_DEVICE" \
    --force
fi

# local.properties is gitignored; Android Studio reads sdk.dir from it. Gradle
# falls back to $ANDROID_HOME, so failing to write it is a warning, not an error.
if ! echo "sdk.dir=${ANDROID_HOME}" > "$(dirname "$0")/../local.properties" 2>/dev/null; then
  echo "NOTE: could not write local.properties (workspace not writable by $(id -un))."
  echo "      Gradle will use ANDROID_HOME=${ANDROID_HOME} instead."
fi

echo "==> Done. 'adb devices' to check, './gradlew assembleDebug' to build."
