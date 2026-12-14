os_name    = "windows"
os_version = "10"
os_arch    = "x86_64"
is_windows = true

# ---------------------------------------------------------------------------
# Windows 10 Enterprise LTSC 2021 (21H2, build 19044.1288) — English (en-US)
#
# LTSC 2021 is the long-term-servicing build: NO Store/UWP churn, security
# updates until 2027-01-12 (unlike consumer Win10 21H2 which is EOL). It uses
# its own image name and GVLK (both set in win_answer_files/10/Autounattend.xml):
#   image name : "Windows 10 Enterprise LTSC 2021"
#   GVLK       : M7XTQ-FN8P6-TTKYV-9D4CC-J462D   (KMS client setup key)
#
# ISO: en-US x64 volume media, verified (lang.ini -> [Available UI Languages]
# en-us). Copy your ISO to a clean path
# (no spaces/brackets) for packer's URL parser.
# ---------------------------------------------------------------------------
iso_url      = "file:///C:/win10-iso/en-us_windows_10_enterprise_ltsc_2021_x64.iso"
iso_checksum = "sha256:c90a6df8997bf49e56b9673982f3e80745058723a707aef8f22998ae6479597d"

parallels_guest_os_type = "win-10"
vbox_guest_os_type      = "Windows10_64"
vmware_guest_os_type    = "windows9-64"
utm_vm_icon             = "windows"
default_boot_wait       = "1s"
vbox_boot_wait          = "10s"
boot_command            = ["<up><wait><up>"]

# Answer-file delivery uses bento's native `cd_files` (Autounattend.xml burned to a
# CD with oscdimg from the Windows ADK). No vboxmanage override and no IMAPI2
# workaround — the build wrapper just puts the ADK Oscdimg dir on PATH so packer
# finds oscdimg. (The earlier IMAPI2 + storageattach approach is kept in the
# unattended-install chapter as the no-ADK fallback.)
