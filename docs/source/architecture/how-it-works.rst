How It Works
============

This page explains the end-to-end flow from running ``packer build`` to having a working
Vagrant box.


High-level flow
---------------

.. code-block:: text

   ISO + Kickstart/Cloud-init
          │
          ▼
   ┌──────────────┐     ┌─────────────────┐     ┌───────────────┐
   │  Packer       │────▶│  VirtualBox VM   │────▶│  Provisioning │
   │  (orchestrator)│     │  (EFI, ext4,    │     │  Scripts      │
   │               │     │   64GB, 3GB RAM) │     │  (6 phases)   │
   └──────────────┘     └─────────────────┘     └───────┬───────┘
                                                         │
                                                         ▼
                                                  ┌──────────────┐
                                                  │  vagrant      │
                                                  │  post-processor│
                                                  │  (.box file)  │
                                                  └──────┬───────┘
                                                         │
                                                         ▼
                                                  ┌──────────────┐
                                                  │  vagrant up   │
                                                  │  (VMDK→VDI   │
                                                  │   trigger)    │
                                                  └──────────────┘


Phase 1: VM creation
--------------------

Packer reads the source block from ``pkr-sources.pkr.hcl`` and tells VirtualBox to create a
VM with these settings:

- **Firmware**: EFI (``vbox_firmware`` default; a pkrvars file can set ``"bios"``, as the
  Ubuntu 20.04 one does)
- **Chipset**: ICH9 (``local.vbox_chipset``)
- **Graphics**: VMSVGA (``local.vbox_gfx_controller``)
- **Disk**: 65536 MB (64 GB), VirtIO interface (``local.vbox_hard_drive_interface``)
- **ISO interface**: VirtIO (``local.vbox_iso_interface``)
- **Memory**: 3072 MB for Linux, 4096 MB for Windows (template defaults; override with
  ``-var memory=...``)
- **CPUs**: 2

The VM boots from the ISO. Packer serves the kickstart file via a built-in HTTP server and
types a boot command that passes the kickstart URL to the Anaconda installer.


Phase 2: OS installation
-------------------------

The kickstart file (``http/rhel/ks.cfg``) drives the unattended installation:

- **Partitioning**: ``reqpart`` plus ``part / --fstype=ext4 --grow --size=1`` -- the
  platform boot partition (the EFI System Partition under EFI) and a single ext4 root
  partition that uses all remaining space; no swap, no LVM, no separate ``/boot``
- **Bootloader**: ``bootloader --timeout=0 --location=mbr`` -- under EFI, Anaconda installs
  GRUB to the EFI System Partition
- **Network**: DHCP with IPv6 disabled
- **SELinux**: permissive
- **Firewall**: disabled
- **Packages**: minimal environment plus networking tools, development prerequisites, and
  packages listed in the kickstart ``%packages`` section

See :doc:`/templates/kickstart` for a line-by-line explanation.


Phase 3: Provisioning scripts
------------------------------

After the OS installs and reboots, Packer connects via SSH and runs scripts in this order:

1. **update_packages.sh** -- ``dnf -y upgrade``, reboot if needed
2. **build_tools.sh** -- install kernel-devel, kernel-headers, gcc, make for Guest Additions
   compilation
3. **motd.sh** -- write the Bento MOTD to ``/etc/motd``
4. **vagrant.sh** -- download and install the Vagrant insecure public key
5. **sshd.sh** -- set ``UseDNS no`` and ``GSSAPIAuthentication no``
6. **guest_tools_virtualbox.sh** -- mount the Guest Additions ISO, compile kernel modules,
   remove compilers but **keep** kernel-devel and kernel-headers
7. **shell_environment.sh** -- install EPEL tools (bat, btop, ncdu, fzf, htop), download
   eza and termshark from GitHub, configure prompt, aliases, history, MOTD, journal limit,
   sysctl, disable auto-updates, enable cachefilesd
8. **cleanup_dnf.sh** -- enable fstrim.timer, reduce GRUB timeout, remove old kernels and
   firmware, clean package caches, truncate logs, wipe machine-id
9. **minimize.sh** -- fill free space with zeros (``dd if=/dev/zero``), then delete the file
   to maximize compression in the box file

Each script group is followed by a reboot check. If the script installs kernel updates, the
VM reboots before proceeding.


Phase 4: Box packaging
----------------------

The ``vagrant`` post-processor packages the VM into a ``.box`` file:

- **Compression level**: 9 (maximum)
- **Output**: ``builds/build_complete/rockylinux-9.8-x86_64.virtualbox.box``
- **Vagrantfile template**: ``vagrantfile-linux-virtualbox.template``

The Vagrantfile template is embedded inside the box and contains the VMDK-to-VDI conversion
trigger.


Phase 5: First ``vagrant up``
------------------------------

When a user runs ``vagrant up`` with this box:

1. Vagrant extracts the box (VMDK + OVF + embedded Vagrantfile).
2. VirtualBox imports the OVF and creates a new VM.
3. The VM boots with the VMDK disk.
4. After boot, the ``trigger.after :up`` fires.
5. The trigger detects the VMDK, shuts down the VM, clones it to VDI, swaps the disk,
   enables discard/nonrotational flags, deletes the VMDK, and restarts.
6. On subsequent boots, the trigger sees the VDI is already attached and only ensures
   the discard flags are set.

See :doc:`/features/vdi-conversion` for the complete trigger walkthrough.


Why this order matters
----------------------

The script execution order is carefully chosen:

- **Updates first**: kernel updates must happen before Guest Additions compilation, because
  GA modules are built against the running kernel.
- **Build tools before GA**: kernel-devel and gcc must be present for ``VBoxLinuxAdditions.run``.
- **GA before cleanup**: the cleanup script removes gcc but keeps kernel-devel/headers.
- **Shell environment before cleanup**: EPEL packages are installed before cache cleanup.
- **Minimize last**: zeroing free space must be the final step for maximum compression.

See :doc:`/architecture/build-pipeline` for the detailed pipeline diagram.
