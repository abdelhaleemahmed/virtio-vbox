Changelog
=========

All notable changes to this project are documented in this page. virtio-vbox
customizes the upstream `Bento <https://github.com/chef/bento>`_ framework to
produce minimal, VDI-optimized Vagrant boxes for DevOps lab use.

v1.0.0 (2026-12-14)
--------------------

First public release. The project is now called **virtio-vbox**
(https://github.com/abdelhaleemahmed/virtio-vbox).

Boxes
^^^^^

All nine boxes were built and tested:

- Rocky Linux 8.10 (610 MB)
- Rocky Linux 9.8 (447 MB)
- Rocky Linux 10.2 (464 MB)
- Ubuntu 20.04 LTS (847 MB)
- Ubuntu 24.04 LTS (738 MB)
- Ubuntu 26.04 LTS (846 MB)
- Debian 13.5 (1.25 GB)
- Windows 10 Enterprise LTSC 2021 (6.4 GB)
- Windows Server 2022 (6.1 GB)

Five Linux boxes are published as version 1.0.0 on the v1.0.0 GitHub release,
with a Vagrant catalog file for each on the documentation site: ``rockylinux-8``, ``rockylinux-9``,
``rockylinux-10``, ``debian-13`` and ``ubuntu-26.04``. Ubuntu 20.04 and 24.04
are built but not published in 1.0.0; they will be rebuilt with VirtIO
storage (and a 64 GB disk for 20.04) and published in a later version. The
Windows boxes are not published because
Microsoft's licence does not allow redistributing pre-built Windows images;
build them from the templates. Ubuntu 22.04 and Windows 11 remain planned.

Changes since the initial development snapshot
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

- The boxes use the template defaults of **EFI firmware** and **3 GB RAM**
  (Ubuntu 20.04 and 24.04 were built with BIOS firmware and 2 GB RAM).
- The RHEL kickstarts add ``reqpart`` so Anaconda creates the platform boot
  partition next to the single ext4 root.
- Rocky Linux 9.8 and 10.2 are built with VirtualBox Guest Additions 7.2.9,
  which compile against the el9_8/el10 kernels.
- Added Debian 13 (preseed), Ubuntu 20.04 (focal-specific autoinstall, built
  with the QEMU-assisted pipeline) and Ubuntu 26.04.
- Added Windows 10 Enterprise LTSC 2021 and Windows Server 2022 builds.
- Documented why the box ships a VMDK: VirtualBox's OVF importer accepts only
  VMDK and RAW disks, so the embedded Vagrantfile converts the disk to VDI on
  the first ``vagrant up``.
- Added a page on using the published boxes and a Debian 13 page.

Initial development snapshot (2026-04-08)
-----------------------------------------

First working Rocky Linux 9 build. The items below describe that snapshot;
where they differ from v1.0.0 (firmware, RAM), the v1.0.0 entry above applies.

Kickstart Changes
^^^^^^^^^^^^^^^^^

- Switched from ``server-product-environment`` to ``minimal-environment`` to
  reduce installed package count from ~1200 to ~300.
- Changed default filesystem from XFS to **ext4** for better compaction and
  TRIM support.
- Configured **BIOS boot** (MBR) instead of EFI/GPT for maximum VirtualBox
  compatibility.
- Removed swap partition entirely -- unnecessary for lab VMs with sufficient RAM.
- Set SELinux to **permissive** mode to reduce friction in lab environments.
- Disabled the firewall (``firewalld``) by default for simplified networking.

Shell Environment
^^^^^^^^^^^^^^^^^

- Added modern CLI tools via EPEL: ``bat``, ``btop``, ``ncdu``, ``fzf``,
  ``htop``, ``eza``, ``termshark``.
- Configured custom shell prompt with hostname, user, and working directory.
- Added shell aliases for common operations (``ll``, ``la``, ``gs``, ``gd``,
  etc.).
- Configured persistent shell history with timestamps and increased history
  size.
- Added a custom MOTD (Message of the Day) displaying system information.
- Set journald log cap to 50MB to prevent unbounded log growth.
- Applied sysctl tuning for improved network and VM performance.

Guest Additions
^^^^^^^^^^^^^^^

- Retained ``kernel-devel`` and ``kernel-headers`` packages after Guest
  Additions installation so DKMS can rebuild modules after kernel updates.

Vagrantfile
^^^^^^^^^^^

- Added automatic **VMDK to VDI conversion** trigger that runs on first
  ``vagrant up``, converting the disk format and enabling TRIM support.
- Enabled ``discard`` and ``nonrotational`` flags on the SATA controller for
  proper TRIM/fstrim passthrough to the host.
- Disabled synced folders by default (not needed for most lab use cases).
- Disabled ``vagrant-vbguest`` plugin auto-update to prevent conflicts with
  pre-installed Guest Additions.

Build Pipeline
^^^^^^^^^^^^^^

- Added ``expect_disconnect`` to provisioner blocks to handle VM reboots
  during kernel updates without failing the build.
- Created ``shell_environment.sh`` provisioning script that installs and
  configures all shell tools and customizations.

Custom Variables
^^^^^^^^^^^^^^^^

- Set disk size to **64GB** (thin-provisioned, grows on demand).
- Set RAM to **2GB** (2048 MB).
- Configured **BIOS** firmware (no EFI).
- Set graphics controller to **VMSVGA** (recommended for VirtualBox).
- Set disk and NIC controllers to **VirtIO** for best I/O performance.

Documentation
^^^^^^^^^^^^^

- Added Sphinx-based documentation with reStructuredText source.
- Added Arabic (ar) internationalization support via sphinx-intl.
- Created comprehensive guides covering architecture, templates, scripts,
  features, technical background, and reference material.
