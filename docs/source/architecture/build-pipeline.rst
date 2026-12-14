Build Pipeline
==============

This page provides a detailed view of the Packer build pipeline, showing every provisioner
step and post-processor in execution order.


Pipeline overview
-----------------

The build block in ``pkr-builder.pkr.hcl`` defines the complete pipeline:

.. code-block:: text

   ┌─────────────────────────────────────────────┐
   │                  PACKER BUILD                │
   ├─────────────────────────────────────────────┤
   │                                             │
   │  1. update_packages.sh      → reboot        │
   │  2. build_tools.sh          → reboot        │
   │  3. common scripts:                         │
   │     a. motd.sh                              │
   │     b. vagrant.sh                           │
   │     c. sshd.sh                              │
   │     d. guest_tools_virtualbox.sh            │
   │     e. guest_tools_vmware.sh   (skipped)    │
   │     f. guest_tools_parallels.sh (skipped)   │
   │     g. guest_tools_qemu.sh     (skipped)    │
   │                              → reboot       │
   │  4. OS-specific scripts:                    │
   │     a. shell_environment.sh                 │
   │     b. cleanup_dnf.sh                       │
   │  5. minimize.sh                             │
   │                                             │
   │  POST-PROCESSORS:                           │
   │  6. vagrant post-processor → .box file      │
   │                                             │
   └─────────────────────────────────────────────┘


Step-by-step breakdown
----------------------

Step 1: Update packages
~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: text

   Script: scripts/_common/update_packages.sh
   Runs as: root (via sudo)
   Reboots: yes (if kernel updated)

Detects the package manager (``dnf``, ``apt-get``, ``zypper``) and runs a full system upgrade.
On RHEL-family systems, this is ``dnf -y upgrade``. If a kernel update is installed, the VM
reboots to load the new kernel.

Packer waits for SSH to reconnect after the reboot (``expect_disconnect = true``,
``pause_before = "10s"``).

Step 2: Build tools
~~~~~~~~~~~~~~~~~~~

.. code-block:: text

   Script: scripts/_common/build_tools.sh
   Runs as: root (via sudo)
   Reboots: conditional

For VirtualBox builds (``PACKER_BUILDER_TYPE = "virtualbox-iso"``), installs:

- ``perl``, ``cpp``, ``gcc``, ``make``, ``bzip2``, ``tar``
- ``kernel-headers``, ``kernel-devel`` (matching the updated kernel)

These are required to compile VirtualBox Guest Additions kernel modules.

Step 3: Common scripts
~~~~~~~~~~~~~~~~~~~~~~

These run as a batch. Each script checks ``PACKER_BUILDER_TYPE`` and skips if not applicable.

**3a. motd.sh**

Writes the Bento project banner to ``/etc/motd`` or ``/etc/update-motd.d/99-bento``.

**3b. vagrant.sh**

Downloads the Vagrant insecure public key from GitHub and installs it to
``/home/vagrant/.ssh/authorized_keys``. This is how ``vagrant ssh`` works without a password.

**3c. sshd.sh**

Hardens the SSH daemon:

- ``UseDNS no`` -- prevents slow DNS lookups during SSH connections
- ``GSSAPIAuthentication no`` -- disables Kerberos authentication

**3d. guest_tools_virtualbox.sh**

The most complex common script:

1. Mounts the Guest Additions ISO uploaded by Packer.
2. Installs kernel-devel, kernel-headers, gcc, make (redundant with build_tools but ensures
   they are present for the correct kernel).
3. Runs ``VBoxLinuxAdditions.run --nox11``.
4. Verifies the ``vboxsf`` kernel module loaded.
5. Removes compilers (gcc, cpp) but **keeps kernel-devel and kernel-headers**.
6. Cleans up the ISO mount and temporary files.

.. important::

   Keeping kernel-devel and kernel-headers is a deliberate customization. If the user updates
   the kernel inside the VM, Guest Additions can be recompiled without installing packages
   from the internet. See :doc:`/scripts/guest-additions`.

**3e-3g. Other guest tools**

``guest_tools_vmware.sh``, ``guest_tools_parallels.sh``, and ``guest_tools_qemu.sh`` run but
are no-ops for VirtualBox builds because they check ``PACKER_BUILDER_TYPE``.

Step 4: OS-specific scripts
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

For RHEL-family systems (Rocky Linux), these are:

**4a. shell_environment.sh** (customized)

.. code-block:: text

   Script: scripts/rhel/shell_environment.sh
   Installs: bat, btop, ncdu, fzf, htop (EPEL), eza, termshark (GitHub)
   Configures: prompt, aliases, history, MOTD, journal, sysctl, auto-updates, cachefilesd

See :doc:`/scripts/shell-environment` for the full walkthrough.

**4b. cleanup_dnf.sh** (customized)

.. code-block:: text

   Script: scripts/rhel/cleanup_dnf.sh
   Enables: fstrim.timer
   Removes: gcc, cpp, old kernels, linux-firmware
   Cleans: package cache, logs, machine-id

See :doc:`/scripts/cleanup` for the full walkthrough.

Step 5: Minimize
~~~~~~~~~~~~~~~~

.. code-block:: text

   Script: scripts/_common/minimize.sh
   Purpose: Fill free space with zeros for maximum box compression

Writes zeros to ``/tmp/whitespace`` and ``/boot/whitespace`` until the filesystem is full,
then deletes the files. This makes the unused disk blocks compressible by the box packager.

If a swap partition exists, it is also zeroed. Since our kickstart has no swap, this step is
skipped.

Step 6: Vagrant post-processor
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: text

   Compression: level 9 (maximum)
   Output: builds/build_complete/{os_name}-{os_version}-{os_arch}.virtualbox.box
   Vagrantfile: vagrantfile-linux-virtualbox.template

The post-processor:

1. Exports the VM as an OVF.
2. Embeds the Vagrantfile template (which contains the VDI conversion trigger).
3. Compresses everything into a ``.box`` file (which is a renamed ``.tar.gz``).


Environment variables
---------------------

Every shell provisioner runs with these environment variables:

.. code-block:: text

   HOME_DIR=/home/vagrant
   http_proxy=<from host environment>
   https_proxy=<from host environment>
   no_proxy=<from host environment>

The execute command for all scripts is:

.. code-block:: bash

   echo 'vagrant' | sudo -S -E sh -eux '/path/to/script.sh'

The flags:

- ``-S`` -- read password from stdin
- ``-E`` -- preserve environment variables
- ``-e`` -- exit on error
- ``-u`` -- treat unset variables as errors
- ``-x`` -- print each command before executing (visible in Packer output)


Build artifacts
---------------

After a successful build, these files exist:

.. list-table::
   :header-rows: 1
   :widths: 50 50

   * - Path
     - Description
   * - ``builds/build_complete/rockylinux-9.8-x86_64.virtualbox.box``
     - Final Vagrant box (typically 900 MB - 1.2 GB)
   * - ``builds/build_files/packer-rockylinux-9-amd64-virtualbox/``
     - Intermediate VM files (can be deleted)
   * - ``builds/iso/rockylinux-9-x86_64-XXXXXXXX.iso``
     - Cached ISO (reused on subsequent builds)
