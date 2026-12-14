Quickstart
==========

This guide walks you through building a Rocky Linux 9 Vagrant box from start to finish in
under 30 minutes (depending on your internet speed and hardware).

.. tip::

   If you only want to *use* a Linux box, you do not need to build anything: five Linux
   boxes are published on the v1.0.0 GitHub release. Run
   ``vagrant init virtio-vbox/rockylinux-9 https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json``
   and ``vagrant up``, and see
   :doc:`using-published-boxes`.


Step 1: Clone the repository
-----------------------------

.. code-block:: bash

   git clone --branch main https://github.com/abdelhaleemahmed/virtio-vbox.git
   cd virtio-vbox


Step 2: Initialize Packer plugins
----------------------------------

.. code-block:: bash

   cd packer_templates
   packer init -upgrade .


Step 3: Run the build
---------------------

.. code-block:: bash

   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     .

.. note::

   The Rocky Linux 9.8 kernel needs VirtualBox Guest Additions 7.2.9 or newer. If your
   VirtualBox is older, add ``-var "vbox_guest_additions_url=..."`` pointing at a 7.2.9+
   Guest Additions ISO, as described in :doc:`/boxes/rocky-linux-9`.

What happens during the build:

1. Packer downloads the Rocky Linux 9.8 boot ISO (or uses the cached copy).
2. VirtualBox creates a VM with EFI firmware, a 64 GB disk on a VirtIO controller, 3 GB RAM
   and 2 vCPUs.
3. Packer types the boot command to point the installer at the kickstart file.
4. The kickstart file (``http/rhel/ks.cfg``) installs Rocky with a single ext4 root
   partition (plus the EFI System Partition added by ``reqpart``), no swap, SELinux
   permissive, firewall disabled.
5. Provisioning scripts run in order:

   - ``update_packages.sh`` -- full system update, reboot
   - ``build_tools.sh`` -- install kernel-devel, kernel-headers, gcc, make
   - ``motd.sh`` -- write the Bento MOTD
   - ``vagrant.sh`` -- install the Vagrant insecure public key
   - ``sshd.sh`` -- harden SSH (disable DNS, disable GSSAPI)
   - ``guest_tools_virtualbox.sh`` -- install Guest Additions, remove compilers (keep
     kernel-devel and kernel-headers)
   - ``shell_environment.sh`` -- install CLI tools, set up prompt/aliases/history/MOTD
   - ``cleanup_dnf.sh`` -- remove old kernels, clean caches, enable fstrim.timer
   - ``minimize.sh`` -- zero free space for better compression
6. Packer packages the VM into a ``.box`` file with maximum compression (level 9).

.. note::

   The build runs headless by default (``headless = true``). To watch the installation in the
   VirtualBox GUI, pass ``-var 'headless=false'``.


Step 4: Add the box to Vagrant
-------------------------------

.. code-block:: bash

   vagrant box add --name rockylinux-9 \
     ../builds/build_complete/rockylinux-9.8-x86_64.virtualbox.box

Verify it was added:

.. code-block:: bash

   vagrant box list


Step 5: Create a VM
--------------------

.. code-block:: bash

   mkdir ~/vagrant-test && cd ~/vagrant-test
   vagrant init rockylinux-9
   vagrant up

On the first ``vagrant up``, the Vagrantfile trigger:

1. Boots the VM from the VMDK inside the box.
2. Detects the VMDK disk.
3. Converts it to VDI format using ``VBoxManage clonemedium``.
4. Attaches the VDI with ``--discard on --nonrotational on``.
5. Deletes the original VMDK.
6. Restarts the VM.

On subsequent ``vagrant up`` calls, the trigger detects the VDI is already in place and
simply ensures the discard/nonrotational flags are set.

See :doc:`/features/vdi-conversion` for the full technical explanation.


Step 6: Connect and verify
---------------------------

.. code-block:: bash

   vagrant ssh

Inside the VM, run the verification checks:

.. code-block:: bash

   # Filesystem and disk
   df -Th /                       # Should show ext4
   lsblk                          # ext4 root + EFI System Partition, no swap
   [ -d /sys/firmware/efi ] && echo EFI || echo BIOS   # Should show EFI
   sudo systemctl status fstrim.timer  # Should be active

   # CLI tools
   bat --version
   eza --version
   btop --version
   ncdu --version
   fzf --version
   termshark --version
   htop --version
   tmux -V
   jq --version
   tree --version
   vim --version | head -1

   # Shell environment
   echo $PS1                      # Should show color codes
   alias                          # Should show cat->bat, ls->eza
   echo $HISTTIMEFORMAT           # Should show "%F %T "

   # System configuration
   getenforce                     # Should show "Permissive"
   sudo firewall-cmd --state      # Should show "not running"
   rpm -q kernel-devel            # Should be installed
   rpm -q kernel-headers          # Should be installed
   journalctl --disk-usage        # Should be <= 50M

See :doc:`/reference/verification-checklist` for the complete list of 23 checks.


Step 7: Clean up
-----------------

.. code-block:: bash

   vagrant destroy -f
   cd ..
   rm -rf vagrant-test


Build times
-----------

Typical build times on a modern workstation:

.. list-table::
   :header-rows: 1
   :widths: 40 30 30

   * - Phase
     - Duration
     - Notes
   * - ISO download
     - 2-10 min
     - Cached after first build
   * - OS installation (kickstart)
     - 3-5 min
     - Automated, no user input
   * - Package updates
     - 3-8 min
     - Depends on update count
   * - Guest Additions compile
     - 2-3 min
     - Requires kernel-devel
   * - CLI tools install
     - 2-4 min
     - EPEL + GitHub downloads
   * - Disk zeroing (minimize)
     - 2-5 min
     - Fills disk with zeros
   * - Box packaging
     - 1-3 min
     - Compression level 9
   * - **Total**
     - **15-38 min**
     -


Next steps
----------

- :doc:`/architecture/how-it-works` -- understand the build pipeline in depth
- :doc:`/features/modern-cli-tools` -- explore what tools are pre-installed
- :doc:`/reference/build-commands` -- all available build commands and options
