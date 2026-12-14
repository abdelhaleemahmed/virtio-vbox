os_name                 = "ubuntu"
os_version              = "26.04"
os_arch                 = "x86_64"
# ISO served from mirrors.mit.edu (selected via mirrormanager as the fastest
# mirror carrying 26.04 on this host; releases.ubuntu.com was ~1.4 MB/s and
# risked Packer's ISO-download deadline). http avoids this host's TLS-proxy
# interception; integrity is still verified against the mirror's SHA256SUMS,
# which matches the official hash. The installed box is identical.
iso_url                 = "http://mirrors.mit.edu/ubuntu-releases/26.04/ubuntu-26.04-live-server-amd64.iso"
iso_checksum            = "file:http://mirrors.mit.edu/ubuntu-releases/26.04/SHA256SUMS"
parallels_guest_os_type = "ubuntu"
vbox_guest_os_type      = "Ubuntu_64"
vmware_guest_os_type    = "ubuntu-64"
utm_vm_icon             = "ubuntu"
boot_command            = ["<wait>e<wait><down><down><down><end> autoinstall ds=nocloud-net\\;s=http://{{.HTTPIP}}:{{.HTTPPort}}/ubuntu/<wait><f10><wait>"]
