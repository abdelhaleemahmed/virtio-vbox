---
sidebar_position: 1
---

# VirtualBox VDI Disk Format

## Why VDI instead of VMDK?

VirtualBox supports two disk image formats:

| Format | Compact/shrink | OVF standard | Notes |
|---|---|---|---|
| **VDI** | Yes (`VBoxManage modifyhd --compact`) | No (VirtualBox extension) | Native format; can reclaim free space |
| **VMDK** | No | Yes | OVF/OVA standard; used by VMware |

When a guest deletes files the underlying disk image does **not** shrink
automatically. Over time this wastes significant space on the host. With VDI
you can reclaim that space:

```bash
# Inside the guest: zero out free space so the host can compact it
sudo dd if=/dev/zero of=/EMPTY bs=1M; sudo rm -f /EMPTY

# Halt the VM
vagrant halt

# Compact the VDI (reclaims zeroed blocks)
VBoxManage modifyhd --compact /path/to/disk.vdi
```

## What changed in bento

The bento build pipeline now uses VDI for all VirtualBox boxes by default:

1. **`pkr-variables.pkr.hcl`** — new variable:

   ```hcl
   variable "vbox_disk_format" {
     type    = string
     default = "VDI"
     description = "VirtualBox disk format. VDI enables shrink/compact to reclaim space."
   }
   ```

2. **`pkr-sources.pkr.hcl`** — wired into the `virtualbox-iso` source block:

   ```hcl
   source "virtualbox-iso" "vm" {
     disk_format = var.vbox_disk_format
     # ...
   }
   ```

3. **`pkr-builder.pkr.hcl`** — sequential post-processors chain:

   ```hcl
   post-processors {
     post-processor "vagrant" {
       # produces .box with VMDK (OVF export always uses VMDK)
       output = "builds/build_complete/${var.os_name}-...virtualbox.box"
       except = ["utm-iso.vm"]
     }
     post-processor "shell-local" {
       # converts VMDK → VDI inside the .box
       only   = ["virtualbox-iso.vm"]
       script = "${path.root}/scripts/virtualbox/convert_box_to_vdi.sh"
       environment_vars = [
         "BOX_PATH=builds/build_complete/${var.os_name}-...virtualbox.box",
         "DISK_FORMAT=${var.vbox_disk_format}",
       ]
     }
   }
   ```

4. **`scripts/virtualbox/convert_box_to_vdi.sh`** — the conversion script that:
   - Extracts the `.box` (which is a tar archive)
   - Converts the `.vmdk` to `.vdi` using `VBoxManage clonehd`
   - Patches the `.ovf` XML to reference the `.vdi`
   - Rebuilds the `.mf` SHA256 manifest
   - Repacks the `.box`

## Why the extra step?

VirtualBox's `VBoxManage export` (called internally by the Packer vagrant
post-processor) **always converts VDI → VMDK** because VMDK is the OVF
standard disk format required for `.ovf`/`.ova` files. There is no flag to
prevent this conversion. The shell-local step runs after `vagrant` to undo
the conversion inside the finished `.box`.

## Requirements for the build machine

`VBoxManage` must be available — it ships with VirtualBox, which is already
required to run the `virtualbox-iso` Packer builder.

## Opting back to VMDK

Set `vbox_disk_format` to `VMDK` to skip conversion:

```bash
packer build \
  -var="vbox_disk_format=VMDK" \
  -var-file="os_pkrvars/ubuntu/ubuntu-24.04-x86_64.pkrvars.hcl" \
  packer_templates/
```

Or in a `.pkrvars.hcl` override file:

```hcl
vbox_disk_format = "VMDK"
```

## Compacting a VDI box in practice

After `vagrant up` and initial provisioning, the disk will contain zeroed
free space from the OS install. Compact it once to get the smallest possible
image:

```bash
# Step 1: zero free space inside the VM (do this before halting)
vagrant ssh -- sudo sh -c 'dd if=/dev/zero of=/EMPTY bs=1M 2>/dev/null; rm -f /EMPTY; sync'

# Step 2: halt cleanly
vagrant halt

# Step 3: find the VDI path
vboxmanage showvminfo "$(cat .vagrant/machines/default/virtualbox/id)" \
  | grep -i "\.vdi"

# Step 4: compact
VBoxManage modifyhd --compact /path/to/disk.vdi
```

Typical savings after the first provision: **20–40% of disk image size**.
