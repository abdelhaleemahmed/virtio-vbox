Rocky Linux 9
=============

**Status**: Built and tested (v1.0.0) -- published as ``virtio-vbox/rockylinux-9``.

Rocky Linux 9 is the primary and first completed box in this project.


Specifications
--------------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Property
     - Value
   * - OS
     - Rocky Linux 9.8 (kernel 5.14.0-687.12.1.el9_8)
   * - Architecture
     - x86_64 (amd64)
   * - Boot mode
     - EFI (template default)
   * - Filesystem
     - ext4, single root partition (plus the EFI System Partition)
   * - Disk size
     - 64 GB (thin-provisioned)
   * - RAM
     - 3072 MB (3 GB)
   * - CPUs
     - 2
   * - Disk controller
     - VirtIO
   * - Graphics
     - VMSVGA (vboxsvga)
   * - Chipset
     - ICH9
   * - Network
     - NAT
   * - SELinux
     - Permissive
   * - Firewall
     - Disabled
   * - Swap
     - None
   * - Guest Additions
     - 7.2.9 (testbuild) -- required for the el9_8 kernel; see `Known issues`_
   * - Box size
     - 447 MB
   * - Published as
     - ``virtio-vbox/rockylinux-9`` (version 1.0.0)


Use the published box
---------------------

Version 1.0.0 of this box is published on the GitHub release, with a catalog file that
Vagrant reads:

.. code-block:: bash

   vagrant init virtio-vbox/rockylinux-9 \
     https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json
   vagrant up --provider virtualbox

See :doc:`/getting-started/using-published-boxes`.


Build command
-------------

On the current build host the host VirtualBox is 7.1.18, but the Rocky 9.8 kernel
(``5.14.0-687.12.1.el9_8``) dropped ``from_timer()`` in favour of the backported
``timer_container_of()``. The Guest Additions shipped with VirtualBox 7.1.x **and** 7.2.8
still call ``from_timer()`` and fail to compile ``vboxguest``. We therefore override the
Guest Additions ISO with the 7.2.9 testbuild, which builds cleanly on el9_8
(see `Known issues`_).

The repeatable wrapper ``build-scripts/rockylinux-9.8-x86_64-virtualbox-build.sh`` encodes this; it is
equivalent to:

.. code-block:: bash

   cd packer_templates
   packer init -upgrade .
   packer build -force \
     -var 'sources_enabled=["source.virtualbox-iso.vm"]' \
     -var "vbox_guest_additions_url=file:///C:/ga-iso/VBoxGuestAdditions_7.2.9.iso" \
     -var "vbox_guest_additions_sha256=475e658ab8ace675c6fa5cca0a6b33a3afb981d05230dd744934dbf45523d315" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     .

Once a stable VirtualBox release ships the el9_8 fix (>= 7.2.9), the GA overrides can be
dropped and the simple ``-only="virtualbox-iso.vm"`` form will work again.


Add and use
-----------

.. code-block:: bash

   # Add the box
   vagrant box add --name rockylinux-9 \
     ../builds/build_complete/rockylinux-9.8-x86_64.virtualbox.box

   # Create a VM
   mkdir ~/test-rocky9 && cd ~/test-rocky9
   vagrant init rockylinux-9
   vagrant up
   vagrant ssh


Pre-installed tools
-------------------

.. list-table::
   :header-rows: 1
   :widths: 20 80

   * - Tool
     - Version / source
   * - bat
     - EPEL (latest)
   * - eza
     - GitHub release (latest)
   * - btop
     - EPEL (latest)
   * - ncdu
     - EPEL (latest)
   * - fzf
     - EPEL (latest)
   * - termshark
     - GitHub release (latest)
   * - htop
     - EPEL (latest)
   * - tmux
     - Base repo
   * - jq
     - Base repo
   * - tree
     - Base repo
   * - vim-enhanced
     - Base repo

Also includes: curl, wget, git, rsync, nfs-utils, tcpdump, traceroute, telnet, mtr, lsof,
strace, sysstat, bind-utils, bash-completion, python3-pip.


Shell environment
-----------------

- Colored prompt (green user@host, blue directory)
- Aliases: ``cat`` -> bat, ``ls`` -> eza, ``ll``, ``la``, ``tree``, colorized grep/df/free
- History: timestamps, 10,000 entry buffer
- MOTD: OS, hostname, IP, disk usage, uptime on every login
- Journal capped at 50 MB
- sysctl: swappiness=0, IPv6 disabled


System configuration
--------------------

- SELinux: permissive
- Firewall: disabled
- Auto-updates: disabled
- fstrim.timer: enabled
- cachefilesd: enabled
- GRUB timeout: 1 second
- kernel-devel and kernel-headers: present


Verification checklist
----------------------

Run these checks after building to confirm everything is correct:

.. code-block:: bash

   # 1. Filesystem
   df -Th /                                    # ext4
   lsblk                                       # ext4 root + ESP, no swap
   [ -d /sys/firmware/efi ] && echo EFI || echo BIOS  # EFI

   # 2. TRIM
   sudo systemctl status fstrim.timer          # active
   sudo fstrim -v /                            # should report bytes trimmed

   # 3. Tools
   bat --version && eza --version && btop --version
   ncdu --version && fzf --version && termshark --version
   htop --version && tmux -V && jq --version
   tree --version && vim --version | head -1

   # 4. Shell
   echo $PS1                                   # color codes present
   alias                                       # cat->bat, ls->eza
   echo $HISTTIMEFORMAT                        # "%F %T "

   # 5. System
   getenforce                                  # Permissive
   sudo firewall-cmd --state 2>&1              # not running
   rpm -q kernel-devel                         # installed
   rpm -q kernel-headers                       # installed
   journalctl --disk-usage                     # <= 50 MB

See :doc:`/reference/verification-checklist` for the complete 23-point checklist.


Known issues
------------

**Guest Additions fail to compile on the el9_8 kernel (from_timer).**
Rocky 9.8 ships kernel ``5.14.0-687.12.1.el9_8``, into which Red Hat backported the
upstream ``from_timer()`` -> ``timer_container_of()`` timer-API rename. VirtualBox Guest
Additions older than 7.2.9 still call ``from_timer()``, so ``vboxguest`` fails to build:

.. code-block:: text

   /tmp/vbox.0/r0drv/linux/timer-r0drv-linux.c:754:37: error: implicit declaration of
   function 'from_timer'; did you mean 'mod_timer'?  [-Werror=implicit-function-declaration]
   make[2]: *** [scripts/Makefile.build:250: /tmp/vbox.0/combined-os-specific.o] Error 1

Both the host's bundled 7.1.18 GA and the (then) latest stable 7.2.8 GA hit this. The fix
is to build the Guest Additions from the **VirtualBox 7.2.9 testbuild** ISO
(``VBoxGuestAdditions_7.2.9-174038.iso``), overridden via ``vbox_guest_additions_url`` as
shown in `Build command`_. With 7.2.9 the module compiles and ``modinfo vboxsf`` succeeds.

This affects every el9_6+ / el9_8 kernel and will apply to the Rocky 10.2 update as well;
drop the override once a stable VirtualBox >= 7.2.9 is installed on the build host.

If you encounter other issues, see :doc:`/reference/troubleshooting`.


Related pages
-------------

- :doc:`/getting-started/quickstart` -- build walkthrough
- :doc:`/templates/kickstart` -- kickstart configuration
- :doc:`/features/vdi-conversion` -- VDI conversion on first boot
