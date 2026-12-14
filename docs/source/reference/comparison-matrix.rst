Box Comparison Matrix
=====================

Side-by-side comparison of the nine boxes in virtio-vbox 1.0.0. All of them are built and
tested. Five Linux boxes are published on the HCP Vagrant Registry; Ubuntu 20.04 and 24.04
are not published in 1.0.0 (they will be rebuilt with VirtIO storage and published later),
and the two Windows boxes are not (Microsoft's licence does not allow redistributing pre-built Windows images),
so build them yourself. Ubuntu 22.04 and Windows 11 are still planned and are not included.

The values below are those of the 1.0.0 boxes, read from their OVF descriptors.

.. contents:: On this page
   :local:
   :depth: 2


Linux boxes
-----------

.. list-table::
   :header-rows: 1
   :widths: 16 12 12 12 12 12 12 12

   * - Feature
     - Rocky 8
     - Rocky 9
     - Rocky 10
     - Ubuntu 20.04
     - Ubuntu 24.04
     - Ubuntu 26.04
     - Debian 13
   * - **Version**
     - 8.10
     - 9.8
     - 10.2
     - 20.04.6
     - 24.04.3
     - 26.04
     - 13.5
   * - **Published as**
     - ``abdelhaleemahmed/rockylinux-8``
     - ``abdelhaleemahmed/rockylinux-9``
     - ``abdelhaleemahmed/rockylinux-10``
     - Not published in 1.0.0
     - Not published in 1.0.0
     - ``abdelhaleemahmed/ubuntu-26.04``
     - ``abdelhaleemahmed/debian-13``
   * - **Box size**
     - 610 MB
     - 447 MB
     - 464 MB
     - 847 MB
     - 738 MB
     - 846 MB
     - 1.25 GB
   * - **Installer**
     - Kickstart
     - Kickstart
     - Kickstart
     - Autoinstall
     - Autoinstall
     - Autoinstall
     - Preseed
   * - **Firmware**
     - EFI
     - EFI
     - EFI
     - BIOS
     - BIOS
     - EFI
     - EFI
   * - **RAM**
     - 3 GB
     - 3 GB
     - 3 GB
     - 2 GB
     - 2 GB
     - 3 GB
     - 3 GB
   * - **CPUs**
     - 2
     - 2
     - 2
     - 2
     - 2
     - 2
     - 2
   * - **Disk controller**
     - VirtIO
     - VirtIO
     - VirtIO
     - SATA
     - SATA
     - VirtIO
     - VirtIO
   * - **Disk size**
     - 64 GB
     - 64 GB
     - 64 GB
     - 20 GB
     - 64 GB
     - 64 GB
     - 64 GB
   * - **Root filesystem**
     - ext4
     - ext4
     - ext4
     - ext4
     - ext4
     - ext4
     - ext4 on LVM
   * - **Swap**
     - None
     - None
     - None
     - Installer default
     - Installer default
     - Installer default
     - LVM swap volume
   * - **Package manager**
     - dnf
     - dnf
     - dnf
     - apt
     - apt
     - apt
     - apt
   * - **SELinux / AppArmor**
     - SELinux permissive
     - SELinux permissive
     - SELinux permissive
     - AppArmor (default)
     - AppArmor (default)
     - AppArmor (default)
     - AppArmor (default)
   * - **Firewall**
     - firewalld disabled
     - firewalld disabled
     - firewalld disabled
     - Distro default
     - Distro default
     - Distro default
     - Distro default
   * - **fstrim.timer**
     - Enabled by script
     - Enabled by script
     - Enabled by script
     - Distro default
     - Distro default
     - Distro default
     - Distro default
   * - **Kernel headers kept**
     - Yes
     - Yes
     - Yes
     - No (purged)
     - No (purged)
     - No (purged)
     - No (purged)
   * - **VMDK -> VDI on first up**
     - Yes
     - Yes
     - Yes
     - Yes
     - Yes
     - Yes
     - Yes

.. note::

   The Ubuntu 20.04 disk size comes from the QEMU-assisted build (``DISK_GB=20`` in
   ``build-scripts/ubuntu-20.04-x86_64-virtualbox-build.sh``). The Ubuntu 20.04 and 24.04 boxes were built
   with BIOS firmware, 2 GB RAM and a SATA disk; a new build of 24.04 from the current
   template uses the defaults (EFI, 3 GB, VirtIO).


Windows boxes
-------------

.. list-table::
   :header-rows: 1
   :widths: 30 35 35

   * - Feature
     - Windows 10
     - Windows Server 2022
   * - **Edition**
     - Enterprise LTSC 2021
     - Standard (Desktop Experience)
   * - **Box size**
     - 6.4 GB
     - 6.1 GB
   * - **Published**
     - No (build it yourself)
     - No (build it yourself)
   * - **Firmware**
     - EFI
     - EFI
   * - **RAM**
     - 4 GB
     - 4 GB
   * - **CPUs**
     - 2
     - 4
   * - **Disk controller**
     - SATA
     - SATA
   * - **Disk size**
     - 128 GB
     - 128 GB
   * - **Filesystem**
     - NTFS
     - NTFS
   * - **Communicator**
     - WinRM
     - WinRM
   * - **VMDK -> VDI on first up**
     - No
     - No


CLI tools
---------

Tools installed on each Linux box. "apt"/"dnf"/"EPEL" is the source of the package;
"GitHub" means the latest release binary is downloaded during the build.

.. list-table::
   :header-rows: 1
   :widths: 25 25 25 25

   * - Tool
     - Rocky 8 / 9 / 10
     - Ubuntu 20.04 / 24.04 / 26.04
     - Debian 13
   * - **bat** (cat replacement)
     - EPEL
     - apt (``batcat``, symlinked)
     - apt (``batcat``, symlinked)
   * - **eza** (ls replacement)
     - GitHub
     - GitHub
     - GitHub
   * - **btop**
     - EPEL
     - apt (snap fallback on 20.04)
     - apt
   * - **ncdu**, **fzf**, **htop**
     - EPEL
     - apt
     - apt
   * - **termshark** / **tshark**
     - GitHub / --
     - GitHub / apt
     - GitHub / apt
   * - **tmux**, **jq**, **tree**, **git**
     - Kickstart
     - Autoinstall
     - Not in preseed
   * - **vim**
     - ``vim-enhanced``
     - ``vim``
     - Not in preseed
   * - **curl**, **wget**, **rsync**
     - Kickstart
     - Autoinstall
     - Preseed
   * - **net-tools**
     - Kickstart
     - Autoinstall
     - Preseed
   * - **bind-utils** / **dnsutils**
     - ``bind-utils``
     - Not in autoinstall list
     - Not in preseed
   * - **tcpdump**, **traceroute**, **mtr**, **telnet**
     - Kickstart
     - Autoinstall
     - Not in preseed
   * - **bash-completion**
     - Kickstart
     - Autoinstall
     - Not in preseed

.. note::

   "Not in preseed" means the Debian build does not request the package; it may still be
   present if the Debian ``standard`` task pulls it in. Check with ``dpkg -l <package>``.
   termshark needs ``tshark`` at run time; the Rocky Linux scripts do not install it
   (install ``wireshark-cli`` with ``dnf`` to use termshark there).


Automated Install Comparison
-----------------------------

Each OS family uses a different unattended installation method during the Packer build.

.. list-table::
   :header-rows: 1
   :widths: 20 30 30 20

   * - Method
     - Used By
     - Format
     - Location in Repo
   * - **Kickstart**
     - Rocky 8, 9, 10
     - Plain text directives
     - ``http/rhel/`` (``8ks.cfg`` for Rocky 8, ``ks.cfg`` for 9 and 10)
   * - **Cloud-init autoinstall**
     - Ubuntu 20.04, 24.04, 26.04
     - YAML (user-data + meta-data)
     - ``http/ubuntu/`` (``http/ubuntu-focal/`` for 20.04)
   * - **Preseed**
     - Debian 13
     - debconf answers
     - ``http/debian/preseed.cfg``
   * - **Autounattend.xml**
     - Windows 10, Windows Server 2022
     - XML
     - ``win_answer_files/<version>/``

Key differences between the methods:

- **Kickstart** handles partitioning, package selection, user creation, and post-install
  scripts in a single file. Well-documented and mature for RHEL-family distributions.
- **Cloud-init** separates identity (meta-data) from configuration (user-data). More
  flexible for cloud deployments but requires a different mental model.
- **Preseed** answers the Debian Installer's debconf questions. Questions asked before the
  file is downloaded (language, keyboard) must be given on the kernel command line.
- **Autounattend.xml** is verbose XML required by Windows Setup. Handles product keys,
  partitioning, user accounts, and first-boot commands. Significantly more complex than
  the Linux methods.


Build Times
-----------

Build time depends mostly on the network (ISO download and package updates) and on the
host. Rough figures for the native ``virtualbox-iso`` builds:

- **Linux boxes**: typically 15-40 minutes once the ISO is cached (see
  :doc:`/getting-started/quickstart` for a phase-by-phase breakdown).
- **Windows boxes**: hours rather than minutes, because of Windows Updates and cleanup.
  The Windows Server 2022 box took 2 h 33 min (see :doc:`/boxes/windows-server-2022`).

.. note::

   The first build downloads the ISO, which adds significant time depending on mirror
   speed. Subsequent builds use the cached ISO. Windows ISOs are 5-6 GB.
