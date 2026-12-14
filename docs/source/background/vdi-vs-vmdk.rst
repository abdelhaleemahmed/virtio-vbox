VDI vs VMDK
===========

This page compares VDI and VMDK disk formats for VirtualBox and explains why this project
converts from VMDK to VDI.


Format overview
---------------

.. list-table::
   :header-rows: 1
   :widths: 20 40 40

   * - Property
     - VDI (Virtual Disk Image)
     - VMDK (Virtual Machine Disk)
   * - Origin
     - VirtualBox (Oracle/InnoTek)
     - VMware
   * - Specification
     - VirtualBox internal format
     - Open format (part of OVF/OVA standard)
   * - Used by
     - VirtualBox only
     - VMware, VirtualBox, QEMU, others
   * - Thin provisioning
     - Yes (dynamic allocation)
     - Yes (dynamic/split modes)
   * - Compact/shrink
     - ``VBoxManage modifymedium --compact``
     - Not supported in VirtualBox
   * - Discard (TRIM)
     - ``--discard on`` on storageattach
     - Not supported in VirtualBox
   * - Snapshot support
     - Yes
     - Yes
   * - Maximum size
     - 2 TB (dynamic), larger with fixed
     - 2 TB per extent, 256 TB total
   * - Portability
     - VirtualBox only
     - Cross-hypervisor


Why VDI wins for VirtualBox
---------------------------

For VirtualBox-only workflows, VDI has two critical advantages:

**1. Compact operation**

.. code-block:: bash

   VBoxManage modifymedium disk /path/to/disk.vdi --compact

This scans the VDI for zero-filled blocks and releases them, shrinking the file on the host.
After running ``fstrim`` inside the guest (which zeros freed blocks), compact reclaims that
space permanently.

VMDK in VirtualBox does not support this operation. The only way to shrink a VMDK is to
clone it to a new file:

.. code-block:: bash

   VBoxManage clonemedium disk old.vmdk new.vmdk

This creates a new file without the unused blocks, but requires double the disk space during
the operation.

**2. Discard (TRIM passthrough)**

.. code-block:: bash

   VBoxManage storageattach "VM" --storagectl "VirtIO" \
     --port 0 --device 0 --discard on --nonrotational on

The ``--discard on`` flag tells VirtualBox to honor TRIM/UNMAP commands from the guest and
automatically release the corresponding space in the VDI. This means the VDI file shrinks
in real time as the guest deletes files (after ``fstrim`` runs).

VMDK does not support ``--discard`` in VirtualBox. TRIM commands from the guest are silently
ignored.


Why Packer uses VMDK
---------------------

Despite VDI's advantages, the box must contain a VMDK: Packer's ``vagrant`` post-processor
exports the VM with ``VBoxManage export``, which always writes VMDK, and VirtualBox's OVF
importer accepts only VMDK and RAW disks, so a box with a VDI would fail to import. See
:doc:`ovf-format` for the technical details.

The solution is to ship the VMDK in the box and convert it to VDI on the first
``vagrant up`` using the embedded Vagrantfile trigger. See :doc:`/features/vdi-conversion`.


Performance comparison
----------------------

In normal I/O benchmarks, VDI and VMDK perform identically in VirtualBox. Both use the same
VirtualBox storage backend; the format only affects how data is mapped in the file.

The performance difference emerges over time:

- **VMDK**: the file grows monotonically. Even if you delete files inside the guest, the VMDK
  file never shrinks. After weeks of use, a 64 GB VMDK might consume 30 GB on the host even
  though the guest only uses 5 GB.
- **VDI with discard**: the file stays close to the guest's actual usage. The same workflow
  might result in a 6 GB VDI file.


Conversion overhead
-------------------

The VMDK-to-VDI conversion during first ``vagrant up`` takes:

- **Time**: 30-90 seconds depending on disk size and host storage speed
- **Space**: temporarily doubles disk usage (both VMDK and VDI exist during conversion)
- **Frequency**: once per VM lifetime (subsequent boots skip conversion)

This is a one-time cost that pays for itself through smaller disk footprint over the VM's
lifetime.


When to keep VMDK
------------------

Keep VMDK if you need to:

- Export the VM to VMware or another hypervisor
- Share the VM with users who do not use VirtualBox
- Use the OVF/OVA format for distribution

For VirtualBox-only lab environments, VDI is strictly better.


Related pages
-------------

- :doc:`/features/vdi-conversion` -- the conversion trigger
- :doc:`ovf-format` -- why OVF requires VMDK
- :doc:`/features/trim-discard` -- TRIM/discard support
