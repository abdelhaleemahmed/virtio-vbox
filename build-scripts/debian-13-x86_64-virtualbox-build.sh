#!/usr/bin/env bash
# Build the Debian 13.5 (trixie) x86_64 VirtualBox box.
#
# Notes for this host:
#  * ISO: local netinst at C:/debian13-iso/ (downloaded from cdimage.debian.org,
#    sha256-verified against the official SHA256SUMS). iso_target_path points at it
#    so packer checksum-matches and doesn't re-download.
#  * Guest Additions: Debian 13 ships kernel 6.12, which still has from_timer(), so
#    the host's VBox 7.1.18 GA compiles fine — NO GA override needed (unlike the
#    el9_8/el10 Rocky boxes).
#  * Standard Linux flow: SSH communicator, preseed served over HTTP by packer.
#  * Output VDI/box go on C: (D: is tight).
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
PACKER="${PACKER:-packer}"

PKRVARS="$REPO/os_pkrvars/debian/debian-13-x86_64.pkrvars.hcl"
ISO_LOCAL="C:/debian13-iso/debian-13.5.0-amd64-netinst.iso"
ISO_SHA="sha256:95838884f5ea6c82421dfe6baaa5a639dbbe6756c1e380f9fe7a7cb0c1949d2a"
OUTDIR="C:/debian13-build"
SSH_TIMEOUT="${SSH_TIMEOUT:-60m}"

[ -f "$PKRVARS" ] || { echo "ERROR: pkrvars not found: $PKRVARS"; exit 1; }

cd "$REPO/packer_templates"
"$PACKER" build -force \
  -var 'sources_enabled=["source.virtualbox-iso.vm"]' \
  -var "iso_target_path=$ISO_LOCAL" \
  -var "iso_checksum=$ISO_SHA" \
  -var "output_directory=$OUTDIR" \
  -var "ssh_timeout=$SSH_TIMEOUT" \
  -var-file="$PKRVARS" \
  .
