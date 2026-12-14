Build Commands
==============

This page lists all build commands and common options.


Basic build
-----------

.. code-block:: bash

   cd packer_templates
   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     .


Initialize plugins
------------------

Run this before your first build or when plugins are updated:

.. code-block:: bash

   packer init -upgrade .


Build with GUI (non-headless)
-----------------------------

.. code-block:: bash

   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     -var 'headless=false' \
     .

This opens the VirtualBox GUI window so you can watch the installation.


Build with custom memory
-------------------------

.. code-block:: bash

   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     -var 'memory=4096' \
     .


Build with custom disk size
----------------------------

.. code-block:: bash

   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     -var 'disk_size=131072' \
     .


Validate without building
--------------------------

.. code-block:: bash

   packer validate -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     .


Inspect variables
-----------------

.. code-block:: bash

   packer inspect .


Debug build (verbose output)
-----------------------------

.. code-block:: bash

   PACKER_LOG=1 packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     .

On Windows:

.. code-block:: powershell

   $env:PACKER_LOG=1
   packer build -only="virtualbox-iso.vm" `
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" `
     .


Force build (delete existing artifacts)
-----------------------------------------

.. code-block:: bash

   packer build -force -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     .


Build with timestamp in output
-------------------------------

.. code-block:: bash

   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     -timestamp-ui \
     .


Vagrant commands
----------------

**Add a box**:

.. code-block:: bash

   vagrant box add --name rockylinux-9 \
     ../builds/build_complete/rockylinux-9.8-x86_64.virtualbox.box

**List boxes**:

.. code-block:: bash

   vagrant box list

**Remove a box**:

.. code-block:: bash

   vagrant box remove rockylinux-9

**Create and start a VM**:

.. code-block:: bash

   mkdir ~/test-vm && cd ~/test-vm
   vagrant init rockylinux-9
   vagrant up

**Connect to the VM**:

.. code-block:: bash

   vagrant ssh

**Stop the VM**:

.. code-block:: bash

   vagrant halt

**Destroy the VM**:

.. code-block:: bash

   vagrant destroy -f

**Rebuild after changes** (full cycle):

.. code-block:: bash

   # 1. Remove old box
   vagrant box remove rockylinux-9

   # 2. Build new box
   cd packer_templates
   packer build -force -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     .

   # 3. Add new box
   vagrant box add --name rockylinux-9 \
     ../builds/build_complete/rockylinux-9.8-x86_64.virtualbox.box

   # 4. Test
   cd ~/test-vm
   vagrant destroy -f
   vagrant up
   vagrant ssh


VBoxManage commands (debugging)
-------------------------------

**List VMs**:

.. code-block:: bash

   VBoxManage list vms
   VBoxManage list runningvms

**Show VM info**:

.. code-block:: bash

   VBoxManage showvminfo "VM_NAME" --machinereadable

**Check disk info**:

.. code-block:: bash

   VBoxManage showmediuminfo disk /path/to/disk.vdi

**Compact a VDI**:

.. code-block:: bash

   VBoxManage modifymedium disk /path/to/disk.vdi --compact

**Check discard status**:

.. code-block:: bash

   VBoxManage showvminfo "VM_NAME" --machinereadable | grep -i discard


Related pages
-------------

- :doc:`/getting-started/quickstart` -- guided build walkthrough
- :doc:`verification-checklist` -- post-build verification
- :doc:`troubleshooting` -- common issues
