Updating Boxes
==============

How to check for updates, download new box versions, and rebuild VMs without losing
your work. This guide covers the full update lifecycle for our custom Bento boxes.

.. contents:: On this page
   :local:
   :depth: 2


Checking for Updates
--------------------

Check whether a newer version of your box is available.

Per-project check
^^^^^^^^^^^^^^^^^

From a directory containing a Vagrantfile:

.. code-block:: bash

   vagrant box outdated

Output when an update is available::

   Checking if box 'abdelhaleemahmed/rockylinux-9' version '1.0.0' is up to date...
   A newer version of the box 'abdelhaleemahmed/rockylinux-9' is available! Current: 1.0.0. Latest: 1.1.0

Output when already current::

   Checking if box 'abdelhaleemahmed/rockylinux-9' version '1.1.0' is up to date...
   Box 'abdelhaleemahmed/rockylinux-9' (v1.1.0) is running the latest version.

Global check
^^^^^^^^^^^^

Check all boxes at once with:

.. code-block:: bash

   vagrant box outdated --global


Listing Installed Boxes
-----------------------

View all box versions currently stored on your machine:

.. code-block:: bash

   vagrant box list

Example output::

   abdelhaleemahmed/rockylinux-9 (virtualbox, 1.0.0)
   abdelhaleemahmed/rockylinux-9 (virtualbox, 1.1.0)
   abdelhaleemahmed/ubuntu-26.04 (virtualbox, 1.0.0)

Multiple versions of the same box can coexist. Existing VMs continue to use the box
version they were created with.


Downloading a New Box Version
-----------------------------

Download the latest version without affecting running VMs:

.. code-block:: bash

   vagrant box update

This downloads the new ``.box`` file and registers it with Vagrant. You can also
target a specific box:

.. code-block:: bash

   vagrant box update --box abdelhaleemahmed/rockylinux-9

.. important::

   ``vagrant box update`` only downloads the new box image. It does **not** modify or
   rebuild any existing VMs. Your running and stopped VMs remain on the old version.


What Happens to Existing VMs
-----------------------------

Updating a box has **no effect** on existing VMs. Here is what each Vagrant command
does after a box update:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Command
     - Effect
   * - ``vagrant box update``
     - Downloads new box version. Existing VMs unchanged.
   * - ``vagrant up`` (existing VM)
     - Boots the existing VM. Still uses the old box version.
   * - ``vagrant halt``
     - Shuts down the VM. No box change.
   * - ``vagrant reload``
     - Reboots the VM. Still uses the old box version.
   * - ``vagrant provision``
     - Re-runs provisioners on the existing VM. No box change.
   * - ``vagrant destroy && vagrant up``
     - Destroys the VM and creates a new one from the **latest** box version.

The only way to use a new box version is to destroy the VM and recreate it.


Rebuilding a VM with the New Box
---------------------------------

To rebuild a VM using the latest box version:

.. code-block:: bash

   # Destroy the existing VM (data inside the VM is lost!)
   vagrant destroy -f

   # Create a new VM from the latest box version
   vagrant up

The first ``vagrant up`` after a box update triggers the VMDK-to-VDI conversion again.
This is automatic and adds approximately 60 seconds to the first boot.

For multi-VM Vagrantfiles, you can rebuild a specific VM:

.. code-block:: bash

   vagrant destroy web -f
   vagrant up web


VDI Conversion After Update
----------------------------

The VDI conversion trigger runs automatically on every first boot of a new VM. When
you destroy and recreate a VM after a box update:

1. Vagrant imports the new ``.box`` file (which contains a VMDK disk).
2. On the first ``vagrant up``, the Vagrant trigger converts VMDK to VDI.
3. Subsequent boots skip the conversion (VDI is already in place).

No manual intervention is required. The conversion is transparent.


Keeping Data When Updating
--------------------------

Since ``vagrant destroy`` deletes everything inside the VM, plan your data persistence
strategy before rebuilding.

Strategy 1: Provisioner Scripts
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Store all configuration in provisioner scripts (shell, Ansible, etc.) that run on
``vagrant up``. This is the recommended approach.

.. code-block:: ruby

   # Everything is reproducible through provisioning
   config.vm.provision "shell", path: "scripts/setup.sh"
   config.vm.provision "shell", path: "scripts/install-app.sh"
   config.vm.provision "shell", path: "scripts/seed-database.sh"

Strategy 2: Synced Folders
^^^^^^^^^^^^^^^^^^^^^^^^^^

Keep important files on the host using rsync synced folders. Files on the host survive
``vagrant destroy``.

.. code-block:: ruby

   config.vm.synced_folder "./data", "/home/vagrant/data", type: "rsync"
   config.vm.synced_folder "./config", "/etc/myapp", type: "rsync"

Strategy 3: Database Dumps
^^^^^^^^^^^^^^^^^^^^^^^^^^^

Before destroying, dump any databases to the host:

.. code-block:: bash

   # Dump database to the host before destroying
   vagrant ssh -c "pg_dump mydb > /tmp/mydb.sql"
   vagrant scp default:/tmp/mydb.sql ./backups/mydb.sql

   # Destroy and rebuild
   vagrant destroy -f
   vagrant up

   # Restore the database after rebuild
   vagrant scp ./backups/mydb.sql default:/tmp/mydb.sql
   vagrant ssh -c "psql mydb < /tmp/mydb.sql"

Strategy 4: Vagrant Snapshots
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Take a snapshot before the update cycle for a quick rollback option:

.. code-block:: bash

   # Save current state
   vagrant snapshot save before-update

   # If the rebuild goes wrong, restore
   vagrant snapshot restore before-update

.. note::

   Snapshots are tied to the VM, not the box. If you ``vagrant destroy``, snapshots
   are lost. Snapshots are best for short-term rollback, not long-term backup.


Versioning Scheme
-----------------

Our boxes follow `Semantic Versioning <https://semver.org/>`_:

**MAJOR.MINOR.PATCH**

.. list-table::
   :header-rows: 1
   :widths: 15 40 45

   * - Component
     - When Incremented
     - Example
   * - **MAJOR**
     - Breaking changes (new OS major version, partition layout change, firmware change)
     - 1.0.0 to 2.0.0
   * - **MINOR**
     - New features or significant updates (new CLI tools, Guest Additions update, kernel update)
     - 1.0.0 to 1.1.0
   * - **PATCH**
     - Bug fixes, security patches, minor package updates
     - 1.0.0 to 1.0.1

Examples:

- ``1.0.0`` -- Initial release of Rocky 9 box
- ``1.1.0`` -- Added new CLI tools, updated Guest Additions
- ``1.0.1`` -- Fixed shell alias issue, updated packages
- ``2.0.0`` -- Changed from BIOS to EFI firmware (breaking change)


Removing Old Box Versions
--------------------------

Old box versions consume disk space. Each box version is several hundred MB (Linux)
to several GB (Windows).

Remove all outdated versions (keeps the latest version of each box):

.. code-block:: bash

   vagrant box prune

Preview what would be removed without actually deleting:

.. code-block:: bash

   vagrant box prune --dry-run

Remove a specific version:

.. code-block:: bash

   vagrant box remove abdelhaleemahmed/rockylinux-9 --box-version 1.0.0

Force removal even if a VM is using that version:

.. code-block:: bash

   vagrant box remove abdelhaleemahmed/rockylinux-9 --box-version 1.0.0 --force

.. warning::

   Force-removing a box version that a VM depends on will leave that VM in an
   inconsistent state. It will still run, but ``vagrant up`` from scratch will fail
   because the base box is gone.


Complete Update Workflow
------------------------

A typical end-to-end update process:

.. code-block:: bash

   # 1. Check for updates
   vagrant box outdated

   # 2. Download the new version
   vagrant box update

   # 3. Back up any data you need from the current VM
   vagrant ssh -c "tar czf /tmp/mydata.tar.gz ~/projects"
   # Copy it to the host using scp or a synced folder

   # 4. Destroy the old VM
   vagrant destroy -f

   # 5. Bring up a new VM with the updated box
   #    (VDI conversion trigger runs automatically)
   vagrant up

   # 6. Restore data if needed
   # vagrant scp mydata.tar.gz default:/home/vagrant/

   # 7. Clean up old box versions
   vagrant box prune

   # 8. Verify
   vagrant box list
   vagrant ssh -c "cat /etc/os-release"
