---
sidebar_position: 2
---

# Packer Variables Reference

All variables are defined in `packer_templates/pkr-variables.pkr.hcl`.
Override them on the command line with `-var name=value` or in a
`.pkrvars.hcl` file.

## Common variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `os_name` | string | — | OS family (ubuntu, debian, rhel, …) |
| `os_version` | string | — | OS version string |
| `os_arch` | string | `x86_64` | Target architecture |
| `cpus` | number | `2` | CPUs for the build VM |
| `memory` | number | `1024` | RAM in MB for the build VM |
| `disk_size` | number | `65536` | Disk size in MB |
| `headless` | bool | `true` | Run without GUI |
| `http_proxy` | string | `null` | HTTP proxy for package installs |
| `ssh_username` | string | `vagrant` | SSH user created in the box |
| `ssh_password` | string | `vagrant` | Password for `ssh_username` |

## VirtualBox variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `vbox_disk_format` | string | `"VDI"` | Declared but not wired into the `virtualbox-iso` source. The box always contains a VMDK; the Linux boxes convert it to VDI on first `vagrant up`. |
| `vbox_hard_drive_interface` | string | `null` | Storage bus: `sata`, `scsi`, `virtio` |
| `vbox_firmware` | string | `null` | Firmware: `bios` or `efi` |
| `vbox_guest_os_type` | string | `null` | VirtualBox OS type string for optimization hints |
| `vboxmanage` | list | `null` | Extra `VBoxManage modifyvm` commands |
| `vbox_nested_virt` | bool | `null` | Enable nested virtualisation |
| `vbox_nic_type` | string | `null` | NIC model (e.g. `virtio`) |
| `vbox_rtc_time_base` | string | `"UTC"` | RTC clock base |
| `vbox_usb` | bool | `false` | Enable USB controller |

## VMware variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `vmware_disk_adapter_type` | string | `null` | Disk adapter (scsi, ide, nvme) |
| `vmware_network` | string | `null` | Network type (nat, bridged, hostonly) |
| `vmware_tools_upload_flavor` | string | `null` | VMware tools flavor |

## ISO / Boot variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `iso_url` | string | — | URL or path to the OS install ISO |
| `iso_checksum` | string | — | Checksum for the ISO (`type:value`) |
| `boot_command` | list | — | Keystrokes to start unattended install |
| `boot_wait` | string | `"5s"` | Time to wait before sending boot_command |
| `shutdown_command` | string | — | Command to shut down the VM |
| `shutdown_timeout` | string | `"10m"` | Max time to wait for shutdown |
