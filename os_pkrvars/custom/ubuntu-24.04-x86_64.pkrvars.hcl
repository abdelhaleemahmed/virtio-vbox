os_name                 = "ubuntu"
os_version              = "24.04"
os_arch                 = "x86_64"
iso_url                 = "https://releases.ubuntu.com/noble/ubuntu-24.04.3-live-server-amd64.iso"
iso_checksum            = "file:https://releases.ubuntu.com/noble/SHA256SUMS"
parallels_guest_os_type = "ubuntu"
vbox_guest_os_type      = "Ubuntu_64"
vmware_guest_os_type    = "ubuntu-64"
utm_vm_icon             = "ubuntu"
boot_command            = ["<wait5>e<wait3><down><down><down><end> autoinstall ds=nocloud-net\\;s=http://{{.HTTPIP}}:{{.HTTPPort}}/ubuntu/ <wait5><f10>"]
disk_size               = 65536
vbox_gfx_controller     = "vmsvga"
vbox_gfx_vram_size      = 64
memory                  = 2048
vbox_firmware           = "bios"
vbox_hard_drive_interface = "sata"
ssh_timeout             = "60m"
output_directory        = "D:/VagrantBoxes/build_output/packer-ubuntu-24.04-x86_64"
