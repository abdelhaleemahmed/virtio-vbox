Prerequisites
=============

Before building boxes, you need the following software installed on your workstation.


Required software
-----------------

.. list-table::
   :header-rows: 1
   :widths: 20 15 65

   * - Tool
     - Version
     - Purpose
   * - `Packer <https://www.packer.io/>`_
     - >= 1.7.0
     - Builds the VM from ISO and exports the Vagrant box
   * - `VirtualBox <https://www.virtualbox.org/>`_
     - >= 7.0
     - Hypervisor that runs the VM during build and afterward
   * - `Vagrant <https://www.vagrantup.com/>`_
     - >= 2.3
     - Manages the box lifecycle (add, up, ssh, destroy)
   * - `Git <https://git-scm.com/>`_
     - any recent
     - Clones this repository

.. note::

   Packer, VirtualBox, and Vagrant must all be on your ``PATH``. Verify with:

   .. code-block:: bash

      packer version
      VBoxManage --version
      vagrant version


Hardware requirements
---------------------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Resource
     - Minimum
   * - CPU
     - x86_64 processor with hardware virtualization (VT-x/AMD-V) enabled in BIOS
   * - RAM
     - 8 GB total (the build VM uses 2 GB; your host needs headroom)
   * - Disk
     - 20 GB free space for the build artifacts and final box file
   * - Network
     - Internet access to download the ISO and EPEL/GitHub packages


Install Packer plugins
----------------------

Packer plugins are declared in ``pkr-plugins.pkr.hcl``. Initialize them before your first
build:

.. code-block:: bash

   cd packer_templates
   packer init -upgrade .

This downloads the required plugins:

.. literalinclude:: ../../../packer_templates/pkr-plugins.pkr.hcl
   :language: hcl
   :caption: pkr-plugins.pkr.hcl -- required Packer plugins

The key plugin for this project is ``hashicorp/virtualbox`` (>= 1.1.2), which provides the
``virtualbox-iso`` builder.


Verify VirtualBox configuration
-------------------------------

Ensure VirtualBox can create and manage VMs from the command line:

.. code-block:: bash

   # List existing VMs (should return without error)
   VBoxManage list vms

   # Check that VT-x/AMD-V is available
   VBoxManage list systemproperties | grep -i "VT-x\|AMD-V"

If hardware virtualization is not reported as available, enable it in your motherboard BIOS/UEFI
settings.


Windows host notes
------------------

On Windows, use Git Bash, WSL2, or PowerShell to run Packer commands. The Packer HCL templates
are cross-platform, but the build scripts (``*.sh``) run inside the guest VM, not on your host.

If you use WSL2, ensure ``VBoxManage.exe`` is accessible. The simplest approach is to run
Packer from a native Windows terminal (Git Bash or PowerShell) rather than from inside WSL2.


Directory structure after clone
-------------------------------

.. code-block:: text

   virtio-vbox/
   ├── builds/                    # Created during build (gitignored)
   │   ├── build_complete/        # Final .box files
   │   ├── build_files/           # Intermediate VM files
   │   └── iso/                   # Cached ISO downloads
   ├── docs/
   │   └── source/                # This documentation
   ├── os_pkrvars/                # Per-OS variable files
   │   └── rockylinux/
   │       └── rockylinux-9-x86_64.pkrvars.hcl
   ├── packer_templates/
   │   ├── http/                  # Kickstart / cloud-init files
   │   ├── scripts/               # Provisioning shell scripts
   │   ├── pkr-builder.pkr.hcl
   │   ├── pkr-plugins.pkr.hcl
   │   ├── pkr-sources.pkr.hcl
   │   ├── pkr-variables.pkr.hcl
   │   └── vagrantfile-*.template
   └── Vagrantfile                # (optional) test Vagrantfile


Next steps
----------

Once prerequisites are in place, proceed to :doc:`quickstart` to build your first box.
