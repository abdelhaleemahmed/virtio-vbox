Ubuntu 24.04 LTS
================

**Status**: Built and tested -- ``ubuntu-24.04-x86_64.virtualbox.box`` (738 MB) via the native
``virtualbox-iso`` flow, but **not published in 1.0.0**. The 1.0.0 build used BIOS firmware,
2 GB RAM and a SATA disk controller. It will be rebuilt with VirtIO storage and published in a
later version; until then, build it yourself with the instructions below.


Overview
--------

Ubuntu 24.04 LTS (Noble Numbat) is a long-term support release, supported until April 2029
(with extended security maintenance until 2034). It is installed with the Subiquity
installer driven by a cloud-init autoinstall file, not kickstart.


Specifications
--------------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Property
     - Value
   * - OS
     - Ubuntu 24.04.3 LTS (``ubuntu-24.04.3-live-server-amd64.iso``)
   * - Architecture
     - x86_64 (amd64)
   * - Boot mode
     - BIOS (the 1.0.0 build); the template default is EFI
   * - Filesystem
     - ext4 root, Subiquity ``direct`` layout (no LVM)
   * - Disk size
     - 64 GB (thin-provisioned)
   * - RAM
     - 2048 MB (2 GB) in the 1.0.0 build
   * - CPUs
     - 2
   * - Disk controller
     - SATA (the 1.0.0 build); new builds from the current template use VirtIO
   * - Box size
     - 738 MB
   * - Published
     - No -- will be published after the VirtIO rebuild


Configuration files
-------------------

- ``os_pkrvars/ubuntu/ubuntu-24.04-x86_64.pkrvars.hcl`` -- ISO URL and checksum, guest OS
  types, and the GRUB ``e``-edit boot command that appends
  ``autoinstall ds=nocloud-net;s=http://{{.HTTPIP}}:{{.HTTPPort}}/ubuntu/``
- ``packer_templates/http/ubuntu/user-data`` -- the shared autoinstall file (also used by
  Ubuntu 26.04): ``vagrant`` user, ``direct`` storage layout, the extended package list,
  security updates, password-less sudo and the netplan ``dhcp-identifier: mac`` fix
- ``packer_templates/scripts/ubuntu/`` -- networking, sudoers, systemd, shell environment
  and cleanup scripts run after installation


Customizations
--------------

The box gets the same shell environment as the Rocky Linux boxes, adapted to apt:

1. Modern CLI tools: ``bat`` (installed as ``batcat`` and symlinked to ``bat``), ``ncdu``,
   ``fzf``, ``htop``, ``tshark`` and ``btop`` from apt (``btop`` falls back to snap where
   the apt package is unavailable), plus ``eza`` and ``termshark`` from their GitHub releases
2. Packages from the autoinstall file: vim, git, jq, tree, tmux, curl, wget, rsync, lsof,
   strace, sysstat, tcpdump, traceroute, telnet, mtr, net-tools, nfs-common,
   bash-completion, python3-pip
3. Colored prompt, aliases, history timestamps, MOTD
4. Journal capped at 50 MB, ``vm.swappiness=0``, IPv6 disabled via sysctl
5. Unattended upgrades and the apt-daily timers disabled
6. ``cachefilesd`` installed and enabled

As in upstream Bento, ``cleanup_ubuntu.sh`` removes the ``linux-headers`` packages at the end
of the build. Install them again (``sudo apt-get install linux-headers-$(uname -r)``) before
rebuilding Guest Additions inside the VM.


Build command
-------------

.. code-block:: bash

   cd packer_templates
   packer init -upgrade .
   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/ubuntu/ubuntu-24.04-x86_64.pkrvars.hcl" \
     .

The pkrvars file does not set ``vbox_firmware``, ``memory`` or
``vbox_hard_drive_interface``, so a new build uses the template defaults (EFI, 3 GB RAM,
VirtIO disk). To reproduce the 1.0.0 build, add
``-var 'vbox_firmware=bios' -var 'memory=2048' -var 'vbox_hard_drive_interface=sata'``.


Related pages
-------------

- :doc:`ubuntu-2604` -- Ubuntu 26.04 box (same autoinstall file)
- :doc:`ubuntu-2004` -- Ubuntu 20.04 box (focal-specific autoinstall)
- :doc:`ubuntu-2204` -- planned Ubuntu 22.04 box
- :doc:`/templates/cloud-init` -- Ubuntu autoinstall configuration
