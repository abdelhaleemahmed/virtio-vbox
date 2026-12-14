Scripts Overview
================

This page lists all provisioning scripts, their execution order, and which ones are
customized for this project.


Execution order
---------------

Scripts run in this fixed order during the Packer build:

.. list-table::
   :header-rows: 1
   :widths: 5 40 15 15 25

   * - #
     - Script
     - Source
     - Customized?
     - Phase
   * - 1
     - ``scripts/_common/update_packages.sh``
     - Upstream
     - No
     - Update + reboot
   * - 2
     - ``scripts/_common/build_tools.sh``
     - Upstream
     - No
     - Build tools + reboot
   * - 3
     - ``scripts/_common/motd.sh``
     - Upstream
     - No
     - Common scripts
   * - 4
     - ``scripts/_common/vagrant.sh``
     - Upstream
     - No
     - Common scripts
   * - 5
     - ``scripts/_common/sshd.sh``
     - Upstream
     - No
     - Common scripts
   * - 6
     - ``scripts/_common/guest_tools_virtualbox.sh``
     - Upstream
     - No
     - Common scripts
   * - 7
     - ``scripts/_common/guest_tools_vmware.sh``
     - Upstream
     - No (skipped)
     - Common scripts
   * - 8
     - ``scripts/_common/guest_tools_parallels.sh``
     - Upstream
     - No (skipped)
     - Common scripts
   * - 9
     - ``scripts/_common/guest_tools_qemu.sh``
     - Upstream
     - No (skipped)
     - Common scripts
   * - 10
     - ``scripts/rhel/shell_environment.sh``
     - **Custom**
     - **Yes**
     - OS-specific
   * - 11
     - ``scripts/rhel/cleanup_dnf.sh``
     - **Custom**
     - **Yes**
     - OS-specific
   * - 12
     - ``scripts/_common/minimize.sh``
     - Upstream
     - No
     - Minimize


Customized scripts
------------------

Only two scripts are customized for this project:

**shell_environment.sh** (:doc:`shell-environment`)

Installs modern CLI tools (bat, eza, btop, ncdu, fzf, termshark, htop), configures the
colored prompt, aliases, history timestamps, MOTD, journal limit, sysctl parameters,
disables auto-updates, and enables cachefilesd.

**cleanup_dnf.sh** (:doc:`cleanup`)

Enables ``fstrim.timer``, reduces GRUB timeout to 1 second, removes gcc/cpp and old kernels
(keeping kernel-devel and kernel-headers), removes firmware packages, cleans package caches,
truncates logs, and wipes machine-id.


Upstream scripts (not modified)
-------------------------------

These scripts are kept as close to upstream Bento as possible to minimize merge conflicts:

**update_packages.sh** (:doc:`update-packages`)
   Runs ``dnf -y upgrade`` and reboots if kernel was updated.

**build_tools.sh** (:doc:`build-tools`)
   Installs kernel-devel, kernel-headers, gcc, make for Guest Additions compilation.

**motd.sh**
   Writes the Bento project banner to ``/etc/motd``.

**vagrant.sh**
   Downloads the Vagrant insecure public key to ``~vagrant/.ssh/authorized_keys``.

**sshd.sh**
   Sets ``UseDNS no`` and ``GSSAPIAuthentication no`` in ``sshd_config``.

**guest_tools_virtualbox.sh** (:doc:`guest-additions`)
   Installs VirtualBox Guest Additions. Removes compilers but keeps kernel-devel and
   kernel-headers. This "keep headers" behavior is an upstream Bento feature, not our
   customization.

**minimize.sh** (:doc:`minimize`)
   Zeroes free space on all partitions for maximum box compression.


Script environment
------------------

All scripts run with:

.. code-block:: bash

   echo 'vagrant' | sudo -S -E sh -eux '/path/to/script.sh'

Environment variables available:

- ``HOME_DIR=/home/vagrant``
- ``PACKER_BUILDER_TYPE=virtualbox-iso`` (set by Packer)
- ``http_proxy``, ``https_proxy``, ``no_proxy`` (from host)

The ``-eux`` flags mean:

- ``-e``: exit immediately on any error
- ``-u``: treat unset variables as errors
- ``-x``: print each command before executing (visible in Packer build output)


Related pages
-------------

- :doc:`/architecture/build-pipeline` -- pipeline overview
- :doc:`/templates/packer-builder` -- how scripts are referenced in HCL
