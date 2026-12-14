VDI Conversion
==============

Every box contains a VMDK disk. ``VBoxManage export``, which Packer uses to create the box,
always writes VMDK, and VirtualBox's OVF importer accepts only VMDK and RAW disks -- an OVF
that references a VDI fails to import with ``Unsupported format for virtual disk image``.
A box therefore cannot carry a VDI. Instead, the Linux boxes convert the VMDK to VDI on the
first ``vagrant up`` using a Vagrant trigger embedded in the box.

.. note::

   The Windows boxes use ``vagrantfile-windows.template``, which has no conversion trigger;
   their disk stays VMDK on a SATA controller.


Why convert to VDI?
-------------------

VDI (Virtual Disk Image) is VirtualBox's native format. It offers two advantages over VMDK
for VirtualBox users:

1. **Compact operation**: ``VBoxManage modifymedium --compact`` can reclaim unused space from
   a VDI file. VMDK does not support this operation in VirtualBox.
2. **Discard support**: VDI supports the ``--discard on`` flag on ``storageattach``, which
   automatically releases host disk space when the guest deletes files (requires TRIM
   support in the guest). VMDK does not.

See :doc:`/background/vdi-vs-vmdk` for the full technical comparison and
:doc:`/background/ovf-format` for why the box must contain a VMDK in the first place.


The conversion trigger
----------------------

The trigger is defined in ``vagrantfile-linux-virtualbox.template`` and embedded inside every
``.box`` file:

.. literalinclude:: ../../../packer_templates/vagrantfile-linux-virtualbox.template
   :language: ruby
   :caption: vagrantfile-linux-virtualbox.template

The trigger fires ``after :up`` and ``after :reload``.


Step-by-step flow
-----------------

**First boot (VMDK present):**

1. ``vagrant up`` boots the VM from the VMDK inside the box.
2. After the VM is running, the trigger fires.
3. The trigger calls ``VBoxManage showvminfo`` to find the disk path.
4. It detects the ``.vmdk`` extension.
5. It shuts down the VM with ``VBoxManage controlvm poweroff``.
6. It waits 3 seconds for the VM to fully stop.
7. It clones the VMDK to VDI: ``VBoxManage clonemedium disk <vmdk> <vdi> --format VDI``.
8. It detaches the old VMDK: ``VBoxManage storageattach --medium none``.
9. It closes the VMDK from the VirtualBox media registry: ``VBoxManage closemedium``.
10. It attaches the new VDI with discard enabled:
    ``VBoxManage storageattach --medium <vdi> --discard on --nonrotational on``.
11. It deletes the old VMDK file.
12. It starts the VM headless: ``VBoxManage startvm --type headless``.
13. It sleeps 10 seconds for SSH to come back.

**Subsequent boots (VDI already present):**

1. ``vagrant up`` boots the VM from the VDI.
2. The trigger fires and detects the ``.vdi`` extension.
3. It only ensures ``--discard on --nonrotational on`` are set (idempotent).
4. No shutdown, no conversion, no restart.


The ``--discard`` and ``--nonrotational`` flags
-----------------------------------------------

These flags are set on the VirtualBox storage attachment:

- ``--discard on``: tells VirtualBox to pass TRIM/UNMAP commands from the guest to the host
  disk. When the guest runs ``fstrim`` or deletes files, VirtualBox releases the corresponding
  space in the VDI file.

- ``--nonrotational on``: tells the guest OS that the disk is an SSD (non-rotational media).
  This causes the kernel to use SSD-optimized I/O scheduling and enables automatic TRIM via
  ``fstrim.timer``.

Together with ``fstrim.timer`` in the guest (enabled by ``cleanup_dnf.sh``), this means the
VDI file on the host stays as small as possible over time.

See :doc:`/features/trim-discard` for more details on TRIM support.


Error handling
--------------

The trigger uses ``trigger.on_error = :continue``, which means:

- If any VBoxManage command fails, the trigger logs the error and continues.
- The VM will still be usable, just with a VMDK instead of VDI.
- On the next ``vagrant up`` or ``vagrant reload``, the trigger will try again.

Common failure scenarios:

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Scenario
     - Outcome
   * - ``clonemedium`` fails (disk space)
     - VMDK stays attached, VM works normally
   * - ``closemedium`` fails (medium locked)
     - Old VMDK remains registered but detached
   * - VM ID is nil (not yet created)
     - Trigger exits early with ``next``
   * - No VMDK or VDI found
     - Trigger exits early with ``next``


Manual conversion
-----------------

If the trigger fails and you want to convert manually:

.. code-block:: bash

   # Find the VM ID
   VBoxManage list vms

   # Find the disk path
   VBoxManage showvminfo "VM_NAME" --machinereadable | grep "vmdk\|vdi"

   # Power off the VM
   VBoxManage controlvm "VM_NAME" poweroff

   # Clone VMDK to VDI
   VBoxManage clonemedium disk /path/to/disk.vmdk /path/to/disk.vdi --format VDI

   # Detach old disk
   VBoxManage storageattach "VM_NAME" --storagectl "VirtIO Controller" --port 0 --device 0 --medium none

   # Close old medium
   VBoxManage closemedium disk /path/to/disk.vmdk

   # Attach new VDI
   VBoxManage storageattach "VM_NAME" --storagectl "VirtIO Controller" --port 0 --device 0 \
     --type hdd --medium /path/to/disk.vdi --discard on --nonrotational on

   # Start VM
   VBoxManage startvm "VM_NAME" --type headless


Verifying the conversion
------------------------

After the first ``vagrant up``, verify the conversion worked:

.. code-block:: bash

   # Check that VDI is attached
   VBoxManage showvminfo "VM_NAME" --machinereadable | grep -i "\.vdi"

   # Check discard is enabled
   VBoxManage showvminfo "VM_NAME" --machinereadable | grep -i discard

   # Inside the VM, check that TRIM works
   vagrant ssh -c "sudo fstrim -v /"
