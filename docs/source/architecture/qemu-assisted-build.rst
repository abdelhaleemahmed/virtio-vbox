QEMU-assisted VirtualBox build (focal / tight-boot-window ISOs)
===============================================================

This page documents an alternate build pipeline used when the normal
``virtualbox-iso`` build cannot reliably automate an OS installer on a given
host. It is the approach required for **Ubuntu 20.04 (focal)** on the current
Windows build host.

It is the same "install the disk externally, then package it" pattern the repo
already uses for Amazon Linux (``amazonlinux-2023-x86_64-virtualbox-build.sh``),
generalised to ISO-based installers.


Why it is needed
----------------

The standard ``virtualbox-iso`` build boots the install ISO and injects
keystrokes to interrupt the boot menu and enable unattended install
(autoinstall / kickstart). That depends on the injected keys landing **inside
the boot menu's visible window**.

- Modern Ubuntu ISOs (22.04+) ship GRUB with ``set timeout=30`` -- a 30-second
  window that absorbs timing jitter.
- The **focal** ISO uses a **5-second** window (GRUB under EFI, isolinux/gfxboot
  under BIOS -- see :ref:`focal-historical-boot`).
- On the current Windows host, VirtualBox firmware POST timing is inconsistent
  (the boot menu appears anywhere from ~8s to ~11s+, per run), so fixed-time
  keystrokes repeatedly miss the 5-second focal window. Both the GRUB ``e``-edit
  and the isolinux ``F6`` method fail for this reason -- it is a host timing
  issue, not a config issue.

**The autoinstall config itself is correct.** It was verified end-to-end under
QEMU: ``subiquity`` applied the autoinstall non-interactively and ``curtin``
partitioned and wrote the disk. So the fix is to perform the *install* where
boot timing is reliable (QEMU + hardware acceleration), then hand the resulting
disk to Packer for the parts that already work on VirtualBox.


Pipeline overview
-----------------

::

   focal ISO ──(QEMU + HAXM, direct kernel boot, autoinstall)──▶ installed disk (qcow2)
                                                                      │
                                                          qemu-img convert
                                                                      ▼
                                                              focal.vdi ──▶ VirtualBox VM ──▶ focal.ovf
                                                                      │
                                          packer build -only=virtualbox-ovf.vm
                                          (boots installed disk, provisions, packages)
                                                                      ▼
                                                  ubuntu-20.04-x86_64.virtualbox.box

Why each stage runs where it does:

- **Install under QEMU.** QEMU boots the casper kernel directly
  (``-kernel``/``-initrd``/``-append``), bypassing the boot menu entirely, so
  there is no keystroke-timing race. HAXM gives near-native speed on this host
  (Hyper-V/WHPX is disabled -- which is also why VirtualBox works -- but Intel
  HAXM coexists with VirtualBox). The autoinstall ``user-data`` is served over a
  local HTTP server via QEMU user-mode networking (host = ``10.0.2.2``).
- **Package under VirtualBox.** The ``virtualbox-ovf`` source boots the
  *already-installed* disk, which auto-boots to a login + SSH. No installer, no
  boot menu, no keystroke timing -- so this stage is reliable on VirtualBox. It
  runs the standard bento provisioning (build tools, Guest Additions, the
  vagrant insecure SSH key, cleanup, minimize) and produces the box exactly as
  the ``virtualbox-iso`` path would.


Stage 1 -- install under QEMU
-----------------------------

Prerequisites on the host:

- QEMU (here ``C:\Program Files\qemu``) with a working accelerator. It is not on
  PATH on this host, so the commands below use the full path; adjust to yours.
  Confirm acceleration: ``& "C:\Program Files\qemu\qemu-system-x86_64.exe" -accel hax -m 256 -display none -nodefaults``
  should print ``HAX is working and emulator runs in fast virt mode``.
- Python 3 for a throwaway HTTP server (here ``C:\Python313\python.exe``).
- VirtualBox (``VBoxManage``) and Packer, as for the standard build.
- The focal ISO. Get it once with any of:

  - download directly from the ``iso_url`` in the pkrvars
    (``https://releases.ubuntu.com/focal/ubuntu-20.04.6-live-server-amd64.iso``), or
  - run ``packer build`` once against the pkrvars and cancel after the ISO is
    fetched -- it lands in ``builds/iso/`` under a hashed name like
    ``ubuntu-20.04-x86_64-<hash>.iso``.

  Set ``ISO`` to that path for the commands below.

Set up a space-free working directory and extract the boot files:

1. Extract ``casper/vmlinuz`` and ``casper/initrd`` from the focal ISO:

   .. code-block:: powershell

      New-Item -ItemType Directory -Force C:\focal-build | Out-Null
      $m   = Mount-DiskImage -ImagePath $ISO -PassThru
      $drv = ($m | Get-Volume).DriveLetter
      Copy-Item "${drv}:\casper\vmlinuz" C:\focal-build\vmlinuz -Force
      Copy-Item "${drv}:\casper\initrd"  C:\focal-build\initrd  -Force
      Dismount-DiskImage -ImagePath $ISO

2. Create an empty target disk on a drive with space (use **C:**, not D:):

   .. code-block:: powershell

      & "C:\Program Files\qemu\qemu-img.exe" create -f qcow2 C:\focal-build\focal.qcow2 20G

3. Serve the autoinstall over HTTP from the repo's ``packer_templates/http``
   directory (so ``/ubuntu-focal/user-data`` and ``/ubuntu-focal/meta-data`` are
   reachable). Leave it running in its own window:

   .. code-block:: powershell

      cd "<repo>\packer_templates\http"
      & C:\Python313\python.exe -m http.server 8099 --bind 0.0.0.0

4. Boot the installer directly and let autoinstall run to completion. ``-no-reboot``
   makes QEMU exit when the install finishes and the guest reboots, leaving the
   installed system on the disk. A serial console gives full, deterministic logs:

   .. code-block:: powershell

      & "C:\Program Files\qemu\qemu-system-x86_64.exe" -accel hax -m 3072 -smp 2 `
        -kernel C:\focal-build\vmlinuz -initrd C:\focal-build\initrd `
        -append "autoinstall ds=nocloud-net;s=http://10.0.2.2:8099/ubuntu-focal/ fsck.mode=skip console=ttyS0,115200" `
        -drive file=C:\focal-build\focal.qcow2,format=qcow2,if=virtio `
        -cdrom $ISO `
        -netdev user,id=n0 -device e1000,netdev=n0 `
        -serial file:C:\focal-build\serial.log -vnc 127.0.0.1:5 -display none -no-reboot

   (If the path to ``$ISO`` contains spaces, run this from bash with each
   argument quoted -- see the note below -- rather than PowerShell.)

   Watch ``serial.log`` for ``subiquity/apply_autoinstall_config`` followed by
   ``curtin_install`` ("writing install sources to disk"); the qcow2 grows as the
   OS is written. A clean run ends with ``reboot: Restarting system`` and QEMU
   exits; the final ``focal.qcow2`` is ~4-5 GB.

5. **Verify the disk boots and SSH is up** before converting (boot it standalone
   with an SSH port-forward, no ISO):

   .. code-block:: bash

      "C:/Program Files/qemu/qemu-system-x86_64.exe" -accel hax -m 2048 -smp 2 \
        -drive "file=C:/focal-build/focal.qcow2,format=qcow2,if=virtio" \
        -netdev user,id=n0,hostfwd=tcp::2222-:22 -device e1000,netdev=n0 \
        -serial "file:C:/focal-build/boot.log" -display none

   Expect ``boot.log`` to reach the ``Ubuntu 20.04.6 LTS vagrant`` login and a
   probe of ``127.0.0.1:2222`` to return an ``SSH-2.0-OpenSSH`` banner.

.. note:: **DNS during the install (QEMU SLIRP).**

   QEMU user-mode networking lets the guest reach literal IPs (the HTTP server
   at ``10.0.2.2``) but its DHCP-supplied DNS proxy (``10.0.2.3``) can fail to
   resolve external hosts on Windows, which breaks apt fetches from the Ubuntu
   archive (the postinstall package step fails with ``exit status 100``). The
   focal ``user-data`` therefore pins a public resolver in ``early-commands``
   (``echo 'nameserver 8.8.8.8' > /etc/resolv.conf``); this is harmless under
   VirtualBox NAT.

.. note:: **Paths with spaces.**

   The repo lives under ``35 virtualbox images and vdi guides``. PowerShell
   ``Start-Process -ArgumentList`` mis-quotes space-containing path arguments
   (a path splits mid-word and QEMU fails with "Could not open ..."). Launch
   QEMU from a shell that quotes each argument (e.g. bash) and keep the working
   files in a space-free directory such as ``C:\focal-build``.


Stage 2 -- convert the disk and export an OVF
---------------------------------------------

Convert the qcow2 to VDI, wrap it in a VirtualBox VM, and export an OVF. The
disk was installed under SeaBIOS, so the export VM uses **BIOS** firmware and a
**SATA/AHCI** controller (the installed system's UUID-based grub/fstab handle
the ``vda`` -> ``sda`` device-name change):

.. code-block:: powershell

   & "C:\Program Files\qemu\qemu-img.exe" convert -p -f qcow2 -O vdi C:\focal-build\focal.qcow2 C:\focal-build\focal.vdi

   # VBoxManage is used below; if it is not on PATH, prefix with its full path
   # (e.g. "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe").
   VBoxManage createvm --name focal-export --ostype Ubuntu_64 --basefolder C:\focal-build --register
   VBoxManage modifyvm focal-export --memory 2048 --cpus 2 --firmware bios
   VBoxManage storagectl focal-export --name "SATA Controller" --add sata --controller IntelAHCI
   VBoxManage storageattach focal-export --storagectl "SATA Controller" --port 0 --device 0 --type hdd --medium C:\focal-build\focal.vdi
   VBoxManage export focal-export -o C:\focal-build\focal.ovf
   VBoxManage unregistervm focal-export --delete   # keeps focal.ovf + focal-export-disk001.vmdk


Stage 3 -- package with the virtualbox-ovf source
-------------------------------------------------

Mirroring the Amazon Linux flow, hand the OVF to Packer's OVF source. It boots
the installed system, provisions, and writes the box to
``builds/build_complete/``. Two flags are **required** beyond the obvious ones:

- ``-var 'sources_enabled=["source.virtualbox-ovf.vm"]'`` -- the default
  ``sources_enabled`` lists only the ``*-iso`` sources, so ``-only=virtualbox-ovf.vm``
  alone yields "No builds to run". You must add the OVF source to the list.
- ``-var 'vboxmanage=[...]'`` without the ``IDE Controller`` removal -- the
  default ``local.vboxmanage`` ends with
  ``["storagectl","{{.Name}}","--name","IDE Controller","--remove"]``, which
  exists for the ISO build. The OVF VM has no IDE controller, so that command
  errors ("Could not find a storage controller named 'IDE Controller'"). Pass an
  override list with the same entries minus that line.

.. code-block:: bash

   cd packer_templates
   packer build -force \
     -var 'sources_enabled=["source.virtualbox-ovf.vm"]' \
     -var 'vboxmanage=[["modifyvm","{{.Name}}","--audio-enabled","off"],["modifyvm","{{.Name}}","--nat-localhostreachable1","on"],["modifyvm","{{.Name}}","--cableconnected1","on"],["modifyvm","{{.Name}}","--usb-xhci","on"],["modifyvm","{{.Name}}","--mouse","usb"],["modifyvm","{{.Name}}","--keyboard","usb"]]' \
     -var "vbox_source_path=C:/focal-build/focal.ovf" \
     -var "vbox_checksum=none" \
     -var "ssh_timeout=30m" \
     -var-file="../os_pkrvars/ubuntu/ubuntu-20.04-x86_64.pkrvars.hcl" \
     .

The autoinstall ``user-data`` already creates the ``vagrant`` user with
passwordless sudo and installs ``openssh-server``, ``build-essential``, ``dkms``
and ``linux-headers-generic``, so Packer SSHes in and the Guest Additions
provisioner compiles. The run takes ~16 min (reboot + Guest Additions +
provisioning + minimize + export) and ends with::

   --> virtualbox-ovf.vm: 'virtualbox' provider box: ./../builds/build_complete/ubuntu-20.04-x86_64.virtualbox.box


focal-specific provisioning fixes
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

Two changes to ``scripts/ubuntu/shell_environment.sh`` were needed for focal
(both backward-compatible with 22.04+):

- ``btop`` is not in focal's apt repos (added upstream in 22.04). The script now
  installs it via apt where available and falls back to ``snap install btop`` on
  focal.
- The script now exports ``DEBIAN_FRONTEND=noninteractive`` and preseeds
  ``wireshark-common/install-setuid``. Otherwise the ``tshark`` install blocks
  forever on wireshark-common's debconf prompt over Packer's non-interactive SSH.


Automated build script
-----------------------

The whole pipeline above is codified in ``build-scripts/ubuntu-20.04-x86_64-virtualbox-build.sh``
(modelled on ``amazonlinux-2023-x86_64-virtualbox-build.sh``).
It extracts the kernel/initrd, runs the QEMU install, converts and exports the
OVF, and packages the box -- producing
``builds/build_complete/ubuntu-20.04-x86_64.virtualbox.box``:

.. code-block:: bash

   ./build-scripts/ubuntu-20.04-x86_64-virtualbox-build.sh

Tool locations and the work directory are overridable via environment variables
(``QEMU_DIR``, ``VBOXMANAGE``, ``PYTHON``, ``BUILDDIR``, ...); the defaults match
this host. Set ``CLEANUP=1`` to delete the work area on success. The script
preflights QEMU HAXM acceleration and aborts if it is unavailable (a TCG install
is too slow to be practical).


Applicability to other boxes
----------------------------

Any box whose installer ISO has a tight boot-menu window (or that otherwise
cannot be driven reliably on a given VirtualBox host) can use this pipeline --
including **Rocky Linux 8**, which uses the same GRUB-interrupt mechanism. For
ISOs with a forgiving menu timeout (Ubuntu 22.04+, current Rocky/Alma), the
standard :doc:`build-pipeline` (``virtualbox-iso``) remains the simpler path.


Related pages
-------------

- :doc:`build-pipeline` -- the standard ``virtualbox-iso`` build
- :doc:`/boxes/ubuntu-2004` -- the focal box, including the historical boot method
- :doc:`/templates/packer-sources` -- ``virtualbox-iso`` vs ``virtualbox-ovf`` sources
