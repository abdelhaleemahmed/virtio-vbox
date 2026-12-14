Convert Script Reference
========================

API reference for ``convert_vmdk_to_vdi.py``, a standalone Python script that converts
VMDK virtual disks to VDI format and enables discard (TRIM) support on existing VirtualBox
VMs. This is the batch/standalone counterpart to the per-VM Vagrant trigger described in
:doc:`/features/vdi-conversion`.

The script lives at the repository root: ``convert_vmdk_to_vdi.py``.


What it does
------------

- Finds all VMDK disks attached to a VirtualBox VM.
- Clones each VMDK to VDI format using ``VBoxManage clonemedium``.
- Detaches the old VMDK and attaches the new VDI with ``--discard on --nonrotational on``.
- Deletes the old VMDK file (optional).
- Can also compact existing VDI disks and swap disks between VMs.


CLI Arguments
-------------

.. code-block:: text

   usage: convert_vmdk_to_vdi.py [vm_name] [options]

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Argument / Flag
     - Description
   * - ``vm_name``
     - Name of the VirtualBox VM to convert (positional argument).
   * - ``--target-dir``
     - Directory where the new VDI file is written. Defaults to the same directory as the
       original VMDK.
   * - ``--compact``
     - Compact the VDI after conversion to reclaim unused space.
   * - ``--delete-old``
     - Delete the original VMDK file after successful conversion.
   * - ``--list``
     - List all registered VirtualBox VMs and exit (no conversion).
   * - ``--dry-run``
     - Show what would be done without executing any VBoxManage commands.
   * - ``--compact-only``
     - Compact an existing VDI disk without performing any conversion. The VM must already
       have a VDI attached.
   * - ``--swap-disk``
     - Swap the disk of a VM with a VDI from another location. Provide the path to the
       replacement VDI as the value.


Functions
---------

find_vboxmanage()
^^^^^^^^^^^^^^^^^

Locates the ``VBoxManage`` executable on the system. Searches standard installation paths
on Windows (``Program Files\Oracle\VirtualBox``), macOS (``/usr/local/bin``), and Linux
(``/usr/bin``). Returns the full path to the executable or raises an error if not found.

run_vbox(\*args)
^^^^^^^^^^^^^^^^

Runs a ``VBoxManage`` command with the given arguments. Wraps ``subprocess.run`` with error
handling and returns the captured stdout. All other functions use this to interact with
VirtualBox.

get_vm_state(vm_name)
^^^^^^^^^^^^^^^^^^^^^

Returns the current state of a VM (``running``, ``poweroff``, ``saved``, etc.) by parsing
the output of ``VBoxManage showvminfo --machinereadable``.

get_vm_disk_info(vm_name)
^^^^^^^^^^^^^^^^^^^^^^^^^

Returns information about all disks attached to a VM, including the storage controller name,
port, device number, file path, and format (VMDK or VDI). Parses ``VBoxManage showvminfo
--machinereadable`` output.

list_vms()
^^^^^^^^^^

Lists all VirtualBox VMs registered on the system. Calls ``VBoxManage list vms`` and prints
each VM name and UUID.

convert_vm(vm_name, target_dir, compact, delete_old, dry_run)
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

The main conversion function. For each VMDK disk attached to the VM:

1. Powers off the VM if it is running.
2. Clones the VMDK to VDI using ``VBoxManage clonemedium disk``.
3. Detaches the old VMDK from the storage controller.
4. Closes the VMDK from the media registry.
5. Attaches the new VDI with ``--discard on --nonrotational on``.
6. Optionally compacts the VDI (``--compact``).
7. Optionally deletes the old VMDK file (``--delete-old``).

compact_vdi(vm_name, dry_run)
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Compacts all VDI disks attached to a VM using ``VBoxManage modifymedium --compact``. The VM
must be powered off. This reclaims host disk space that was allocated but is no longer used
by the guest filesystem.

swap_vm_disk(vm_name, new_vdi_path, dry_run)
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Replaces the current disk of a VM with a different VDI file. Detaches the old disk, closes
it from the media registry, and attaches the new VDI with ``--discard on --nonrotational on``.
Useful for replacing a disk with a pre-compacted or pre-converted copy.


Usage Examples
--------------

List all VMs
^^^^^^^^^^^^

.. code-block:: bash

   python convert_vmdk_to_vdi.py --list

Convert a single VM
^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   python convert_vmdk_to_vdi.py "rocky9-lab" --delete-old

Convert and compact
^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   python convert_vmdk_to_vdi.py "rocky9-lab" --compact --delete-old

Dry run (preview only)
^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   python convert_vmdk_to_vdi.py "rocky9-lab" --dry-run

Convert to a different directory
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   python convert_vmdk_to_vdi.py "rocky9-lab" --target-dir D:\VMs\vdi-disks

Compact an existing VDI
^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   python convert_vmdk_to_vdi.py "rocky9-lab" --compact-only

Swap a VM disk
^^^^^^^^^^^^^^

.. code-block:: bash

   python convert_vmdk_to_vdi.py "rocky9-lab" --swap-disk D:\VMs\backup\rocky9.vdi


Related pages
-------------

- :doc:`/features/vdi-conversion` -- how the automatic Vagrant trigger works
- :doc:`/background/vdi-vs-vmdk` -- why VDI is preferred over VMDK
- :doc:`/features/trim-discard` -- TRIM/discard support details
- :doc:`build-commands` -- VBoxManage debugging commands
