---
sidebar_position: 1
---

# Introduction

**Bento** is a project that provides infrastructure for building minimal Vagrant
base boxes for multiple providers (VirtualBox, VMware, Parallels, QEMU, UTM).

All boxes are built from official ISO images using [Packer](https://www.packer.io/)
HCL templates. The resulting `.box` files can be used directly with
[Vagrant](https://www.vagrantup.com/).

## What's included

- Packer HCL templates for 50+ Linux, BSD, Solaris, macOS, and Windows releases
- Provisioning scripts for each OS family (`scripts/ubuntu/`, `scripts/rhel/`, etc.)
- Common scripts for guest tools, SSH hardening, Vagrant user setup
- Ruby-based build tooling via `bin/bento`

## Providers

| Provider | Format | Notes |
|---|---|---|
| VirtualBox | `.box` (VMDK disk, converted to VDI on first `vagrant up`) | Default; the VDI supports compact/shrink |
| VMware | `.box` (VMDK) | Requires VMware provider plugin |
| Parallels | `.box` | macOS only |
| QEMU/libvirt | `.box` (qcow2) | KVM acceleration |
| UTM | `.box` | macOS Apple Silicon |

## Quick links

- [Building your first box](building/quickstart)
- [Packer variables reference](building/variables)
- [VirtualBox VDI disk format](virtualbox/vdi-disk-format)
