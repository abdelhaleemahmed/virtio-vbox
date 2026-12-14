#!/usr/bin/env bash
#
# Build the Ubuntu 20.04 (focal) VirtualBox box on a host where the normal
# virtualbox-iso build cannot reliably drive focal's 5-second installer boot
# menu (e.g. this Windows host, where VirtualBox POST timing is inconsistent).
#
# Pipeline (see docs/source/architecture/qemu-assisted-build.rst):
#   1. extract the casper kernel/initrd from the focal ISO
#   2. install focal unattended under QEMU + HAXM (no GRUB keystroke race)
#   3. convert the installed qcow2 -> VDI and export an OVF
#   4. package the OVF with Packer's virtualbox-ovf source (provision + box)
#
# This mirrors the "install externally, then package" pattern used by
# amazonlinux-2023-x86_64-virtualbox-build.sh.
#
# Tool locations can be overridden via environment variables. Defaults match
# this host.

set -euo pipefail

# --- configuration ----------------------------------------------------------

SCRIPT_RELATIVE_DIR="$(dirname "${BASH_SOURCE[0]}")"
cd "$SCRIPT_RELATIVE_DIR" || exit 1
REPO="$(cd .. && pwd)"   # this script runs from build-scripts/

QEMU_DIR="${QEMU_DIR:-C:/Program Files/qemu}"
QEMU="${QEMU:-$QEMU_DIR/qemu-system-x86_64.exe}"
QEMU_IMG="${QEMU_IMG:-$QEMU_DIR/qemu-img.exe}"
VBOXMANAGE="${VBOXMANAGE:-C:/Program Files/Oracle/VirtualBox/VBoxManage.exe}"
PYTHON="${PYTHON:-C:/Python313/python.exe}"
PACKER="${PACKER:-packer}"

# Work area on a drive with space (NOT the repo on D:). Override with BUILDDIR.
BUILDDIR="${BUILDDIR:-C:/focal-build}"

PKRVARS="$REPO/os_pkrvars/ubuntu/ubuntu-20.04-x86_64.pkrvars.hcl"
HTTP_DIR="$REPO/packer_templates/http"        # serves /ubuntu-focal/{user-data,meta-data}
HTTP_PORT="${HTTP_PORT:-8099}"
SSH_TIMEOUT="${SSH_TIMEOUT:-30m}"
DISK_GB="${DISK_GB:-20}"
VM_MEM="${VM_MEM:-3072}"
VM_CPUS="${VM_CPUS:-2}"
EXPORT_VM="focal-export"

# Keep intermediates by default; set CLEANUP=1 to delete the work area on success.
CLEANUP="${CLEANUP:-0}"

# vboxmanage list for the OVF build: the bento default ends with a
# "storagectl ... --name 'IDE Controller' --remove" that does not exist on the
# imported OVF VM, so we pass the same list minus that line.
VBOXMANAGE_OVF='[["modifyvm","{{.Name}}","--audio-enabled","off"],["modifyvm","{{.Name}}","--nat-localhostreachable1","on"],["modifyvm","{{.Name}}","--cableconnected1","on"],["modifyvm","{{.Name}}","--usb-xhci","on"],["modifyvm","{{.Name}}","--mouse","usb"],["modifyvm","{{.Name}}","--keyboard","usb"]]'

log() { echo ">>> $*"; }

# --- preflight ---------------------------------------------------------------

for f in "$QEMU" "$QEMU_IMG" "$VBOXMANAGE" "$PYTHON"; do
  [ -x "$f" ] || { command -v "$f" >/dev/null 2>&1 || { echo "ERROR: not found: $f"; exit 1; }; }
done
[ -f "$PKRVARS" ] || { echo "ERROR: pkrvars not found: $PKRVARS"; exit 1; }

log "Verifying QEMU acceleration (HAXM)"
if ! "$QEMU" -accel hax -m 256 -display none -nodefaults 2>&1 | grep -q "HAX is working"; then
  echo "ERROR: QEMU HAXM acceleration not available. A full TCG install is too slow."
  exit 1
fi

mkdir -p "$BUILDDIR"

# --- locate or fetch the ISO -------------------------------------------------

ISO_URL="$(grep -E '^\s*iso_url' "$PKRVARS" | sed -E 's/.*"(.*)".*/\1/')"
ISO="$(ls "$REPO"/builds/iso/ubuntu-20.04-x86_64-*.iso 2>/dev/null | head -1 || true)"
if [ -z "${ISO:-}" ]; then
  ISO="$BUILDDIR/ubuntu-20.04.6-live-server-amd64.iso"
  if [ ! -f "$ISO" ]; then
    log "ISO not cached; downloading $ISO_URL"
    curl -fL -o "$ISO" "$ISO_URL"
  fi
fi
log "Using ISO: $ISO"

# --- 1. extract casper kernel + initrd --------------------------------------

log "Extracting casper/vmlinuz and casper/initrd from the ISO"
ISO_WIN="$(cygpath -w "$ISO" 2>/dev/null || echo "$ISO")"
powershell.exe -NoProfile -Command "
  \$m   = Mount-DiskImage -ImagePath '$ISO_WIN' -PassThru;
  \$drv = (\$m | Get-Volume).DriveLetter;
  Copy-Item \"\${drv}:\\casper\\vmlinuz\" 'C:\\focal-build\\vmlinuz' -Force;
  Copy-Item \"\${drv}:\\casper\\initrd\"  'C:\\focal-build\\initrd'  -Force;
  Dismount-DiskImage -ImagePath '$ISO_WIN' | Out-Null
"
[ -s "$BUILDDIR/vmlinuz" ] && [ -s "$BUILDDIR/initrd" ] || { echo "ERROR: kernel/initrd extraction failed"; exit 1; }

# --- 2. fresh target disk ----------------------------------------------------

log "Creating target disk ($DISK_GB GB)"
rm -f "$BUILDDIR/focal.qcow2" "$BUILDDIR/focal.vdi" "$BUILDDIR/serial.log"
"$QEMU_IMG" create -f qcow2 "$BUILDDIR/focal.qcow2" "${DISK_GB}G" >/dev/null

# --- 3. serve the autoinstall over HTTP --------------------------------------

log "Starting HTTP server for autoinstall on :$HTTP_PORT"
( cd "$HTTP_DIR" && "$PYTHON" -m http.server "$HTTP_PORT" --bind 0.0.0.0 >"$BUILDDIR/http.log" 2>&1 ) &
HTTP_PID=$!
trap 'kill "$HTTP_PID" 2>/dev/null || true' EXIT
sleep 2

# --- 4. unattended install under QEMU (exits on post-install reboot) ---------

log "Installing focal under QEMU (this takes ~10-15 min)"
"$QEMU" -accel hax -m "$VM_MEM" -smp "$VM_CPUS" \
  -kernel "$BUILDDIR/vmlinuz" -initrd "$BUILDDIR/initrd" \
  -append "autoinstall ds=nocloud-net;s=http://10.0.2.2:$HTTP_PORT/ubuntu-focal/ fsck.mode=skip console=ttyS0,115200" \
  -drive "file=$BUILDDIR/focal.qcow2,format=qcow2,if=virtio" \
  -cdrom "$ISO" \
  -netdev user,id=n0 -device e1000,netdev=n0 \
  -serial "file:$BUILDDIR/serial.log" -vnc 127.0.0.1:5 -display none -no-reboot

kill "$HTTP_PID" 2>/dev/null || true; trap - EXIT

if ! grep -aq "subiquity/Install/install/postinstall/install_build-essential: installing build-essential" "$BUILDDIR/serial.log" \
   || grep -aq "An error occurred" "$BUILDDIR/serial.log"; then
  echo "ERROR: autoinstall did not complete cleanly. See $BUILDDIR/serial.log"
  exit 1
fi
log "Install finished"

# --- 5. convert qcow2 -> VDI and export an OVF -------------------------------

log "Converting qcow2 -> VDI"
"$QEMU_IMG" convert -f qcow2 -O vdi "$BUILDDIR/focal.qcow2" "$BUILDDIR/focal.vdi"

log "Exporting OVF"
"$VBOXMANAGE" unregistervm "$EXPORT_VM" --delete 2>/dev/null || true
rm -f "$BUILDDIR/focal.ovf" "$BUILDDIR/${EXPORT_VM}-disk001.vmdk"
"$VBOXMANAGE" createvm --name "$EXPORT_VM" --ostype Ubuntu_64 --basefolder "$BUILDDIR" --register
"$VBOXMANAGE" modifyvm "$EXPORT_VM" --memory "$VM_MEM" --cpus "$VM_CPUS" --firmware bios
"$VBOXMANAGE" storagectl "$EXPORT_VM" --name "SATA Controller" --add sata --controller IntelAHCI
"$VBOXMANAGE" storageattach "$EXPORT_VM" --storagectl "SATA Controller" --port 0 --device 0 --type hdd --medium "$BUILDDIR/focal.vdi"
"$VBOXMANAGE" export "$EXPORT_VM" -o "$BUILDDIR/focal.ovf"
"$VBOXMANAGE" unregistervm "$EXPORT_VM" --delete

# --- 6. package with the virtualbox-ovf source -------------------------------

log "Packaging box with Packer (virtualbox-ovf)"
cd "$REPO/packer_templates"
"$PACKER" build -force \
  -var "sources_enabled=[\"source.virtualbox-ovf.vm\"]" \
  -var "vboxmanage=$VBOXMANAGE_OVF" \
  -var "vbox_source_path=$BUILDDIR/focal.ovf" \
  -var "vbox_checksum=none" \
  -var "ssh_timeout=$SSH_TIMEOUT" \
  -var-file="$PKRVARS" \
  .

BOX="$REPO/builds/build_complete/ubuntu-20.04-x86_64.virtualbox.box"
[ -f "$BOX" ] || { echo "ERROR: box not produced"; exit 1; }
log "Box built: $BOX"

if [ "$CLEANUP" = "1" ]; then
  log "Cleaning up work area $BUILDDIR"
  rm -rf "$BUILDDIR"
fi

log "Done."
