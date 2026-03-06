#!/usr/bin/env bash
# convert_box_to_vdi.sh — Repackage a Vagrant VirtualBox .box to use VDI instead of VMDK.
#
# Called as a Packer shell-local post-processor after the vagrant post-processor.
# Environment variables (set by Packer):
#   BOX_PATH    - absolute path to the .box file to repackage
#   DISK_FORMAT - disk format requested (skip conversion if not "VDI")
#
# Requirements: VBoxManage (installed with VirtualBox on the build machine)
#
# Why:
#   VBoxManage export (used internally by the vagrant post-processor) always
#   emits VMDK because VMDK is the OVF standard disk format. VDI boxes cannot
#   be shrunk with VBoxManage modifyhd --compact after the guest has been
#   running for a while. This script converts the VMDK inside the .box to VDI
#   so that `vagrant up` imports a VDI, and users can compact it later with:
#     VBoxManage modifyhd --compact /path/to/disk.vdi
set -euo pipefail

BOX_PATH="${BOX_PATH:?BOX_PATH env var required}"
DISK_FORMAT="${DISK_FORMAT:-VDI}"

# Only convert when disk format is VDI
if [[ "${DISK_FORMAT^^}" != "VDI" ]]; then
  echo "convert_box_to_vdi: DISK_FORMAT=${DISK_FORMAT}, skipping conversion."
  exit 0
fi

if [[ ! -f "${BOX_PATH}" ]]; then
  echo "convert_box_to_vdi: box not found: ${BOX_PATH}" >&2
  exit 1
fi

# Require VBoxManage
if ! command -v VBoxManage &>/dev/null; then
  echo "convert_box_to_vdi: VBoxManage not found — VirtualBox must be installed on the build machine." >&2
  exit 1
fi

TMPDIR="$(mktemp -d)"
trap 'rm -rf "${TMPDIR}"' EXIT

echo "convert_box_to_vdi: extracting ${BOX_PATH} → ${TMPDIR}"
tar xf "${BOX_PATH}" -C "${TMPDIR}"

# Find the VMDK disk file
VMDK_FILE="$(find "${TMPDIR}" -maxdepth 1 -name "*.vmdk" | head -1)"
if [[ -z "${VMDK_FILE}" ]]; then
  echo "convert_box_to_vdi: no .vmdk found in box, skipping conversion."
  exit 0
fi

VMDK_BASE="$(basename "${VMDK_FILE}" .vmdk)"
VDI_FILE="${TMPDIR}/${VMDK_BASE}.vdi"

echo "convert_box_to_vdi: converting ${VMDK_BASE}.vmdk → ${VMDK_BASE}.vdi"
VBoxManage clonehd "${VMDK_FILE}" "${VDI_FILE}" --format VDI
rm -f "${VMDK_FILE}"

# Update references in the .ovf file
OVF_FILE="$(find "${TMPDIR}" -maxdepth 1 -name "*.ovf" | head -1)"
if [[ -n "${OVF_FILE}" ]]; then
  echo "convert_box_to_vdi: patching ${OVF_FILE}"
  # Update disk file reference and format
  sed -i \
    -e "s/${VMDK_BASE}\.vmdk/${VMDK_BASE}\.vdi/g" \
    -e 's/format="VMDK"/format="VDI"/g' \
    -e 's/ovf:format="[^"]*vmdk[^"]*"/ovf:format="http:\/\/www.virtualbox.org\/VirtualBox\/ExtPack\/VDI"/g' \
    "${OVF_FILE}"
fi

# Rebuild the .mf manifest with updated SHA256 checksums
MF_FILE="$(find "${TMPDIR}" -maxdepth 1 -name "*.mf" | head -1)"
if [[ -n "${MF_FILE}" ]]; then
  echo "convert_box_to_vdi: rebuilding manifest ${MF_FILE}"
  # Regenerate checksums for all files in the box dir
  : > "${MF_FILE}"
  for f in "${TMPDIR}"/*; do
    [[ -f "${f}" ]] || continue
    fname="$(basename "${f}")"
    sha256="$(sha256sum "${f}" | awk '{print $1}')"
    echo "SHA256 (${fname})= ${sha256}" >> "${MF_FILE}"
  done
fi

# Repackage the .box
BOX_NEW="${BOX_PATH}.new"
echo "convert_box_to_vdi: repackaging → ${BOX_PATH}"
tar czf "${BOX_NEW}" -C "${TMPDIR}" .
mv "${BOX_NEW}" "${BOX_PATH}"

echo "convert_box_to_vdi: done — ${BOX_PATH} now contains VDI disk."
echo ""
echo "Users can compact the disk after booting once and running:"
echo "  vagrant halt"
echo "  VBoxManage modifyhd --compact /path/to/disk.vdi"
