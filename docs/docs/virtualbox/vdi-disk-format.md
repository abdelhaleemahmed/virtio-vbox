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

## How the boxes get a VDI

> This page is from the earlier Docusaurus draft. The maintained documentation is the
> Sphinx site built from `docs/source/`
> (https://abdelhaleemahmed.github.io/virtio-vbox/).

The `.box` file always contains a **VMDK** disk, never a VDI:

- `VBoxManage export` (used by the Packer `vagrant` post-processor) always writes VMDK.
- VirtualBox's OVF importer accepts only VMDK and RAW disks. An OVF that references a VDI
  fails to import with
  `VBoxManage: error: Unsupported format for virtual disk image box-disk001.vdi in OVF: "http://www.virtualbox.org/VirtualBox/ExtPack/VDI"`.

An earlier approach repacked the finished `.box` with a VDI
(`scripts/virtualbox/convert_box_to_vdi.sh`); it was dropped because such a box cannot be
imported. Instead, the Vagrantfile embedded in each Linux box
(`packer_templates/vagrantfile-linux-virtualbox.template`) converts the VMDK to VDI on the
first `vagrant up` with `VBoxManage clonemedium`, then attaches the VDI with
`--discard on --nonrotational on`.

The `vbox_disk_format` variable in `pkr-variables.pkr.hcl` is not wired into the
`virtualbox-iso` source. The official VirtualBox plugin always creates the build disk as
VDI; the fork `github.com/abdelhaleemahmed/virtualbox` (v1.2.1) adds a `disk_format`
option for the build disk only — the export is still VMDK.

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
