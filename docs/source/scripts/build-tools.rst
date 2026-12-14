build_tools.sh
==============

This script installs the compilation tools needed to build VirtualBox Guest Additions
kernel modules.

**Path**: ``scripts/_common/build_tools.sh``

**Customized**: No (upstream Bento)


Source code
-----------

.. literalinclude:: ../../../packer_templates/scripts/_common/build_tools.sh
   :language: bash
   :caption: scripts/_common/build_tools.sh
   :linenos:


What it does
------------

1. **Detects the OS** and RHEL major version.
2. **Checks the builder type** (``PACKER_BUILDER_TYPE``) to install appropriate tools.
3. **For VirtualBox builds** (``virtualbox-iso``):

   Installs on RHEL/Rocky:

   .. code-block:: bash

      dnf install -y --skip-broken perl cpp gcc make bzip2 tar \
        kernel-headers kernel-devel kernel-uek-devel

   Installs on Ubuntu/Debian:

   .. code-block:: bash

      apt-get install -y build-essential dkms bzip2 tar linux-headers-"$(uname -r)"

   Installs on openSUSE/SLES:

   .. code-block:: bash

      zypper install -y perl cpp gcc make bzip2 tar kernel-default-devel

4. **Checks if reboot is needed** and reboots if so.


Why these packages?
-------------------

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Package
     - Why needed
   * - ``gcc``
     - C compiler for building kernel modules
   * - ``cpp``
     - C preprocessor (dependency of gcc)
   * - ``make``
     - Build system for compiling the GA source
   * - ``perl``
     - Required by the GA installer script
   * - ``bzip2``, ``tar``
     - Archive tools for extracting GA source
   * - ``kernel-headers``
     - Kernel header files for the running kernel
   * - ``kernel-devel``
     - Kernel development files (module symvers, build scripts)
   * - ``kernel-uek-devel``
     - Oracle UEK kernel development files (skipped on Rocky)


Why install here and in guest_tools?
-------------------------------------

Both ``build_tools.sh`` and ``guest_tools_virtualbox.sh`` install similar packages. This is
intentional:

- ``build_tools.sh`` runs first and installs for the **current kernel** after updates.
- ``guest_tools_virtualbox.sh`` runs later and re-installs to be safe (``--skip-broken``
  handles already-installed packages).

This redundancy ensures the correct kernel-devel version is always present when Guest
Additions are compiled.


Other builder types
-------------------

For non-VirtualBox builds, the script installs different packages or does nothing:

- **Parallels**: installs similar packages plus ``fuse-libs``
- **Hyper-V**: nothing (Hyper-V integration is in-kernel)
- **UTM/QEMU**: nothing (no guest tools to compile)
- **VMware**: nothing (VMware Tools are pre-compiled)


Related pages
-------------

- :doc:`guest-additions` -- uses these tools to compile GA modules
- :doc:`update-packages` -- runs before this script to update the kernel
- :doc:`cleanup` -- removes gcc/cpp after GA is installed
