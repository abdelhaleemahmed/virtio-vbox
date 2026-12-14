Benchmarks
==========

.. note::

   The figures in this section are **estimated** based on observed behavior
   during development and testing. Your results may vary depending on host
   hardware, VirtualBox version, host filesystem, and workload patterns.
   These numbers are intended to illustrate relative differences, not serve
   as precise measurements.

Box Size Comparison
-------------------

.. list-table::
   :header-rows: 1
   :widths: 40 30 30

   * - Metric
     - Default Bento (server)
     - Our Custom (minimal)
   * - Package group
     - ``server-product-environment``
     - ``minimal-environment``
   * - Installed packages
     - ~1200
     - ~300
   * - Filesystem
     - XFS
     - ext4
   * - Box file size (``.box``)
     - ~2.5 GB
     - 447 MB (Rocky 9.8 box, v1.0.0)
   * - Disk image size (uncompressed)
     - ~4.5 GB
     - ~1.2 GB

The roughly 6x reduction in box file size comes from three factors: fewer
installed packages, better compaction with ext4, and aggressive cleanup and
zeroing of free space during the build.

Disk Growth Over Time
---------------------

One of the primary motivations for the VDI + TRIM configuration is controlling
disk image growth on the host filesystem. Virtual disks grow as the guest
writes data but do not automatically shrink when data is deleted.

.. list-table::
   :header-rows: 1
   :widths: 40 30 30

   * - Scenario
     - VMDK (no TRIM)
     - VDI (with TRIM)
   * - Initial disk image size
     - ~1.2 GB
     - ~1.2 GB
   * - After 1 month of lab use
     - ~5-8 GB
     - ~1.5-2 GB
   * - After 6 months of lab use
     - ~15-30 GB
     - ~2-3 GB
   * - After ``dnf update`` + cleanup
     - Grows ~500 MB (permanent)
     - Grows ~200 MB, then shrinks with fstrim
   * - After installing/removing a 1 GB package
     - Grows ~1 GB (permanent)
     - Returns to near original after fstrim

With VMDK and no TRIM, every write operation permanently increases the disk
image size on the host, even if the data is later deleted inside the guest.
Over months of use -- installing packages, running builds, downloading files,
updating the system -- the disk image grows monotonically.

With VDI and TRIM, running ``fstrim -av`` (or relying on the weekly
``fstrim.timer``) releases freed blocks back to the host, keeping the disk
image close to the actual data usage inside the guest.

Boot Time Comparison
--------------------

.. list-table::
   :header-rows: 1
   :widths: 40 30 30

   * - Event
     - Standard Box
     - Our Custom Box
   * - First ``vagrant up`` (with VDI conversion)
     - N/A
     - ~60-90 seconds
   * - First ``vagrant up`` (without conversion)
     - ~30-40 seconds
     - N/A
   * - Subsequent ``vagrant up`` (from halt)
     - ~20-25 seconds
     - ~20-25 seconds
   * - ``vagrant halt``
     - ~5-10 seconds
     - ~5-10 seconds
   * - ``vagrant suspend`` / ``vagrant resume``
     - ~3-5 seconds
     - ~3-5 seconds

The first ``vagrant up`` with our custom box takes longer because the VMDK to
VDI conversion trigger runs before the VM boots. This is a one-time operation.
All subsequent boots are comparable to any other Vagrant box.

Filesystem Compaction
---------------------

Compaction refers to how well the virtual disk image compresses when free
space inside the guest is zeroed and the image is packed. This affects both
the ``.box`` file size and the on-disk size after ``VBoxManage modifymedium
--compact``.

.. list-table::
   :header-rows: 1
   :widths: 40 30 30

   * - Metric
     - XFS
     - ext4
   * - Free space after minimal install
     - ~58.5 GB (of 64 GB)
     - ~58.8 GB (of 64 GB)
   * - Zeroed blocks after ``dd if=/dev/zero``
     - ~95% of free space
     - ~99% of free space
   * - Compressed image size (box file)
     - ~700 MB
     - ~426 MB
   * - Compaction ratio (compact vs. used data)
     - ~1.3x
     - ~1.0x
   * - ``VBoxManage compact`` effectiveness
     - N/A (VMDK)
     - Reclaims ~95% of fstrimmed space

ext4 produces a notably smaller compressed image because it zeroes freed
blocks more completely than XFS. This difference compounds over the lifecycle
of the VM: ext4 + VDI + fstrim consistently keeps the host-side disk image
close to the actual guest data usage.

Memory Usage
------------

.. list-table::
   :header-rows: 1
   :widths: 40 30 30

   * - Metric
     - Default Bento (server)
     - Our Custom (minimal)
   * - RAM after boot (idle)
     - ~350-450 MB
     - ~180-250 MB
   * - Running services after boot
     - ~80-100
     - ~40-50
   * - Minimum recommended RAM
     - 2 GB
     - 1 GB (2 GB allocated)

The minimal package set results in fewer background services running after
boot, leading to lower baseline memory consumption. This leaves more RAM
available for the workloads you actually care about.

I/O Performance (VirtIO vs. Emulated)
--------------------------------------

.. list-table::
   :header-rows: 1
   :widths: 40 30 30

   * - Metric
     - Emulated (IDE/SATA + E1000)
     - VirtIO (disk + net)
   * - Sequential read (dd)
     - ~200-300 MB/s
     - ~400-600 MB/s
   * - Sequential write (dd)
     - ~150-250 MB/s
     - ~300-500 MB/s
   * - Network throughput (iperf3)
     - ~800 Mbps
     - ~2-5 Gbps
   * - CPU overhead for I/O
     - Higher (hardware emulation)
     - Lower (paravirtualized)

VirtIO controllers bypass the overhead of emulating real hardware, resulting
in significantly better I/O throughput and lower CPU usage during disk and
network operations. Our boxes use VirtIO for both disk and network by default.
