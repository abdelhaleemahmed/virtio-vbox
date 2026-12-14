ext4 Filesystem
===============

This project uses ext4 with a single root partition and no swap. This page explains why.


Kickstart partitioning
----------------------

The kickstart file defines the disk layout:

.. code-block:: text

   zerombr
   clearpart --all --initlabel
   part / --fstype=ext4 --grow --size=1

This creates:

- A single root partition (``/``) using the entire disk
- ext4 filesystem
- No ``/boot`` partition (boot files live on ``/``)
- No swap partition
- No LVM
- Plus the platform boot partition added by ``reqpart`` (the EFI System Partition on the
  EFI-firmware boxes)


Why ext4 over XFS?
-------------------

RHEL/Rocky Linux defaults to XFS. We override this to ext4 for several reasons:

.. list-table::
   :header-rows: 1
   :widths: 25 40 35

   * - Feature
     - ext4
     - XFS
   * - Shrink filesystem
     - Supported (``resize2fs``)
     - Not supported
   * - ``fsck`` speed
     - Fast, well-tested
     - Fast, but less common usage
   * - TRIM/discard
     - Full support
     - Full support
   * - Disk zeroing
     - Efficient (``dd`` zeros compress well)
     - Efficient (same)
   * - Online grow
     - Supported
     - Supported
   * - Maximum file size
     - 16 TB
     - 8 EB
   * - Maturity
     - Since 2008 (Linux 2.6.28)
     - Since 2001 (Linux 2.4), default RHEL 7+
   * - VirtualBox compact
     - Works well with ``VBoxManage modifymedium --compact``
     - Works, but XFS metadata patterns may reduce effectiveness

The critical advantage is **shrink support**. With ext4, you can shrink the filesystem and
partition if needed (for example, to reduce the virtual disk size). XFS cannot be shrunk --
only grown.

See :doc:`/background/ext4-vs-xfs` for a deeper comparison.


Why a single partition?
-----------------------

Many Linux installations use multiple partitions:

.. code-block:: text

   /boot  - 1 GB
   /      - remaining space (LVM)
   swap   - 2 GB

We use a single root partition because:

1. **Simplicity**: one partition means no risk of ``/boot`` filling up or ``/`` running out of
   space while ``/home`` has plenty.
2. **Maximum usable space**: no overhead from LVM metadata or multiple filesystem superblocks.
3. **Better compression**: the ``minimize.sh`` script zeros free space on ``/`` and ``/boot``.
   With a single partition, all free space is zeroed in one pass.
4. **Lab VMs are disposable**: the complexity of LVM (snapshots, volume management) is
   unnecessary when you can ``vagrant destroy`` and rebuild in 20 minutes.
5. **TRIM efficiency**: ``fstrim`` operates on one filesystem instead of multiple.


Why no swap?
------------

Swap is omitted because:

1. **3 GB RAM is sufficient** for lab workloads (Ansible, Docker, small Kubernetes clusters).
2. **Swap on virtual disks is wasteful**: swapping to a virtual disk that lives on a physical
   disk adds a layer of indirection with no benefit. If the host is under memory pressure,
   the host OS will swap -- adding guest swap on top creates double swapping.
3. **No swap = simpler disk layout**: one fewer partition to manage.
4. **Performance**: swap on rotational or virtual storage is extremely slow. It is better to
   increase the VM RAM allocation than to add swap.

The kernel is told not to look for swap via sysctl:

.. code-block:: bash

   vm.swappiness=0

This is set in ``/etc/sysctl.d/99-vagrant-lab.conf`` by ``shell_environment.sh``.


Why no LVM?
-----------

LVM (Logical Volume Manager) adds a layer between the partition and the filesystem:

.. code-block:: text

   Without LVM:  partition -> ext4 -> files
   With LVM:     partition -> PV -> VG -> LV -> ext4 -> files

LVM is valuable in production for online volume resizing, snapshots, and striping across
multiple disks. None of these are needed in a lab VM with a single virtual disk. LVM adds
~4 MB metadata overhead and complexity in recovery scenarios.


Firmware: EFI by default
------------------------

The boxes keep the Bento template default, ``vbox_firmware = "efi"``. Under EFI the
kickstart's ``reqpart`` line adds the EFI System Partition that the firmware needs, so the
disk holds a small FAT32 ESP plus the single ext4 root partition. Secure boot is not
enabled.

The Ubuntu 20.04 box is the exception that the repository encodes: its pkrvars file sets
``vbox_firmware = "bios"`` because the focal boot command drives the BIOS isolinux menu (see
:doc:`/boxes/ubuntu-2004`). The Ubuntu 24.04 1.0.0 build also used BIOS
firmware.

The bootloader line in the kickstart:

.. code-block:: text

   bootloader --timeout=0 --location=mbr --append="console=tty0 console=ttyS0,115200n8 no_timer_check"

- ``--timeout=0`` is overridden to ``1`` by ``cleanup_dnf.sh`` (to allow GRUB menu access)
- ``--location=mbr`` writes GRUB to the Master Boot Record on BIOS; on EFI, Anaconda installs
  the bootloader to the EFI System Partition
- ``--append`` adds serial console support (useful for Packer to see boot messages)


Disk size: 64 GB
-----------------

The disk size is set to 65536 MB (64 GB) in ``pkr-sources.pkr.hcl``:

.. code-block:: hcl

   disk_size = var.disk_size == null ? (
     var.is_windows ? 131072 : 65536
   ) : var.disk_size

This is a thin-provisioned disk. The VMDK/VDI file starts small and grows as data is written
inside the guest. With TRIM/discard enabled, it can shrink as data is deleted.


Filesystem verification
-----------------------

After building, verify inside the VM:

.. code-block:: bash

   # Check filesystem type
   df -Th /
   # Expected: ext4

   # Check partitions
   lsblk
   # Expected: ext4 root plus the EFI System Partition, no swap

   # Check no LVM
   lvs
   # Expected: no output or "command not found"

   # Check boot mode
   [ -d /sys/firmware/efi ] && echo "EFI" || echo "BIOS"
   # Expected: EFI (BIOS on the Ubuntu 20.04 and 24.04 boxes)
