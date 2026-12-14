#!/usr/bin/env bash
# Build the Windows Server 2022 Standard (Desktop Experience, en-US) VirtualBox box.
#
# Notes for this host (mirrors windows-10-x86_64-virtualbox-build.sh):
#  * ISO: local media at C:/win2022-iso/...  Editions in
#    this media were verified with the WIM XML:
#       1 SERVERSTANDARDCORE  2 SERVERSTANDARD  3 SERVERDATACENTERCORE  4 SERVERDATACENTER
#    bento's win_answer_files/2022/Autounattend.xml installs image #2
#    "Windows Server 2022 SERVERSTANDARD" (Standard, Desktop Experience).
#  * iso_target_path points at the local ISO + a matching iso_checksum, so packer
#    checksum-matches the file already on disk and never downloads the eval URL
#    from the pkrvars. The checksum is read from builds/server2022-iso.sha256
#    (computed once with certutil -hashfile ... SHA256).
#  * Activation: Autounattend bakes the Server 2022 Standard GVLK (KMS client) —
#    no KMS host is contacted during the build; activate later by KMS or MAK.
#  * UEFI: the VM boots EFI (--efi-boot on) and the answer file already uses the
#    matching GPT layout (EFI 500MB + MSR 128MB + Windows NTFS, InstallTo part 3),
#    so the Win10 0x80300024 BIOS-vs-UEFI error does not apply here.
#  * Speed: CleanMgr is auto-skipped on Server (cleanup.ps1 runs it only on
#    ProductType=1 workstations), so no CleanMgr edit is needed. We bump the VM to
#    4 vCPUs for the CPU-bound DISM /StartComponentCleanup /ResetBase phase.
#    Guest Additions install from a signed installer (no kernel module compile).
#  * Antivirus: add real-time exclusions for the OUTDIR below and C:/vagrant-storage-labs/vms
#    BEFORE building, or antivirus scanning every VDI write crawls the zero-fill/compact
#    phases for hours (the host NVMe is fast — never blame the disk).
#
#  Answer-file delivery: native bento `cd_files` burns Autounattend.xml to a CD with
#  oscdimg (Windows ADK Deployment Tools). The ADK does not put oscdimg on PATH and
#  packer searches PATH for it, so we prepend the ADK Oscdimg dir below.
set -euo pipefail

# Put the ADK Deployment Tools (oscdimg) on PATH for packer's native cd_files.
ADK_OSCDIMG="/c/Program Files (x86)/Windows Kits/10/Assessment and Deployment Kit/Deployment Tools/amd64/Oscdimg"
export PATH="$ADK_OSCDIMG:$PATH"
command -v oscdimg >/dev/null || { echo "ERROR: oscdimg not found on PATH ($ADK_OSCDIMG). Install ADK Deployment Tools."; exit 1; }

REPO="$(cd "$(dirname "$0")/.." && pwd)"
PACKER="${PACKER:-packer}"

PKRVARS="$REPO/os_pkrvars/windows/windows-2022-x86_64.pkrvars.hcl"
ISO_LOCAL="C:/win2022-iso/en-us_windows_server_2022_x64_dvd.iso"
SHA_FILE="$REPO/builds/server2022-iso.sha256"
# Output under the VirtualBox VMs tree, which is already antivirus real-time-excluded
# (from the Win10 work). The build VM's VDI lives in output_directory during the
# build, so keeping it here means the antivirus does not scan every write — without this the
# install crawled and blew past the WinRM timeout. C:/win2022-build was NOT excluded.
OUTDIR="C:/vagrant-storage-labs/vms/win2022-build"
CPUS="${CPUS:-4}"
# bento's default winrm_timeout is 30m; the Desktop-Experience install legitimately
# needs longer to reach the FirstLogonCommands that enable WinRM (the first two runs
# were still installing at 30m). Give it generous headroom.
WINRM_TIMEOUT="${WINRM_TIMEOUT:-2h}"

[ -f "$PKRVARS" ]   || { echo "ERROR: pkrvars not found: $PKRVARS"; exit 1; }
[ -f "$ISO_LOCAL" ] || { echo "ERROR: ISO not found: $ISO_LOCAL"; exit 1; }
[ -s "$SHA_FILE" ]  || { echo "ERROR: checksum file empty/missing: $SHA_FILE (run: certutil -hashfile \"$ISO_LOCAL\" SHA256)"; exit 1; }
ISO_SHA="sha256:$(tr -d ' \r\n' < "$SHA_FILE")"

echo "ISO     : $ISO_LOCAL"
echo "Checksum: $ISO_SHA"
echo "Output  : $OUTDIR"
echo "vCPUs   : $CPUS"
echo "WinRM TO: $WINRM_TIMEOUT"

cd "$REPO/packer_templates"
"$PACKER" build -force \
  -var 'sources_enabled=["source.virtualbox-iso.vm"]' \
  -var "iso_target_path=$ISO_LOCAL" \
  -var "iso_checksum=$ISO_SHA" \
  -var "output_directory=$OUTDIR" \
  -var "cpus=$CPUS" \
  -var "winrm_timeout=$WINRM_TIMEOUT" \
  -var-file="$PKRVARS" \
  .
