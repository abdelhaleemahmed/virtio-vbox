#!/usr/bin/env bash
# Build the Rocky Linux 10.2 VirtualBox box (update from 10.1).
#
# Notes for this host (same constraints as the 9.8 build):
#  * ISO comes from a locally downloaded minimal ISO (fast mirror picked by
#    mirrormanager): C:/rocky102-iso/Rocky-10.2-x86_64-minimal.iso
#    (sha256 aac6...). packer matches iso_target_path + iso_checksum, no re-download.
#  * Guest Additions: host VirtualBox is 7.1.18, but the el10 kernel dropped
#    from_timer() (backported timer_container_of), so GA 7.1.18 / 7.2.8 fail to
#    compile vboxguest. Override with the VirtualBox 7.2.9 testbuild GA ISO, the
#    same fix used for Rocky 9.8.
#  * Output VDI/box go on C: (D: is tight).
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
PACKER="${PACKER:-packer}"

PKRVARS="$REPO/os_pkrvars/rockylinux/rockylinux-10-x86_64.pkrvars.hcl"
ISO_LOCAL="C:/rocky102-iso/Rocky-10.2-x86_64-minimal.iso"
ISO_SHA="sha256:aac6ac3ce781b91a91ce78463405f66c611a5dca4b3840c79e5e01d97302f6c8"
GA_ISO="file:///C:/ga-iso/VBoxGuestAdditions_7.2.9.iso"
GA_SHA="475e658ab8ace675c6fa5cca0a6b33a3afb981d05230dd744934dbf45523d315"
OUTDIR="C:/rocky10-build"
SSH_TIMEOUT="${SSH_TIMEOUT:-120m}"

[ -f "$PKRVARS" ] || { echo "ERROR: pkrvars not found: $PKRVARS"; exit 1; }

cd "$REPO/packer_templates"
"$PACKER" build -force \
  -var 'sources_enabled=["source.virtualbox-iso.vm"]' \
  -var "iso_target_path=$ISO_LOCAL" \
  -var "iso_checksum=$ISO_SHA" \
  -var "vbox_guest_additions_url=$GA_ISO" \
  -var "vbox_guest_additions_sha256=$GA_SHA" \
  -var "output_directory=$OUTDIR" \
  -var "ssh_timeout=$SSH_TIMEOUT" \
  -var-file="$PKRVARS" \
  .
