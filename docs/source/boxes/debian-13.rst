Debian 13
=========

**Status**: Built and tested (v1.0.0) -- ``debian-13.5-x86_64.virtualbox.box`` (1.25 GB) via
the native ``virtualbox-iso`` flow, published as ``virtio-vbox/debian-13``.


Use the published box
---------------------

Version 1.0.0 of this box is published on the GitHub release, with a catalog file that
Vagrant reads:

.. code-block:: bash

   vagrant init virtio-vbox/debian-13 \
     https://abdelhaleemahmed.github.io/virtio-vbox/catalog/debian-13.json
   vagrant up --provider virtualbox

See :doc:`/getting-started/using-published-boxes`.


Overview
--------

Debian 13 (trixie) is installed from the official netinst ISO with the Debian Installer
(d-i), driven by a preseed file. It shares the Ubuntu/Debian provisioning chain in
``pkr-builder.pkr.hcl`` and gets the same shell environment as the other Linux boxes.


Specifications
--------------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Property
     - Value
   * - OS
     - Debian 13.5 (``debian-13.5.0-amd64-netinst.iso``)
   * - Architecture
     - x86_64 (amd64)
   * - VirtualBox guest OS type
     - ``Debian12_64``
   * - Boot mode
     - EFI (template default)
   * - Partitioning
     - LVM, d-i ``atomic`` recipe (all files in one ext4 root logical volume, plus a swap
       logical volume)
   * - Disk size
     - 64 GB (thin-provisioned)
   * - RAM
     - 3072 MB (3 GB)
   * - CPUs
     - 2
   * - Disk controller
     - VirtIO
   * - Box size
     - 1.25 GB
   * - Published as
     - ``virtio-vbox/debian-13`` (version 1.0.0)


Configuration files
-------------------

- ``os_pkrvars/debian/debian-13-x86_64.pkrvars.hcl`` -- ISO URL (``cdimage.debian.org``
  ``current`` netinst), checksum from ``SHA256SUMS``, guest OS types, and the boot command
- ``packer_templates/http/debian/preseed.cfg`` -- the preseed answers for d-i
- ``packer_templates/scripts/debian/`` -- networking, sudoers, systemd, Hyper-V (skipped on
  VirtualBox), shell environment and cleanup scripts


Boot command
------------

The VM boots with EFI firmware, so the netinst ISO shows a GRUB menu. Instead of editing a
menu entry, the boot command opens the GRUB console (``c``) and loads the installer kernel
and initrd directly:

.. code-block:: text

   linux /install.amd/vmlinuz auto=true priority=critical locale=en_US.UTF-8 keymap=us
         preseed/url=http://{{ .HTTPIP }}:{{ .HTTPPort }}/debian/preseed.cfg
         netcfg/get_hostname={{ .Name }} netcfg/get_domain=vagrantup.com
   initrd /install.amd/initrd.gz
   boot

- ``auto=true priority=critical`` makes d-i ask no questions and fetch the preseed file over
  HTTP from Packer's built-in server.
- ``locale`` and ``keymap`` are on the kernel command line because d-i asks for them before
  the preseed file is downloaded.
- ``boot_keygroup_interval = "250ms"`` slows down the typing of the long boot command. On
  the build host VirtualBox occasionally dropped scancodes, which truncated the command and
  left d-i waiting at "Select a language".
- ``vbox_boot_wait = "8s"`` gives the GRUB menu time to appear before typing starts.


Preseed highlights
------------------

``packer_templates/http/debian/preseed.cfg`` sets:

- **Locale and keyboard**: ``en_US.UTF-8``, US keyboard, time zone UTC, hardware clock in UTC
- **Mirror**: ``httpredir.debian.org`` (``/debian/``), no proxy
- **Partitioning**: ``partman-auto/method lvm`` with the ``atomic`` recipe, using the whole
  disk without confirmation
- **Accounts**: root login disabled; user ``vagrant`` (UID 1000) with password ``vagrant``
- **Packages**: tasks ``standard`` and ``ssh-server``, plus ``openssh-server sudo bzip2
  acpid cryptsetup zlib1g-dev wget curl dkms fuse make nfs-common net-tools cifs-utils
  rsync``; a full upgrade during installation; popularity-contest disabled
- **Bootloader**: GRUB installed automatically
- **late_command**: password-less sudo for ``vagrant`` in ``/etc/sudoers.d/vagrant`` and the
  ``cdrom`` entry commented out in ``/etc/apt/sources.list``


Provisioning
------------

After the shared scripts (package update, build tools, MOTD, Vagrant key, SSH settings,
VirtualBox Guest Additions), the Debian-specific scripts run:

1. ``networking_debian.sh`` -- disables predictable interface names
   (``net.ifnames=0 biosdevname=0``), so the NIC is ``eth0``
2. ``sudoers_debian.sh`` -- ``secure_path`` and ``/etc/sudoers.d/99_vagrant``
3. ``systemd_debian.sh`` -- installs ``libpam-systemd``
4. ``hyperv_debian.sh`` -- only acts on Hyper-V builds
5. ``shell_environment.sh`` -- the shell environment (below)
6. ``cleanup_debian.sh`` -- cleanup (below)

Shell environment (``scripts/debian/shell_environment.sh``):

- ``bat`` (as ``batcat``, symlinked to ``bat``), ``btop``, ``ncdu``, ``fzf``, ``htop`` and
  ``tshark`` from apt. Debian 13 packages ``btop`` and has no snap, so no fallback is needed.
- ``eza`` and ``termshark`` from their latest GitHub releases.
- ``DEBIAN_FRONTEND=noninteractive`` and a preseeded ``wireshark-common`` answer, so the
  ``tshark`` install does not stop at a debconf prompt.
- Debian's color prompt enabled for ``vagrant``, the same aliases (``cat`` -> bat,
  ``ls`` -> eza), history timestamps and login MOTD as the other boxes.
- Journal capped at 50 MB; ``vm.swappiness=0`` and IPv6 disabled via sysctl.
- ``unattended-upgrades`` and the apt-daily timers disabled; ``cachefilesd`` enabled.

Cleanup (``scripts/debian/cleanup_debian.sh``):

- On EFI, installs GRUB to the removable-media fallback path (``--removable``), so the VM
  still boots after export when the EFI boot entries in NVRAM are not preserved.
- Purges ``linux-headers``, old kernels, ``linux-source``, ``-dev`` packages, X11 libraries,
  ``popularity-contest`` and ``installation-report``; cleans apt caches, logs, ``/tmp`` and
  the machine ID.


Differences from the other Linux boxes
--------------------------------------

- **LVM and swap**: the ``atomic`` recipe creates an LVM layout with a swap logical volume,
  unlike the single-partition, swap-less Rocky Linux and Ubuntu boxes. ``vm.swappiness=0``
  still applies. This layout, together with the full upgrade during installation, also
  explains part of the larger box size.
- **Fewer extra packages**: the preseed does not install ``tmux``, ``jq``, ``tree``, ``git``
  or ``vim``; install them with ``apt-get`` if you need them.
- **Kernel headers removed**: as on Ubuntu, the cleanup purges ``linux-headers``. Install
  ``linux-headers-$(uname -r)`` again before rebuilding Guest Additions.
- **fstrim.timer**: the Debian scripts do not enable it explicitly. Check with
  ``systemctl is-enabled fstrim.timer`` and enable it if needed.


Build command
-------------

.. code-block:: bash

   cd packer_templates
   packer init -upgrade .
   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/debian/debian-13-x86_64.pkrvars.hcl" \
     .

The wrapper ``build-scripts/debian-13-x86_64-virtualbox-build.sh`` records the exact build
used for the published box (a local netinst ISO and a separate output folder); edit its
paths before running it.


Related pages
-------------

- :doc:`ubuntu-2404` -- Ubuntu 24.04 box (shares the apt-based provisioning chain)
- :doc:`/scripts/overview` -- provisioning script order
- :doc:`/getting-started/using-published-boxes` -- using the published boxes
