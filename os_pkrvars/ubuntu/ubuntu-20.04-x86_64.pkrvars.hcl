os_name                 = "ubuntu"
os_version              = "20.04"
os_arch                 = "x86_64"
iso_url                 = "https://releases.ubuntu.com/focal/ubuntu-20.04.6-live-server-amd64.iso"
iso_checksum            = "file:https://releases.ubuntu.com/focal/SHA256SUMS"
parallels_guest_os_type = "ubuntu"
vbox_guest_os_type      = "Ubuntu_64"
vmware_guest_os_type    = "ubuntu-64"
utm_vm_icon             = "ubuntu"
# Boot method: the retired upstream bento focal approach (isolinux/gfxboot, BIOS).
# focal's ISO predates the GRUB-with-timeout=30 menu the 22.04+ boxes rely on;
# its BIOS bootloader is isolinux/gfxboot (the text menu with the F1..F6 bar).
# Sequence (from chef/bento @ v202302.22.0):
#   <esc><esc>      leave the graphical splash, drop to the text boot menu
#   <f6>            open "Other Options" -> exposes the kernel command line
#   <esc>           close the F6 dropdown, leaving the boot line editable
#   <bs> x4         backspace over the trailing "---" on the default line
#   append autoinstall + nocloud-net datasource (our focal path), then <enter>
# Requires BIOS firmware (isolinux is the BIOS bootloader; EFI would use GRUB).
vbox_firmware           = "bios"
boot_command = [
  "<wait>",
  "<esc><wait>",
  "<esc><wait>",
  "<f6><wait>",
  "<esc><wait>",
  "<bs><bs><bs><bs>",
  " autoinstall",
  " ds=nocloud-net\\;s=http://{{.HTTPIP}}:{{.HTTPPort}}/ubuntu-focal/",
  " ---",
  "<enter><wait>",
]
