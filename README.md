# virtio-vbox

Vagrant boxes for VirtualBox, built with Packer from [Chef Bento](https://github.com/chef/bento) templates and tuned for lab work:

- **VDI disk with TRIM/discard**: the disk is converted from VMDK to VDI on the first `vagrant up`, so space freed in the guest is given back to the host
- **VirtIO storage**, EFI firmware, 3 GB RAM and a 64 GB dynamic disk with an ext4 root filesystem
- **VirtualBox Guest Additions** installed (on the Rocky boxes the kernel headers are kept, so they can be rebuilt)
- **Modern CLI tools and a ready shell**: bat, eza, btop, ncdu, fzf, termshark, a colored prompt, timestamped history and a MOTD

Documentation: **[English](https://abdelhaleemahmed.github.io/virtio-vbox/)** · **[العربية](https://abdelhaleemahmed.github.io/virtio-vbox/ar/)**

## Boxes (v1.0.0)

| OS | Box | Size | Catalog (`box_url`) |
|---|---|---|---|
| Rocky Linux 8.10 | `virtio-vbox/rockylinux-8` | 610 MB | [rockylinux-8.json](https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-8.json) |
| Rocky Linux 9.8 | `virtio-vbox/rockylinux-9` | 447 MB | [rockylinux-9.json](https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json) |
| Rocky Linux 10.2 | `virtio-vbox/rockylinux-10` | 464 MB | [rockylinux-10.json](https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-10.json) |
| Ubuntu 26.04 | `virtio-vbox/ubuntu-26.04` | 846 MB | [ubuntu-26.04.json](https://abdelhaleemahmed.github.io/virtio-vbox/catalog/ubuntu-26.04.json) |
| Debian 13.5 | `virtio-vbox/debian-13` | 1.25 GB | [debian-13.json](https://abdelhaleemahmed.github.io/virtio-vbox/catalog/debian-13.json) |
| Ubuntu 20.04 | being rebuilt for a later release | | |
| Ubuntu 24.04 | being rebuilt for a later release | | |
| Windows 10 Enterprise LTSC 2021 | build it yourself | 6.4 GB | |
| Windows Server 2022 | build it yourself | 6.1 GB | |

Ubuntu 20.04 and 24.04 were built with SATA storage and BIOS firmware, so they are being rebuilt on VirtIO before they are published.

The box files are attached to the [v1.0.0 release](https://github.com/abdelhaleemahmed/virtio-vbox/releases/tag/v1.0.0). Each box has a catalog file (Vagrant box metadata) on the docs site that lists its versions, download URL and SHA256 checksum, so Vagrant verifies the download and `vagrant box outdated` reports new versions. There is no Vagrant registry entry: HashiCorp stopped accepting new boxes on HCP Vagrant on October 1, 2026 and shuts it down on December 31, 2026. The Windows boxes are not published, because Microsoft's licence does not allow sharing pre-built Windows images. The templates and answer files are here, so you can build them from your own ISO.

## Quick start

```bash
vagrant init virtio-vbox/rockylinux-9 https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json
vagrant up
vagrant ssh
```

The first `vagrant up` takes a little longer: it converts the disk to VDI, enables discard and restarts the VM. Later boots skip this.

## Why the box holds a VMDK

You might expect a "VDI box" to contain a VDI. It can't. VirtualBox's OVF importer, which Vagrant uses to import a box, accepts only VMDK and RAW disks:

```
VBoxManage: error: Unsupported format for virtual disk image box-disk001.vdi in OVF:
"http://www.virtualbox.org/VirtualBox/ExtPack/VDI"
```

`VBoxManage export` also always writes VMDK. So the box ships a VMDK, and a trigger in the box's Vagrantfile converts it with `VBoxManage clonemedium` after the first boot, then attaches the VDI with `--discard on --nonrotational on`.

## Build a box yourself

Requirements: [Packer](https://developer.hashicorp.com/packer), [VirtualBox](https://www.virtualbox.org/) 7.x and [Vagrant](https://developer.hashicorp.com/vagrant). Run the commands from the repository root, so the output lands in `builds/build_complete/`.

```bash
git clone https://github.com/abdelhaleemahmed/virtio-vbox.git
cd virtio-vbox
packer init -upgrade ./packer_templates
packer build -only=virtualbox-iso.vm \
  -var-file=os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl \
  ./packer_templates
```

Test the result with `tests/test-box.sh` (Linux/macOS) or `tests/test-box.ps1` (Windows). They run 30 checks: filesystem, SELinux, tools, discard and Guest Additions.

[`build-scripts/`](build-scripts/) has the exact wrappers used for some 1.0.0 builds, for example the newer Guest Additions ISO that Rocky 9.8 and 10.2 need.

## Packer plugin fork

[`abdelhaleemahmed/packer-plugin-virtualbox`](https://github.com/abdelhaleemahmed/packer-plugin-virtualbox) adds a `disk_format` option (VDI, VMDK or VHD) for the disks the VM runs on during a Packer build. It is proposed upstream in [hashicorp/packer-plugin-virtualbox#176](https://github.com/hashicorp/packer-plugin-virtualbox/pull/176). These templates use the official plugin; the fork is for when you need the build disk in another format.

## Credits and licence

Based on [Chef Bento](https://github.com/chef/bento) by Progress Software Corporation, under the Apache License 2.0. See [LICENSE](LICENSE), [NOTICE.md](NOTICE.md) and the original [Bento README](BENTO_README.md). The Bento templates for other providers and operating systems are still in the tree, but they are not maintained or tested here.

Maintained by [Ahmed Abdelhaleem](https://abdelhaleemahmed.github.io/).
