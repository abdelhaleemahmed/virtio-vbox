os_name                 = "rockylinux"
os_version              = "9.7"
os_arch                 = "x86_64"
iso_url                 = "https://download.rockylinux.org/pub/rocky/9/isos/x86_64/Rocky-9.7-x86_64-boot.iso"
iso_checksum            = "file:https://download.rockylinux.org/pub/rocky/9/isos/x86_64/CHECKSUM"
parallels_guest_os_type = "rhel"
vbox_guest_os_type      = "Oracle_64"
vmware_guest_os_type    = "centos-64"
utm_vm_icon             = "linux"
boot_command            = ["<wait><up><wait><tab><wait> inst.ks=http://{{ .HTTPIP }}:{{ .HTTPPort }}/rhel/ks.cfg inst.repo=https://download.rockylinux.org/pub/rocky/9/BaseOS/x86_64/os/<enter>"]
disk_size               = 65536
vbox_gfx_controller     = "vmsvga"
vbox_gfx_vram_size      = 64
memory                  = 2048
vbox_firmware           = "bios"
output_directory        = "D:/VagrantBoxes/build_output/packer-rockylinux-9.7-x86_64"

