# Build wrappers used for the v1.0.0 boxes

These are the exact scripts used to build several of the 1.0.0 boxes on a
Windows host (Git Bash) with VirtualBox 7.1. They are kept as a record of what
each build needed; they are not required to build the boxes.

They contain paths from that machine (for example `C:/rocky98-iso/`,
`C:/ga-iso/`). Change them before you run a script, or use the plain
`packer build` commands in the documentation instead.

| Script | Why it exists |
|---|---|
| `rockylinux-9.8-x86_64-virtualbox-build.sh` | Uses a local minimal ISO and a newer Guest Additions ISO: GA 7.1.18 and 7.2.8 do not compile against the Rocky 9.8 kernel. |
| `rockylinux-10.2-x86_64-virtualbox-build.sh` | Same Guest Additions override for Rocky 10.2. |
| `debian-13-x86_64-virtualbox-build.sh` | Uses a local netinst ISO and a separate output folder. |
| `ubuntu-20.04-x86_64-virtualbox-build.sh` | Ubuntu 20.04 build assisted by QEMU (see the docs, "QEMU-assisted build"). |
| `windows-10-x86_64-virtualbox-build.sh` | Windows 10 LTSC 2021 build with the Windows ADK. |
| `windows-10-x86_64-virtualbox-build-noadk.sh` | Windows 10 build without the ADK: the answer file goes on a CD made by `tools/New-AnswerIso.ps1`. |
| `windows-2022-x86_64-virtualbox-build.sh` | Windows Server 2022 build from your own ISO. |

Run them from anywhere; they find the repository root themselves. Add real-time
antivirus exclusions for the build output folders first, or the Windows builds
can take hours.
