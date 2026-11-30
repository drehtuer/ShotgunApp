# Devcontainer for Shotgun!: the shared android-emulator build container
# (https://github.com/drehtuer/BuildContainers) - JDK 21, the Android SDK with
# platform 37.1 and build-tools 37.0.0, the emulator and an API 37 ATD system
# image - plus the one thing only this repository needs.
#
# CI builds in `ghcr.io/drehtuer/android`, which is exactly the layers this
# image starts from, so a red CI build reproduces here. Renovate moves the
# digest below and the one in the workflows together, in one pull request.
FROM ghcr.io/drehtuer/android-emulator:latest@sha256:a3b434e6dd588906b0e71721dccd84c4216cc846fbb79727b1dd8e62ab4e395a

# hadolint ignore=DL3002
USER root

# netcat for `connect-device.sh discover`, which finds the phone's random
# wireless-debugging port by scanning, because mDNS does not cross the
# container's NAT.
# hadolint ignore=DL3008
RUN apt-get update \
 && apt-get install -y --no-install-recommends netcat-openbsd \
 && rm -rf /var/lib/apt/lists/*

USER builder
