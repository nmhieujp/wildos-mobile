#!/bin/sh
# Installs our packages (built by tools/build.sh packages) and what the
# encrypted root needs to unlock at boot.
set -e
export DEBIAN_FRONTEND=noninteractive

# libcamera-dev is only for building against our libcamera. oriole-modem
# (wild-cbd, D110) boots the Pixel's modem and goes on the Pixel only: $1 is
# the image's RAUC compatible, wildos-mobile-<device>.
skip="-e /libcamera-dev_"
case "${1:-}" in *-google-oriole) ;; *) skip="$skip -e /oriole-modem_" ;; esac
# samsung-a71 bring-up: two packages cannot install on any fresh
# build today, and neither is part of a first boot. wild-link needs
# wildos-link, which is UPSTREAM_PENDING (unpinned, SSH-only source
# in packages/wildos-link/upstream.conf), so no wildos-link deb is
# ever built. wildos-android needs waydroid, which is in neither
# Mobian trixie nor the Debian components this image configures
# (it is in Debian contrib). Skip both for this device until those
# upstreams are resolved; the skips are named in the port log.
case "${1:-}" in *-samsung-a71) skip="$skip -e /wild-link_ -e /wildos-android_" ;; esac
# shellcheck disable=SC2086
debs="$(ls /var/cache/wildos-debs/*.deb | grep -v $skip)"

# shellcheck disable=SC2086
apt-get install -y --no-install-recommends $debs cryptsetup-initramfs
rm -rf /var/cache/wildos-debs
