Migration Guide
===============

This guide covers how to migrate existing VirtualBox VMs and Vagrant boxes to
use the VDI format with TRIM/discard support.

Using the convert_vmdk_to_vdi.py Script
----------------------------------------

The project includes a ``convert_vmdk_to_vdi.py`` script in the repository
root that automates the VMDK to VDI conversion for existing VMs.

.. code-block:: bash

   # Convert a specific VM's disk
   python convert_vmdk_to_vdi.py --vm-name "my-vagrant-vm"

   # Convert with verbose output
   python convert_vmdk_to_vdi.py --vm-name "my-vagrant-vm" --verbose

The script performs the following steps:

1. Locates the VM's VMDK disk file.
2. Clones the VMDK to a new VDI file using ``VBoxManage clonemedium``.
3. Detaches the old VMDK from the VM's SATA controller.
4. Attaches the new VDI in its place.
5. Enables ``discard`` and ``nonrotational`` on the SATA port.
6. Optionally deletes the original VMDK file.

.. note::

   The VM must be powered off before running the conversion. The script will
   refuse to operate on a running VM.

Manual VBoxManage Conversion
----------------------------

If you prefer to run the conversion manually, or need to convert a disk that
is not attached to a VM, use the following ``VBoxManage`` commands.

Step 1: Identify the VMDK Path
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # List all VMs and find yours
   VBoxManage list vms

   # Show VM details including disk paths
   VBoxManage showvminfo "your-vm-name" --machinereadable | grep -i vmdk

Step 2: Clone VMDK to VDI
^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Clone the disk (this creates a new file, the original is not modified)
   VBoxManage clonemedium disk /path/to/disk.vmdk /path/to/disk.vdi --format VDI

   # Example with typical Vagrant VM path (Linux/macOS host)
   VBoxManage clonemedium disk \
     ~/VirtualBox\ VMs/my-vm/box-disk001.vmdk \
     ~/VirtualBox\ VMs/my-vm/box-disk001.vdi \
     --format VDI

   # Example with typical Vagrant VM path (Windows host)
   VBoxManage clonemedium disk ^
     "%USERPROFILE%\VirtualBox VMs\my-vm\box-disk001.vmdk" ^
     "%USERPROFILE%\VirtualBox VMs\my-vm\box-disk001.vdi" ^
     --format VDI

Step 3: Swap the Disks
^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Detach the old VMDK (port 0, device 0 is typical for the primary disk)
   VBoxManage storageattach "your-vm-name" \
     --storagectl "SATA Controller" \
     --port 0 --device 0 --medium none

   # Attach the new VDI with discard enabled
   VBoxManage storageattach "your-vm-name" \
     --storagectl "SATA Controller" \
     --port 0 --device 0 --type hdd \
     --medium /path/to/disk.vdi \
     --nonrotational on --discard on

Step 4: Clean Up
^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Remove the old VMDK from VirtualBox's media registry
   VBoxManage closemedium disk /path/to/disk.vmdk

   # Delete the VMDK file from disk (only after verifying the VDI works)
   rm /path/to/disk.vmdk       # Linux/macOS
   del /path/to/disk.vmdk      :: Windows

Step 5: Verify
^^^^^^^^^^^^^^

.. code-block:: bash

   # Start the VM
   VBoxManage startvm "your-vm-name" --type headless

   # Or via Vagrant
   vagrant up

   # Inside the VM, verify TRIM works
   sudo fstrim -av

Enabling fstrim on Existing VMs
---------------------------------

If your existing Rocky Linux or Ubuntu VM already has a VDI disk but does not
have ``fstrim`` configured, enable it with these steps.

Rocky Linux / RHEL / CentOS
^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Enable the weekly fstrim timer
   sudo systemctl enable --now fstrim.timer

   # Verify it is active
   sudo systemctl status fstrim.timer

   # Run an immediate trim
   sudo fstrim -av

Ubuntu / Debian
^^^^^^^^^^^^^^^

.. code-block:: bash

   # fstrim.timer is usually installed but may not be enabled
   sudo systemctl enable --now fstrim.timer

   # Verify
   sudo systemctl status fstrim.timer

   # Run an immediate trim
   sudo fstrim -av

Enabling discard/nonrotational on Existing VMs
-------------------------------------------------

If you have an existing VDI disk but the SATA controller flags are not set,
you can add them without recreating the VM.

.. code-block:: bash

   # Power off the VM first
   vagrant halt
   # or
   VBoxManage controlvm "your-vm-name" poweroff

   # Find the storage controller name
   VBoxManage showvminfo "your-vm-name" --machinereadable | grep storagecontrollername

   # Enable discard and nonrotational on port 0 (primary disk)
   VBoxManage storageattach "your-vm-name" \
     --storagectl "SATA Controller" \
     --port 0 --device 0 --type hdd \
     --medium /path/to/disk.vdi \
     --nonrotational on --discard on

   # Start the VM again
   vagrant up

.. note::

   The storage controller name may differ. Common names include
   ``SATA Controller``, ``SATA``, ``SATAController``, or ``IDE Controller``.
   Use the ``showvminfo`` command above to find the exact name for your VM.

Compacting Existing VDI Disks
-----------------------------

If you have a VDI disk that has grown over time, you can reclaim space by
zeroing free blocks inside the guest and then compacting the VDI on the host.

Step 1: Zero Free Space (Inside the VM)
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Option A: Use fstrim (preferred, requires discard flag set)
   sudo fstrim -av

   # Option B: Zero-fill free space manually (if discard is not set)
   sudo dd if=/dev/zero of=/tmp/zeros bs=1M status=progress || true
   sudo rm -f /tmp/zeros
   sync

Step 2: Compact the VDI (On the Host)
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Power off the VM first
   vagrant halt

   # Compact the VDI
   VBoxManage modifymedium disk /path/to/disk.vdi --compact

   # Example (Windows)
   VBoxManage modifymedium disk "%USERPROFILE%\VirtualBox VMs\my-vm\box-disk001.vdi" --compact

This can significantly reduce the VDI file size. For example, a VDI that has
grown to 15 GB but only contains 2 GB of actual data may shrink back to ~2.5
GB after zeroing and compacting.

Migrating from bento/rockylinux-9 Cloud Box
--------------------------------------------

If you are currently using the official ``bento/rockylinux-9`` box from
Vagrant Cloud and want to switch to our custom box, follow these steps.

Step 1: Export Important Data
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Before destroying the old VM, save any data you need:

.. code-block:: bash

   # SSH into the old VM and back up your data
   vagrant ssh
   # Inside the VM:
   tar czf /vagrant/my-backup.tar.gz ~/important-files /etc/my-configs
   exit

Step 2: Add the Custom Box
^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Add the custom box
   vagrant box add custom-rocky9 /path/to/custom-rockylinux-9-x86_64.box

Step 3: Update the Vagrantfile
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: ruby

   Vagrant.configure("2") do |config|
     # Change from:
     # config.vm.box = "bento/rockylinux-9"

     # To:
     config.vm.box = "custom-rocky9"

     # The rest of your Vagrantfile configuration remains the same
   end

Step 4: Recreate the VM
^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Destroy the old VM
   vagrant destroy -f

   # Bring up the new one
   vagrant up

   # Restore your data if needed
   vagrant ssh
   # Inside the VM:
   tar xzf /vagrant/my-backup.tar.gz -C /
   exit

Key Differences to Be Aware Of
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

When migrating from the official Bento box to our custom box, note these
differences:

.. list-table::
   :header-rows: 1
   :widths: 30 35 35

   * - Feature
     - bento/rockylinux-9
     - Custom Box
   * - Package group
     - server-product-environment
     - minimal-environment
   * - Installed packages
     - ~1200
     - ~300
   * - Filesystem
     - XFS
     - ext4
   * - Disk format
     - VMDK
     - VDI (converted on first boot)
   * - TRIM support
     - No
     - Yes (automatic)
   * - SELinux
     - Enforcing
     - Permissive
   * - Firewall
     - Enabled
     - Disabled
   * - CLI tools
     - Basic
     - bat, btop, ncdu, fzf, htop, eza, termshark
   * - Box size
     - ~2.5 GB
     - 447 MB (Rocky 9.8)

Some packages available in the server environment may not be present in the
minimal environment. If your workflow depends on specific packages, install
them after provisioning:

.. code-block:: bash

   sudo dnf install -y <package-name>
