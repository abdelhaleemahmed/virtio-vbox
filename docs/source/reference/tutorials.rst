Tutorials
=========

Step-by-step tutorials for common tasks with the virtio-vbox boxes.

.. contents:: On this page
   :local:
   :depth: 2


Build Your First Rocky Linux Box
---------------------------------

Build a Rocky Linux 9 Vagrant box from scratch using Packer and the Bento framework.

**Prerequisites**: VirtualBox 7.x, Packer 1.9+, Vagrant 2.4+, Git.

**Step 1: Clone the repository**

.. code-block:: bash

   git clone --branch main https://github.com/abdelhaleemahmed/virtio-vbox.git
   cd virtio-vbox

**Step 2: Initialize Packer plugins**

.. code-block:: bash

   cd packer_templates
   packer init -upgrade .

**Step 3: Run the build**

.. code-block:: bash

   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     .

This downloads the Rocky Linux 9 ISO, runs the kickstart installation, provisions the VM
with shell scripts, and exports a ``.box`` file. The build takes 15--30 minutes depending
on your hardware and internet speed.

**Step 4: Add the box to Vagrant**

.. code-block:: bash

   vagrant box add --name rockylinux-9 \
     ../builds/build_complete/rockylinux-9.8-x86_64.virtualbox.box

**Step 5: Create a VM**

.. code-block:: bash

   mkdir ~/my-first-box && cd ~/my-first-box
   vagrant init rockylinux-9
   vagrant up

The first ``vagrant up`` triggers the automatic VMDK-to-VDI conversion. This adds a few
minutes to the initial boot.

**Step 6: Connect and verify**

.. code-block:: bash

   vagrant ssh
   sudo fstrim -v /
   lsblk --discard
   bat --version
   btop --version

You should see TRIM output, non-zero discard values, and the modern CLI tools working.

**Step 7: Clean up when done**

.. code-block:: bash

   vagrant destroy -f
   cd .. && rm -rf my-first-box


Convert Existing VMDK VMs to VDI
---------------------------------

Convert VMs that were created before VDI conversion was added, or VMs imported from other
sources.

**Step 1: List your VMs**

.. code-block:: bash

   python convert_vmdk_to_vdi.py --list

This shows all registered VirtualBox VMs and their UUIDs.

**Step 2: Preview the conversion**

.. code-block:: bash

   python convert_vmdk_to_vdi.py "my-old-vm" --dry-run

Review the output to confirm which disks will be converted and where the new VDI files
will be placed.

**Step 3: Run the conversion**

.. code-block:: bash

   python convert_vmdk_to_vdi.py "my-old-vm" --compact --delete-old

The script powers off the VM, clones the VMDK to VDI, swaps the disk attachment with
discard enabled, compacts the new VDI, and deletes the old VMDK.

**Step 4: Verify**

.. code-block:: bash

   VBoxManage showvminfo "my-old-vm" --machinereadable | grep -i "\.vdi"
   VBoxManage showvminfo "my-old-vm" --machinereadable | grep -i discard

You should see the VDI path and ``discard="on"`` in the output.

**Step 5: Start the VM and test TRIM**

.. code-block:: bash

   VBoxManage startvm "my-old-vm" --type headless

SSH into the VM and run:

.. code-block:: bash

   sudo fstrim -v /

See :doc:`convert-script` for the full API reference of the convert script.


Set Up a Multi-VM Lab
---------------------

Create a three-node lab environment with a web server, database, and load balancer on a
private network.

**Step 1: Ensure the box is installed**

.. code-block:: bash

   vagrant box list

If ``rockylinux-9`` is not listed, build it using the first tutorial above.

**Step 2: Create the project directory**

.. code-block:: bash

   mkdir ~/multi-vm-lab && cd ~/multi-vm-lab

**Step 3: Create the Vagrantfile**

Create a ``Vagrantfile`` with three VM definitions. See the Multi-VM Setup example in
:doc:`examples` for a complete working Vagrantfile.

.. code-block:: bash

   vagrant init

Then replace the generated Vagrantfile contents with the Multi-VM example from the
examples page, or create your own:

.. code-block:: ruby

   Vagrant.configure("2") do |config|
     config.vm.box = "rockylinux-9"
     config.vm.synced_folder ".", "/vagrant", disabled: true

     config.vm.define "web" do |web|
       web.vm.hostname = "web.lab.local"
       web.vm.network "private_network", ip: "192.168.56.11"
       web.vm.provider "virtualbox" do |vb|
         vb.memory = 2048
         vb.name = "lab-web"
       end
     end

     config.vm.define "db" do |db|
       db.vm.hostname = "db.lab.local"
       db.vm.network "private_network", ip: "192.168.56.12"
       db.vm.provider "virtualbox" do |vb|
         vb.memory = 2048
         vb.name = "lab-db"
       end
     end

     config.vm.define "lb" do |lb|
       lb.vm.hostname = "lb.lab.local"
       lb.vm.network "private_network", ip: "192.168.56.10"
       lb.vm.provider "virtualbox" do |vb|
         vb.memory = 1024
         vb.name = "lab-lb"
       end
     end
   end

**Step 4: Bring up all VMs**

.. code-block:: bash

   vagrant up

This creates all three VMs. Each one goes through the VDI conversion on first boot.

**Step 5: Verify networking**

.. code-block:: bash

   vagrant ssh web -c "ping -c 2 192.168.56.12"
   vagrant ssh db -c "ping -c 2 192.168.56.10"
   vagrant ssh lb -c "ping -c 2 192.168.56.11"

All three VMs should be able to reach each other on the private network.

**Step 6: Manage individual VMs**

.. code-block:: bash

   vagrant halt db          # stop just the database VM
   vagrant up db            # start it again
   vagrant ssh web          # connect to the web server
   vagrant destroy lb -f    # destroy only the load balancer


Customize a Box
---------------

Modify the Packer templates to add your own packages, change system settings, or adjust
the VM configuration.

**Step 1: Choose what to customize**

Common customizations:

- Add packages to the kickstart ``%packages`` section.
- Add EPEL or GitHub-hosted tools to ``shell_environment.sh``.
- Change VM resources (RAM, disk size) in the pkrvars file.
- Modify the shell prompt or aliases.

**Step 2: Edit the kickstart (OS-level packages)**

To add a package installed during OS installation:

.. code-block:: bash

   # Edit the kickstart file
   # File: packer_templates/http/rhel/ks.cfg

Add your package to the ``%packages`` section:

.. code-block:: cfg

   %packages --ignoremissing
   ...
   your-package-name
   %end

**Step 3: Edit the shell environment script (post-install packages)**

To add a package installed during provisioning:

.. code-block:: bash

   # File: packer_templates/scripts/rhel/shell_environment.sh

Add to the ``dnf install`` line or add a new download block for GitHub binaries (see
:doc:`contributing` for the pattern).

**Step 4: Change VM resources**

Edit the pkrvars file for your OS:

.. code-block:: bash

   # File: os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl

Change ``memory``, ``disk_size``, or other variables.

**Step 5: Build and test**

.. code-block:: bash

   cd packer_templates
   packer build -force -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     .

**Step 6: Replace the old box and test**

.. code-block:: bash

   vagrant box remove rockylinux-9
   vagrant box add --name rockylinux-9 \
     ../builds/build_complete/rockylinux-9.8-x86_64.virtualbox.box

   cd ~/test-vm
   vagrant destroy -f
   vagrant up
   vagrant ssh

Run the :doc:`verification-checklist` to confirm everything works.


Update to a Newer Box Version
------------------------------

Replace an existing box with a newer build without losing your Vagrantfile or project
configuration.

**Step 1: Build the new box**

.. code-block:: bash

   cd packer_templates
   packer build -force -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     .

**Step 2: Destroy the old VM**

.. code-block:: bash

   cd ~/your-project
   vagrant destroy -f

.. important::

   Back up any data inside the VM before destroying it. ``vagrant destroy`` deletes the
   virtual hard disk.

**Step 3: Remove the old box**

.. code-block:: bash

   vagrant box remove rockylinux-9

**Step 4: Add the new box**

.. code-block:: bash

   vagrant box add --name rockylinux-9 \
     ../builds/build_complete/rockylinux-9.8-x86_64.virtualbox.box

**Step 5: Create a fresh VM**

.. code-block:: bash

   cd ~/your-project
   vagrant up

The Vagrantfile stays the same. The new box is used automatically because the box name
matches.

**Step 6: Verify the update**

.. code-block:: bash

   vagrant ssh
   cat /etc/rocky-release
   bat --version

Confirm the OS version and tools match the latest build.


Related pages
-------------

- :doc:`build-commands` -- all build and Vagrant command variants
- :doc:`examples` -- complete Vagrantfile examples
- :doc:`contributing` -- how to add new OSes and customize the project
- :doc:`verification-checklist` -- post-build verification steps
