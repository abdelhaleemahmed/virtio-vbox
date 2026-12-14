Rocky Linux 10
==============

**Status**: Built and tested (v1.0.0, Rocky 10.2) -- published as
``virtio-vbox/rockylinux-10``.

Rocky Linux 10 is built from the same kickstart and provisioning scripts as Rocky 8 and 9,
so the box layout, tooling, and shell environment are identical across the three releases.
The box currently tracks **Rocky 10.2** (updated from the earlier 10.1 build).


Specifications
--------------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Property
     - Value
   * - OS
     - Rocky Linux 10.2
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
     - 7.2.9 (testbuild) -- required for the el10 kernel; see `Known issues`_
   * - Box size
     - 464 MB
   * - Published as
     - ``virtio-vbox/rockylinux-10`` (version 1.0.0)


Use the published box
---------------------

Version 1.0.0 of this box is published on the GitHub release, with a catalog file that
Vagrant reads:

.. code-block:: bash

   vagrant init virtio-vbox/rockylinux-10 \
     https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-10.json
   vagrant up --provider virtualbox

See :doc:`/getting-started/using-published-boxes`.


ISO download
------------

The 10.2 build used a minimal ISO downloaded ahead of time from a fast Rocky Linux mirror
(any mirror listed at https://mirrors.rockylinux.org works), instead of letting Packer fetch
the boot ISO from ``iso_url``. Pre-downloading avoids Packer's download timeout on slow
mirrors.

The downloaded ISO is checksum-verified against the official Rocky ``CHECKSUM``
(``Rocky-10.2-x86_64-minimal.iso`` -> sha256 ``aac6ac3c…f6c8``).


Build command
-------------

As with Rocky 9.8, the el10 kernel dropped ``from_timer()`` in favour of the backported
``timer_container_of()``; the Guest Additions in VirtualBox 7.1.x / 7.2.8 fail to compile,
so the build overrides the GA ISO with the 7.2.9 testbuild (see `Known issues`_). The
repeatable wrapper ``build-scripts/rockylinux-10.2-x86_64-virtualbox-build.sh`` encodes this; it is
equivalent to:

.. code-block:: bash

   cd packer_templates
   packer init -upgrade .
   packer build -force \
     -var 'sources_enabled=["source.virtualbox-iso.vm"]' \
     -var "iso_target_path=C:/iso/Rocky-10.2-x86_64-minimal.iso" \
     -var "iso_checksum=sha256:aac6ac3ce781b91a91ce78463405f66c611a5dca4b3840c79e5e01d97302f6c8" \
     -var "vbox_guest_additions_url=file:///C:/ga-iso/VBoxGuestAdditions_7.2.9.iso" \
     -var "vbox_guest_additions_sha256=475e658ab8ace675c6fa5cca0a6b33a3afb981d05230dd744934dbf45523d315" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-10-x86_64.pkrvars.hcl" \
     .

Once a stable VirtualBox release (>= 7.2.9) is installed on the build host, the GA
overrides can be dropped.


Add and use
-----------

.. code-block:: bash

   vagrant box add --name rockylinux-10 \
     ../builds/build_complete/rockylinux-10.2-x86_64.virtualbox.box

   mkdir ~/test-rocky10 && cd ~/test-rocky10
   vagrant init rockylinux-10
   vagrant up
   vagrant ssh


Configuration parity with Rocky 8 / 9
-------------------------------------

The box uses the shared RHEL kickstart and ``shell_environment.sh``, so it matches the
Rocky 8.10 and 9.8 boxes: ext4 single-partition layout (no swap), VirtIO disk, permissive
SELinux, disabled firewall, ``fstrim.timer`` enabled, journal capped at 50 MB, the same
pre-installed tooling (bat, eza, btop, ncdu, fzf, termshark, htop, tmux, jq, tree, vim),
colored prompt/aliases, and ``kernel-devel`` / ``kernel-headers`` retained for GA
recompilation. See :doc:`rocky-linux-9` for the full tool and verification tables.


Known issues
------------

**Guest Additions fail to compile on the el10 kernel (from_timer).**
The Rocky 10.x kernel dropped ``from_timer()`` in favour of ``timer_container_of()`` (the
same change Red Hat backported into the el9_8 kernel). VirtualBox Guest Additions older
than 7.2.9 still call ``from_timer()``, so ``vboxguest`` fails to build:

.. code-block:: text

   timer-r0drv-linux.c: error: implicit declaration of function 'from_timer'
   make[2]: *** [scripts/Makefile.build] Error 1

Both the host's bundled 7.1.18 GA and the latest stable 7.2.8 GA hit this. The fix is to
build the Guest Additions from the **VirtualBox 7.2.9 testbuild** ISO
(``VBoxGuestAdditions_7.2.9-174038.iso``), overridden via ``vbox_guest_additions_url`` as
shown in `Build command`_. With 7.2.9 the module compiles and ``modinfo vboxsf`` succeeds.
See :doc:`rocky-linux-9` for the identical fix on Rocky 9.8.

If you encounter other issues, see :doc:`/reference/troubleshooting`.


Related pages
-------------

- :doc:`rocky-linux-9` -- Rocky 9.8 box (same configuration + GA fix)
- :doc:`rocky-linux-8` -- Rocky 8.10 box
- :doc:`/templates/kickstart` -- shared kickstart configuration
