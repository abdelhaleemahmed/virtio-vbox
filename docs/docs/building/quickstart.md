---
sidebar_position: 1
---

# Quickstart

## Prerequisites

- [Packer](https://www.packer.io/downloads) ≥ 1.9
- The hypervisor for your target provider (VirtualBox, VMware, QEMU…)
- Ruby ≥ 2.6 (for the `bin/bento` helper; optional)

## Clone the repo

```bash
git clone --branch main https://github.com/abdelhaleemahmed/virtio-vbox.git
cd virtio-vbox
```

## Build a single box

Use `packer build` directly with a `.pkrvars.hcl` file from `os_pkrvars/`:

```bash
packer build \
  -var-file="os_pkrvars/ubuntu/ubuntu-24.04-x86_64.pkrvars.hcl" \
  packer_templates/
```

To target a specific provider only:

```bash
# VirtualBox only
packer build \
  -only="virtualbox-iso.vm" \
  -var-file="os_pkrvars/ubuntu/ubuntu-24.04-x86_64.pkrvars.hcl" \
  packer_templates/
```

## Build with the bento helper

```bash
# List available OS definitions
bin/bento list

# Build Ubuntu 24.04 for VirtualBox
bin/bento build ubuntu-24.04-x86_64 --only virtualbox
```

## Output

Built boxes land in:

```
builds/build_complete/<os_name>-<version>-<arch>.<provider>.box
```

## Adding a box to Vagrant

```bash
vagrant box add mybox builds/build_complete/ubuntu-24.04-x86_64.virtualbox.box
vagrant init mybox
vagrant up
```
