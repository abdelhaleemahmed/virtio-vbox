#!/usr/bin/env bash
# Build the Windows 10 Enterprise LTSC 2021 (en-US) VirtualBox box.
#
# Notes for this host:
#  * ISO: local en-US x64 LTSC 2021 volume media at C:/win10-iso/ (verified).
#    iso_target_path points at it so packer checksum-matches and does NOT copy
#    a second 4.5GB (C: is at ~56GB free).
#  * Activation: Autounattend bakes the LTSC 2021 GVLK (KMS client). No KMS host
#    is contacted during the build; activation happens later (KMS or MAK).
#  * Guest Additions on Windows install from a signed installer (no kernel
#    module compile), so the el-kernel from_timer issue does NOT apply here.
#  * Size: scripts/windows/* already do CompactOS + WinSxS /ResetBase + zero-fill.
#  * Output VDI/box go on C: (D: is tight).
#
#  Answer-file delivery: bento's NATIVE `cd_files` burns Autounattend.xml to a CD
#  with `oscdimg` (Windows ADK Deployment Tools). The ADK does not put oscdimg on
#  PATH, and packer searches PATH for it, so we prepend the ADK Oscdimg dir below.
#  (The earlier IMAPI2 + vboxmanage storageattach approach is the no-ADK fallback,
#  documented in the unattended-install chapter.)
#
#  Speed: add antivirus real-time exclusions for C:/win10-build-virtualbox and
#  C:/vagrant-storage-labs/vms BEFORE building, or the DISM cleanup crawls for hours.
set -euo pipefail

# Put the ADK Deployment Tools (oscdimg) on PATH for packer's native cd_files.
ADK_OSCDIMG="/c/Program Files (x86)/Windows Kits/10/Assessment and Deployment Kit/Deployment Tools/amd64/Oscdimg"
export PATH="$ADK_OSCDIMG:$PATH"
command -v oscdimg >/dev/null || { echo "ERROR: oscdimg not found on PATH ($ADK_OSCDIMG). Install ADK Deployment Tools."; exit 1; }

REPO="$(cd "$(dirname "$0")/.." && pwd)"
PACKER="${PACKER:-packer}"

PKRVARS="$REPO/os_pkrvars/windows/windows-10-x86_64.pkrvars.hcl"
ISO_LOCAL="C:/win10-iso/en-us_windows_10_enterprise_ltsc_2021_x64.iso"
ISO_SHA="sha256:c90a6df8997bf49e56b9673982f3e80745058723a707aef8f22998ae6479597d"
OUTDIR="C:/win10-build"

[ -f "$PKRVARS" ] || { echo "ERROR: pkrvars not found: $PKRVARS"; exit 1; }

cd "$REPO/packer_templates"
"$PACKER" build -force \
  -var 'sources_enabled=["source.virtualbox-iso.vm"]' \
  -var "iso_target_path=$ISO_LOCAL" \
  -var "iso_checksum=$ISO_SHA" \
  -var "output_directory=$OUTDIR" \
  -var-file="$PKRVARS" \
  .
