ext4 vs XFS for Virtual Disks
=============================

This page provides a detailed comparison of ext4 and XFS as they relate to virtual disk
images in VirtualBox.


Overview
--------

Both ext4 and XFS are mature, production-grade Linux filesystems. RHEL 7+ (and Rocky Linux)
default to XFS, while ext4 remains the default on Debian/Ubuntu and many other distributions.

For virtual disks, the key differentiator is **shrink support**: ext4 can be shrunk, XFS
cannot.


Detailed comparison
-------------------

.. list-table::
   :header-rows: 1
   :widths: 25 37 38

   * - Feature
     - ext4
     - XFS
   * - Default on RHEL/Rocky
     - No (must override in kickstart)
     - Yes
   * - Shrink (offline)
     - ``resize2fs`` supports shrink
     - Not supported (never will be)
   * - Grow (online)
     - ``resize2fs`` supports grow
     - ``xfs_growfs`` supports grow
   * - TRIM/discard
     - Full support (``fstrim``, ``discard`` mount)
     - Full support (``fstrim``, ``discard`` mount)
   * - Maximum filesystem size
     - 1 EB (theoretical)
     - 8 EB (theoretical)
   * - Maximum file size
     - 16 TB
     - 8 EB
   * - Journal
     - Metadata journaling
     - Metadata journaling + delayed allocation
   * - ``fsck`` time
     - Moderate (depends on inode count)
     - Fast (``xfs_repair``)
   * - Fragmentation
     - Moderate (has ``e4defrag``)
     - Low (allocator is fragmentation-resistant)
   * - Small file performance
     - Good (inline data for tiny files)
     - Good
   * - Large file performance
     - Good
     - Excellent (extent-based, optimized for large I/O)
   * - Metadata performance
     - Good
     - Excellent (B+ tree directories)
   * - Recovery tools
     - ``e2fsck``, ``debugfs``, ``extundelete``
     - ``xfs_repair``, ``xfs_metadump``
   * - Disk zeroing behavior
     - Zeros compress well for box packaging
     - Zeros compress well for box packaging
   * - VBoxManage compact
     - Works as expected
     - Works, but XFS metadata scatter may reduce effectiveness


Why shrink matters for virtual disks
--------------------------------------

Consider this scenario:

1. You build a VM with a 64 GB virtual disk.
2. Over time, the guest uses 30 GB.
3. You clean up and now only use 5 GB.
4. You want to export or share the VM.

With **ext4**:

.. code-block:: bash

   # Inside the guest
   sudo fstrim /

   # On the host
   VBoxManage modifymedium --compact disk.vdi
   # VDI shrinks to ~5 GB

   # Or for extreme shrink: resize the filesystem and partition
   # (requires offline operation)

With **XFS**:

.. code-block:: bash

   # Inside the guest
   sudo fstrim /

   # On the host
   VBoxManage modifymedium --compact disk.vdi
   # VDI shrinks, but XFS metadata may keep it larger than ext4

   # Cannot resize the filesystem smaller -- XFS does not support shrink
   # Only option: copy data to a new, smaller disk

The inability to shrink XFS means you can never reduce the virtual disk size below the
high-water mark of XFS usage.


XFS metadata scatter
--------------------

XFS allocates metadata (inodes, B+ tree nodes, allocation group headers) across the entire
disk surface. Even on an empty XFS filesystem, metadata is distributed across all allocation
groups (typically 4-16 groups depending on disk size).

This means:

- An "empty" XFS filesystem still has non-zero blocks spread across the disk.
- ``VBoxManage compact`` or TRIM can free the data blocks but not the metadata blocks.
- The VDI file may be slightly larger than an equivalent ext4 VDI after compaction.

For a 64 GB disk, the difference is typically 50-200 MB -- not huge, but it adds up across
many VMs.


When XFS is better
------------------

XFS excels in production scenarios with:

- Very large files (database tablespaces, video files)
- High-throughput sequential I/O
- Many concurrent writers
- Large filesystem sizes (petabytes)

None of these apply to a 64 GB lab VM. The workloads in a lab VM (editing config files,
running Ansible, building containers) are metadata-heavy and involve many small files -- a
pattern where ext4 and XFS perform similarly.


Our choice
----------

We use ext4 because:

1. **Shrink support**: the most important feature for virtual disk management
2. **Simpler recovery**: ``e2fsck`` is well-understood and widely documented
3. **Better compact behavior**: slightly smaller VDI files after compaction
4. **No downside for lab workloads**: ext4 handles our workload profile just as well as XFS


Related pages
-------------

- :doc:`/features/ext4-filesystem` -- how ext4 is configured in this project
- :doc:`/templates/kickstart` -- kickstart partitioning details
