#!/usr/bin/env bash
# Boots the AVD headless and waits until it is ready.
set -euo pipefail
AVD_NAME="${1:-pixel9a-api37}"

# /dev/kvm arrives with the host's group; `sudo host-access` (the
# devcontainer's postStartCommand) puts builder into it. Without write access
# the emulator refuses x86_64 images altogether.
if [ ! -e /dev/kvm ]; then
  echo "ERROR: /dev/kvm not present - check the --device=/dev/kvm runArg and KVM on the host." >&2
  exit 1
elif [ ! -w /dev/kvm ]; then
  echo "ERROR: /dev/kvm is not writable by $(id -un). Run 'sudo host-access', then open a new shell." >&2
  exit 1
fi

"${ANDROID_HOME}/emulator/emulator" -avd "$AVD_NAME" \
  -no-window -no-audio -no-boot-anim -gpu swiftshader_indirect \
  >/tmp/emulator.log 2>&1 &

echo "==> Booting ${AVD_NAME} (log: /tmp/emulator.log)"
adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do
  sleep 2
done
echo "==> Ready."
adb devices
