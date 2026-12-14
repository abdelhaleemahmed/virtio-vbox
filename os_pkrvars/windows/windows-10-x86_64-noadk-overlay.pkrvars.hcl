# NO-ADK overlay for the Windows 10 build.
#
# Layer this AFTER windows-10-x86_64.pkrvars.hcl (packer applies var-files in
# order, last wins) to switch answer-file delivery from native cd_files/oscdimg
# to the IMAPI2-CD + vboxmanage-attach method — for hosts WITHOUT the Windows ADK.
#
#   packer build \
#     -var-file=../os_pkrvars/windows/windows-10-x86_64.pkrvars.hcl \
#     -var-file=../os_pkrvars/windows/windows-10-x86_64-noadk-overlay.pkrvars.hcl .
#
# (windows-10-x86_64-virtualbox-build-noadk.sh does this for you and also builds
#  C:/win10-iso/autounattend.iso first via New-AnswerIso.ps1.)
#
# This is the exact, proven config that built the original 6.4 GB box.

# Disable packer's own (toolless) CD build...
cd_files = []

# ...and attach the IMAPI2-built answer CD ourselves. This is the default
# is_windows/x86_64 vboxmanage list plus one storageattach for the answer ISO.
vboxmanage = [
  ["modifyvm", "{{.Name}}", "--audio-enabled", "off"],
  ["modifyvm", "{{.Name}}", "--nat-localhostreachable1", "on"],
  ["modifyvm", "{{.Name}}", "--cableconnected1", "on"],
  ["modifyvm", "{{.Name}}", "--usb-xhci", "on"],
  ["modifyvm", "{{.Name}}", "--mouse", "usb"],
  ["modifyvm", "{{.Name}}", "--keyboard", "usb"],
  ["storagectl", "{{.Name}}", "--name", "IDE Controller", "--remove"],
  ["storageattach", "{{.Name}}", "--storagectl", "SATA Controller", "--port", "10", "--device", "0", "--type", "dvddrive", "--medium", "C:/win10-iso/autounattend.iso"],
]
