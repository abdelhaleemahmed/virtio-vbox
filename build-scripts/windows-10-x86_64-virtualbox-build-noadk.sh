#!/usr/bin/env bash
# Build the Windows 10 Enterprise LTSC 2021 (en-US) VirtualBox box
# ===  NO-ADK method (IMAPI2 answer CD + vboxmanage attach)  ===
#
# This is the alternative to windows-10-x86_64-virtualbox-build.sh (the native
# `cd_files`/oscdimg method). Use this one when the Windows ADK / oscdimg is NOT
# installed. Both produce the same box; only the answer-file *delivery* differs.
#
# How it works (see the unattended-install chapter, "Case study"):
#   1. Build C:/win10-iso/autounattend.iso from the current Autounattend.xml with
#      Windows' built-in IMAPI2 (New-AnswerIso.ps1) -- no external CD-ISO tool.
#   2. Tell packer NOT to build its own CD (cd_files=[]), and attach our ISO as a
#      DVD via a `vboxmanage` storageattach (SATA port 10). Windows Setup
#      auto-detects Autounattend.xml at the CD root.
#
# A floppy does NOT work here (Win10 Setup ignores packer's FAT12 8.3 name).
# Antivirus: exclude C:/win10-build-virtualbox and C:/vagrant-storage-labs/vms first.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
PACKER="${PACKER:-packer}"

PKRVARS="$REPO/os_pkrvars/windows/windows-10-x86_64.pkrvars.hcl"   # shared, native pkrvars
ISO_LOCAL="C:/win10-iso/en-us_windows_10_enterprise_ltsc_2021_x64.iso"
ISO_SHA="sha256:c90a6df8997bf49e56b9673982f3e80745058723a707aef8f22998ae6479597d"
OUTDIR="C:/win10-build"
ANSWER_XML="$REPO/packer_templates/win_answer_files/10/Autounattend.xml"
ANSWER_ISO="C:/win10-iso/autounattend.iso"

[ -f "$PKRVARS" ] || { echo "ERROR: pkrvars not found: $PKRVARS"; exit 1; }

# 1. (Re)build the answer-file ISO from the current Autounattend.xml via IMAPI2.
echo "Building answer ISO with IMAPI2 (no ADK needed)..."
pwsh -NoProfile -File "$REPO/New-AnswerIso.ps1" -SourcePath "$ANSWER_XML" -OutputIso "$ANSWER_ISO"

# 2. Build: the no-ADK overlay var-file sets cd_files=[] and the vboxmanage
#    storageattach (native HCL — the exact config that built the original box).
OVERLAY="$REPO/os_pkrvars/windows/windows-10-x86_64-noadk-overlay.pkrvars.hcl"
[ -f "$OVERLAY" ] || { echo "ERROR: overlay not found: $OVERLAY"; exit 1; }

cd "$REPO/packer_templates"
"$PACKER" build -force \
  -var 'sources_enabled=["source.virtualbox-iso.vm"]' \
  -var "iso_target_path=$ISO_LOCAL" \
  -var "iso_checksum=$ISO_SHA" \
  -var "output_directory=$OUTDIR" \
  -var-file="$PKRVARS" \
  -var-file="$OVERLAY" \
  .
