Glossary
========

This glossary defines technical terms used throughout the documentation.

.. glossary::
   :sorted:

   OVF
      Open Virtualization Format. An open standard for packaging and
      distributing virtual machines. An OVF package consists of multiple files:
      an ``.ovf`` descriptor (XML), one or more disk images (``.vmdk``), and
      optionally a manifest (``.mf``) with checksums. Packer exports VirtualBox
      VMs in OVF format before packaging them into Vagrant boxes.

   OVA
      Open Virtual Appliance. A single-file archive (tar) containing all the
      files of an :term:`OVF` package. OVA files are convenient for
      distribution but are functionally identical to an unpacked OVF directory.

   VMDK
      Virtual Machine Disk. A disk image format originally developed by VMware
      and also supported by VirtualBox. VMDK is the default disk format used
      by Packer when building VirtualBox images. It does not support online
      compaction or TRIM passthrough in VirtualBox, which is why we convert to
      :term:`VDI`.

   VDI
      VirtualBox Disk Image. The native disk format for VirtualBox. VDI
      supports online compaction (``VBoxManage modifymedium --compact``) and
      TRIM/discard passthrough, making it the preferred format for VirtualBox
      VMs that need efficient disk space management.

   VHD
      Virtual Hard Disk. A disk image format developed by Microsoft, used by
      Hyper-V and Azure. Not used in this project but commonly encountered in
      virtualization contexts.

   Kickstart
      An automated installation method for Red Hat-based Linux distributions
      (RHEL, CentOS, Rocky Linux, Fedora, AlmaLinux). A kickstart file
      (``.ks``) contains all the answers to the installer's questions: disk
      layout, package selection, network configuration, user accounts, and
      post-installation scripts. Packer serves the kickstart file via HTTP to
      the VM during OS installation.

   Preseed
      The Debian/Ubuntu equivalent of :term:`Kickstart`. A preseed file
      provides automated answers to the Debian installer (``d-i``) questions.
      Used for building Ubuntu boxes in this project's upstream Bento
      framework.

   cloud-init
      A multi-distribution package that handles early initialization of cloud
      and virtual machine instances. It can configure users, SSH keys, package
      installation, and run custom scripts on first boot. Newer versions of
      Ubuntu and some Rocky Linux configurations use cloud-init with
      ``autoinstall`` instead of traditional :term:`Preseed` or
      :term:`Kickstart`.

   PXE
      Preboot Execution Environment. A standard for booting computers over a
      network. PXE uses :term:`DHCP` for IP assignment and :term:`TFTP` to
      download a boot image. Packer uses PXE-like boot sequences to deliver
      kickstart/preseed URLs to the VM installer.

   TRIM
      A command that allows an operating system to inform the storage device
      which blocks of data are no longer in use. In virtual environments, TRIM
      (via ``fstrim`` or the ``discard`` mount option) tells the hypervisor
      that the guest has freed certain blocks, allowing the host to reclaim
      the space in the virtual disk file. Requires :term:`VDI` format and
      proper SATA controller flags in VirtualBox.

   DKMS
      Dynamic Kernel Module Support. A framework that automatically rebuilds
      kernel modules (like VirtualBox Guest Additions) when a new kernel is
      installed. Requires ``kernel-devel`` and ``kernel-headers`` packages to
      be present, which is why our builds retain these packages.

   fstrim
      A Linux utility that sends :term:`TRIM` commands to the storage device
      for all unused blocks on a mounted filesystem. Running ``fstrim -av``
      trims all mounted filesystems. A systemd timer (``fstrim.timer``)
      can run this weekly. In VirtualBox with :term:`VDI` and proper controller
      flags, fstrim reclaims space on the host.

   discard
      A mount option or SATA controller flag that enables :term:`TRIM`
      passthrough. In VirtualBox, the ``discard`` flag on a SATA port tells
      the virtual controller to pass TRIM commands from the guest through to
      the :term:`VDI` file. Can also be used as a filesystem mount option
      (``-o discard``) for continuous TRIM, though periodic ``fstrim`` is
      generally preferred.

   nonrotational
      A SATA controller flag in VirtualBox that tells the guest OS the
      underlying storage is not a spinning disk (i.e., it behaves like an
      SSD). This hint causes the OS to enable TRIM-related optimizations and
      skip unnecessary seek optimizations designed for rotational media.

   VirtIO
      A virtualization standard for network and disk device drivers. VirtIO
      drivers are paravirtualized, meaning they are designed specifically for
      virtual environments and avoid the overhead of emulating real hardware.
      Using VirtIO for disk (``virtio-scsi``) and network controllers provides
      better I/O performance than emulated SATA or Intel E1000 adapters.

   SATA
      Serial ATA. A bus interface for connecting storage devices. In
      VirtualBox, the SATA controller (emulating an ICH9 or AHCI chipset)
      connects virtual disks to the VM. The ``discard`` and ``nonrotational``
      flags are set on individual SATA ports.

   ICH9
      Intel I/O Controller Hub 9. A chipset emulated by VirtualBox for the
      SATA controller. ICH9 provides AHCI support, which is required for
      :term:`TRIM` passthrough and modern disk features.

   VMSVGA
      A graphics controller type in VirtualBox that emulates a VMware SVGA
      adapter. VMSVGA is the recommended graphics controller for Linux guests
      as it provides better performance and compatibility than the legacy VBoxVGA
      or VBoxSVGA options.

   Packer
      An open-source tool by HashiCorp for creating identical machine images
      for multiple platforms from a single source configuration. Packer
      automates the creation of VirtualBox VMs by booting an ISO, running the
      installer with a :term:`Kickstart` or :term:`Preseed` file, executing
      provisioning scripts, and exporting the result as a Vagrant box.

   Vagrant
      An open-source tool by HashiCorp for building and managing portable
      virtual development environments. Vagrant uses a ``Vagrantfile`` to
      define VM configuration and integrates with providers like VirtualBox,
      VMware, and libvirt. The boxes produced by this project are consumed
      by Vagrant.

   VBoxManage
      The command-line interface for VirtualBox. ``VBoxManage`` can create,
      modify, and control VMs and virtual disks. Key commands used in this
      project include ``clonemedium`` (VMDK to VDI conversion),
      ``storageattach`` (attaching disks), ``storagectl`` (controller
      settings), and ``modifymedium --compact`` (compacting VDI files).

   HCL
      HashiCorp Configuration Language. The configuration language used by
      Packer (and Terraform). Packer templates (``.pkr.hcl``) and variable
      files (``.pkrvars.hcl``) are written in HCL. It supports variables,
      expressions, blocks, and functions.

   EPEL
      Extra Packages for Enterprise Linux. A community-maintained repository
      that provides additional packages for RHEL-based distributions. Many of
      the modern CLI tools installed in our boxes (``bat``, ``btop``, ``eza``,
      ``fzf``, ``htop``, ``ncdu``) come from EPEL.

   EFI
      Extensible Firmware Interface (specifically UEFI -- Unified EFI). A
      modern firmware interface that replaces legacy :term:`BIOS`. EFI uses
      :term:`GPT` partitioning and supports secure boot. EFI is the template
      default and is used by most of our boxes (secure boot off).

   BIOS
      Basic Input/Output System. The legacy firmware interface for x86
      computers. BIOS uses :term:`MBR` partitioning and is simpler to configure
      in virtual environments. The Ubuntu 20.04 and 24.04 boxes use BIOS boot
      mode; the other boxes use :term:`EFI`.

   MBR
      Master Boot Record. A legacy partition table format used with
      :term:`BIOS` boot. MBR supports disks up to 2TB and up to four primary
      partitions. Used by the BIOS-firmware boxes.

   GPT
      GUID Partition Table. A modern partition table format used with
      :term:`EFI` boot. GPT supports disks larger than 2TB and up to 128
      partitions. Used by the EFI-firmware boxes.

   ext4
      Fourth Extended Filesystem. A journaling filesystem and the default for
      many Linux distributions. We use ext4 instead of :term:`XFS` because it
      compacts better in virtual disk images and works reliably with
      :term:`fstrim` in VirtualBox.

   XFS
      A high-performance 64-bit journaling filesystem. XFS is the default
      filesystem in RHEL/Rocky Linux. While excellent for production servers,
      it does not compact as well as :term:`ext4` in virtual disk images,
      which is why our boxes use ext4.

   OUI
      Organizationally Unique Identifier. The first three octets of a MAC
      address that identify the manufacturer. VirtualBox uses the OUI
      ``08:00:27`` for its virtual network adapters.

   DHCP
      Dynamic Host Configuration Protocol. A network protocol that
      automatically assigns IP addresses to devices on a network. VirtualBox's
      NAT and host-only networks include built-in DHCP servers that assign
      addresses to VMs.

   TFTP
      Trivial File Transfer Protocol. A simple file transfer protocol used
      in :term:`PXE` boot environments to transfer boot images and
      configuration files. Packer's built-in HTTP server serves a similar
      role, delivering kickstart files to the VM installer.

   NAT
      Network Address Translation. A networking mode in VirtualBox where the
      VM shares the host's IP address for outbound connections. NAT is the
      default network mode and provides internet access without exposing the
      VM on the local network. Port forwarding can be configured to access
      VM services from the host.

   NFS
      Network File System. A distributed filesystem protocol that allows
      sharing directories between machines. Vagrant can use NFS for synced
      folders, though our boxes disable synced folders by default.
