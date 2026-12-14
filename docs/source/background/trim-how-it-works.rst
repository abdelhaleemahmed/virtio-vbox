How TRIM Works
==============

This page provides a deep technical explanation of the TRIM protocol and how it flows from
the guest filesystem through VirtualBox to the host disk.


The problem TRIM solves
-----------------------

When a filesystem deletes a file, it only removes the directory entry and marks the blocks
as free in its internal metadata. The blocks themselves are not zeroed or released. The
storage device (physical SSD or virtual disk) has no way to know that those blocks are now
available.

On a physical SSD, this means the drive controller cannot erase those blocks proactively,
which leads to write amplification and performance degradation over time.

On a virtual disk, this means the virtual disk file never shrinks, even as the guest deletes
files. The host has no way to distinguish "free blocks inside the guest" from "data blocks"
because they all look like data from the outside.


TRIM/UNMAP/DISCARD: the same concept
--------------------------------------

Different layers use different names for the same operation:

.. list-table::
   :header-rows: 1
   :widths: 20 30 50

   * - Layer
     - Name
     - Description
   * - ATA (SATA)
     - TRIM (DATA SET MANAGEMENT)
     - ATA command to tell the drive which LBAs are no longer in use
   * - SCSI
     - UNMAP
     - SCSI command equivalent of TRIM
   * - NVMe
     - Deallocate (Dataset Management)
     - NVMe equivalent of TRIM
   * - Linux kernel
     - discard
     - Generic term used in the block layer
   * - Filesystem
     - fstrim / discard mount option
     - Userspace interface to issue TRIM commands
   * - VirtualBox
     - discard (storageattach flag)
     - Passes TRIM/UNMAP from guest to host

In the context of VirtualBox with VirtIO storage, the guest kernel sends **SCSI UNMAP**
commands, which VirtualBox translates to host-level operations on the VDI file.


The full TRIM flow in this project
-----------------------------------

.. code-block:: text

   1. Guest: fstrim runs (via fstrim.timer or manual)
      |
      v
   2. Guest kernel: identifies free blocks in ext4 bitmap
      |
      v
   3. Guest kernel: sends SCSI UNMAP commands to /dev/vda
      (VirtIO SCSI passthrough)
      |
      v
   4. VirtualBox: receives UNMAP on the virtual disk controller
      (because --discard on is set)
      |
      v
   5. VirtualBox: marks blocks in VDI as unallocated
      (VDI block allocation table updated)
      |
      v
   6. Host filesystem: VDI file sparse regions are released
      (host FS reclaims the space)


Step 1: fstrim
--------------

``fstrim`` is a userspace utility that walks the filesystem's free space bitmap and issues
``ioctl(FITRIM)`` to the block device for each free region.

.. code-block:: bash

   sudo fstrim -v /
   # /: 50.2 GiB (53912223744 bytes) trimmed

The ``-v`` flag shows how many bytes were trimmed. The kernel aggregates small free regions
into larger TRIM commands (minimum 512 bytes by default).

The ``fstrim.timer`` systemd timer runs this weekly:

.. code-block:: bash

   systemctl cat fstrim.timer

This is preferable to the ``discard`` mount option because:

- Batched TRIM is more efficient (fewer I/O operations)
- No latency penalty on individual file deletions
- Works with all filesystem types


Step 2-3: Kernel block layer
-----------------------------

The kernel converts the ``FITRIM`` ioctl into block-level discard requests. For VirtIO
devices (``/dev/vda``), these become SCSI UNMAP commands sent through the VirtIO SCSI
transport.

The ``--nonrotational on`` flag (set during VDI attachment) tells the kernel this device
supports discard operations. You can verify:

.. code-block:: bash

   # Check discard support
   cat /sys/block/vda/queue/discard_max_bytes
   # Should be non-zero (e.g., 2147483136)

   cat /sys/block/vda/queue/discard_granularity
   # Should be non-zero (e.g., 512)


Step 4-5: VirtualBox processing
--------------------------------

When VirtualBox receives an UNMAP command on a VDI with ``--discard on``:

1. It identifies which VDI blocks correspond to the UNMAP range.
2. It marks those blocks as "not allocated" in the VDI Block Allocation Table (BAT).
3. The BAT is a simple array mapping guest block numbers to host file offsets.
4. Marking a block as unallocated means it will read as zeros and does not consume space.


Step 6: Host filesystem behavior
---------------------------------

How the host reclaims space depends on the host filesystem:

- **NTFS (Windows)**: VirtualBox uses ``SetFileInformationByHandle`` with
  ``FileDispositionInfo`` to deallocate regions. NTFS handles this efficiently.
- **ext4 (Linux)**: VirtualBox uses ``fallocate(FALLOC_FL_PUNCH_HOLE)`` to create sparse
  regions in the VDI file.
- **APFS (macOS)**: similar to ext4, uses ``fcntl(F_PUNCHHOLE)`` for sparse file support.

You can observe the effect by checking the VDI file size versus its apparent size:

.. code-block:: bash

   # On Linux host
   ls -lh disk.vdi      # Apparent size (what the guest thinks)
   du -h disk.vdi       # Actual size on disk (after TRIM)


Why discard only works with VDI
-------------------------------

VirtualBox's VMDK implementation does not support the discard operation because:

1. **VMDK block allocation is different**: VMDK uses a grain-based allocation scheme (typically
   64 KB grains) with a different metadata structure. VirtualBox's VMDK code does not
   implement grain deallocation.
2. **OVF compatibility concern**: modifying the VMDK structure at runtime could break OVF
   export compatibility.
3. **VDI is native**: since VDI is VirtualBox's own format, the developers implemented discard
   support for VDI first (and only).

This is the fundamental reason why this project converts from VMDK to VDI.


Performance characteristics
---------------------------

.. list-table::
   :header-rows: 1
   :widths: 30 35 35

   * - Operation
     - With TRIM
     - Without TRIM
   * - fstrim runtime
     - 1-5 seconds
     - N/A (not run)
   * - VDI size after 1 GB file delete
     - Returns to ~original
     - Stays 1 GB larger
   * - Weekly timer overhead
     - Negligible
     - None
   * - VM boot time impact
     - None
     - None
   * - Host disk savings over 6 months
     - 10-40 GB typical
     - 0 GB (only grows)


Related pages
-------------

- :doc:`/features/trim-discard` -- configuration guide
- :doc:`vdi-vs-vmdk` -- format comparison
- :doc:`/features/vdi-conversion` -- conversion trigger
