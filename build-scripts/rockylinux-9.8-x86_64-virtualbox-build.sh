#!/usr/bin/env bash
# Build the Rocky Linux 9.8 VirtualBox box.
#
# Notes for this host:
#  * ISO comes from a locally downloaded minimal ISO (no online pull):
#    C:/rocky98-iso/Rocky-9.8-x86_64-minimal.iso  (sha256 d338...).
#    packer matches iso_target_path + iso_checksum and skips the download.
#  * Guest Additions: the host VirtualBox is 7.1.18, but the Rocky 9.8 kernel
#    (5.14.0-687.12.1.el9_8) dropped from_timer() in favour of the backported
#    timer_container_of(); GA 7.1.18 AND 7.2.8 both fail to compile vboxguest
#    against it. We override with the VirtualBox 7.2.9 testbuild GA ISO
#    (rev 174038), which is new enough to build on el9_8.
#  * Output VDI/box go on C: (D: is tight).
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
PACKER="${PACKER:-packer}"

PKRVARS="$REPO/os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl"
ISO_LOCAL="C:/rocky98-iso/Rocky-9.8-x86_64-minimal.iso"
ISO_SHA="sha256:d338032cd1cdd41c67139f2f71b4c832c8e4a21943106519db9c7137df7a63d4"
GA_ISO="file:///C:/ga-iso/VBoxGuestAdditions_7.2.9.iso"
GA_SHA="475e658ab8ace675c6fa5cca0a6b33a3afb981d05230dd744934dbf45523d315"
OUTDIR="C:/rocky9-build"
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
