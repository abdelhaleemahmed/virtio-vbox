os_name                 = "debian"
os_version              = "13.5"
os_arch                 = "x86_64"
iso_url                 = "https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/debian-13.5.0-amd64-netinst.iso"
iso_checksum            = "file:https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/SHA256SUMS"
parallels_guest_os_type = "debian"
vbox_guest_os_type      = "Debian12_64"
vmware_guest_os_type    = "debian-64"
utm_vm_icon             = "debian"
# This VM boots UEFI; the netinst presents a GRUB menu that waits for input.
# Use GRUB's console (c) to load the installer kernel/initrd explicitly with
# auto=true priority=critical, which skips ALL prompts (language included) and
# pulls our preseed over HTTP. The remaining d-i locale/keyboard go on the
# cmdline (preseed is fetched too late for those early questions).
#
# This host intermittently DROPS scancodes, truncating the long boot command and
# leaving d-i stuck at "Select a language". boot_keygroup_interval slows the
# typing so every scancode lands; the bogus "debian-installer=" token (not a real
# d-i param) was removed.
default_boot_wait        = "5s"
vbox_boot_wait           = "8s"
boot_keygroup_interval   = "250ms"
boot_command = [
  "<wait>c<wait>",
  "linux /install.amd/vmlinuz auto=true priority=critical locale=en_US.UTF-8 keymap=us preseed/url=http://{{ .HTTPIP }}:{{ .HTTPPort }}/debian/preseed.cfg netcfg/get_hostname={{ .Name }} netcfg/get_domain=vagrantup.com<enter><wait>",
  "initrd /install.amd/initrd.gz<enter><wait>",
  "boot<enter>"
]
