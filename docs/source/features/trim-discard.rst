TRIM and Discard Support
========================

This project configures end-to-end TRIM support so that when files are deleted inside the
guest VM, the VDI file on the host shrinks automatically.


What is TRIM?
-------------

TRIM is a command that tells a storage device which data blocks are no longer in use. On
physical SSDs, TRIM allows the drive controller to erase unused blocks proactively, improving
write performance. In virtual machines, TRIM tells the hypervisor to release the corresponding
space in the virtual disk file.

Without TRIM, a 64 GB virtual disk file will grow toward 64 GB over time as blocks are
written, even if files are later deleted. The hypervisor has no way to know which blocks are
free. With TRIM, the virtual disk file stays close to the actual used space.


Three-layer TRIM stack
----------------------

TRIM must be configured at three layers:

.. code-block:: text

   Layer 1: Guest filesystem
   +-- fstrim.timer (systemd timer, runs weekly)
   +-- Sends TRIM/UNMAP commands to the block device
            |
            v
   Layer 2: VirtualBox storage controller
   +-- --discard on (pass TRIM from guest to host)
   +-- --nonrotational on (tell guest this is SSD)
            |
            v
   Layer 3: Host filesystem
   +-- VDI file shrinks as blocks are released


Layer 1: Guest -- fstrim.timer
------------------------------

The ``cleanup_dnf.sh`` script enables the systemd timer:

.. code-block:: bash

   systemctl enable fstrim.timer

This timer runs ``fstrim`` on all mounted filesystems once a week. You can also run it
manually:

.. code-block:: bash

   sudo fstrim -v /

Expected output:

.. code-block:: text

   /: 50.2 GiB (53912223744 bytes) trimmed

The number reported is the amount of space freed. On a fresh VM, this will be close to
(disk size minus used space).


Layer 2: VirtualBox -- discard and nonrotational
-------------------------------------------------

The VDI conversion trigger (see :doc:`vdi-conversion`) sets two flags when attaching the disk:

.. code-block:: ruby

   system("VBoxManage", "storageattach", vm_id,
     "--storagectl", controller, "--port", "0", "--device", "0",
     "--discard", "on", "--nonrotational", "on")

**--discard on**

Enables VirtualBox to process TRIM commands from the guest. When the guest sends an UNMAP
command (the SCSI equivalent of TRIM), VirtualBox marks the corresponding blocks in the VDI
file as free. On VDI format, these blocks are actually released back to the host filesystem.

.. warning::

   The ``--discard`` flag only works with **VDI** format. VMDK does not support discard in
   VirtualBox. This is the primary reason for the VMDK-to-VDI conversion.

**--nonrotational on**

Tells the guest OS that the underlying storage is non-rotational (SSD-like). This has two
effects:

1. The Linux kernel uses the ``none`` or ``mq-deadline`` I/O scheduler instead of ``bfq`` or
   ``cfq``, which is more efficient for non-rotational media.
2. The kernel enables TRIM-related optimizations.

You can verify this inside the guest:

.. code-block:: bash

   cat /sys/block/vda/queue/rotational
   # Should output: 0

   cat /sys/block/vda/queue/scheduler
   # Should output: [none] or [mq-deadline]


Layer 3: Host -- VDI file behavior
-----------------------------------

When all three layers are configured:

1. The guest runs ``fstrim /`` (either manually or via the weekly timer).
2. The kernel sends UNMAP commands to the VirtIO block device.
3. VirtualBox receives the UNMAP and marks the blocks in the VDI as free.
4. The VDI file shrinks (or at least does not grow for those blocks).

You can observe this on the host:

.. code-block:: bash

   # Check VDI file size on host (Windows)
   dir "C:\Users\<user>\VirtualBox VMs\<vm_name>\*.vdi"

   # Check VDI file size on host (Linux/Mac)
   ls -lh ~/VirtualBox\ VMs/<vm_name>/*.vdi


Why not mount with discard option?
-----------------------------------

Some guides suggest mounting filesystems with the ``discard`` mount option in ``/etc/fstab``.
This sends TRIM commands inline with every delete operation. We do **not** use this approach
because:

1. **Performance impact**: inline TRIM adds latency to every file deletion.
2. **fstrim.timer is sufficient**: batching TRIM operations weekly has negligible impact on
   disk growth and avoids the performance penalty.
3. **Compatibility**: ``fstrim.timer`` works with all filesystem types and storage controllers.

The ``fstrim.timer`` approach is recommended by Red Hat, SUSE, and the VirtualBox documentation.


Verifying TRIM works
---------------------

Complete verification procedure:

.. code-block:: bash

   # 1. Check fstrim.timer is active
   sudo systemctl status fstrim.timer

   # 2. Check VDI size on host before (note the file size)

   # 3. Create a large file in the guest
   dd if=/dev/zero of=/tmp/bigfile bs=1M count=1024

   # 4. Delete the file
   rm /tmp/bigfile

   # 5. Run fstrim
   sudo fstrim -v /

   # 6. Check VDI size on host after (should be close to before size)

.. note::

   The VDI file size may not decrease immediately on all host filesystems. NTFS (Windows) and
   ext4 (Linux) handle this well. The key indicator is that the VDI does not permanently grow
   by 1 GB after the test.


Related pages
-------------

- :doc:`vdi-conversion` -- how the VDI disk is created
- :doc:`/background/trim-how-it-works` -- deep dive into the TRIM protocol
- :doc:`/background/vdi-vs-vmdk` -- why VDI is needed for discard
