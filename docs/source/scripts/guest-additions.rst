guest_tools_virtualbox.sh
=========================

This script installs VirtualBox Guest Additions and configures kernel module support for
future recompilation.

**Path**: ``scripts/_common/guest_tools_virtualbox.sh``

**Customized**: No (upstream Bento -- the "keep headers" behavior is upstream)


Source code
-----------

.. literalinclude:: ../../../packer_templates/scripts/_common/guest_tools_virtualbox.sh
   :language: bash
   :caption: scripts/_common/guest_tools_virtualbox.sh
   :linenos:


What it does
------------

The script only runs for VirtualBox builds (checks ``PACKER_BUILDER_TYPE``).

1. **Reads the VirtualBox version** from ``~/.vbox_version`` (placed by Packer).

2. **Mounts the Guest Additions ISO**:

   .. code-block:: bash

      mkdir -p /tmp/vbox
      mount -o loop "$HOME_DIR"/"$ISO" /tmp/vbox

3. **Installs compilation dependencies** (redundant with ``build_tools.sh`` for safety):

   .. code-block:: bash

      dnf install -y --skip-broken perl cpp gcc make bzip2 tar \
        kernel-headers kernel-devel kernel-uek-devel

4. **Runs the Guest Additions installer**:

   .. code-block:: bash

      /tmp/vbox/VBoxLinuxAdditions.run --nox11

   The ``--nox11`` flag skips X11/GUI components (our boxes are headless).

5. **Verifies installation** by checking for the ``vboxsf`` kernel module:

   .. code-block:: bash

      if ! modinfo vboxsf >/dev/null 2>&1; then
        echo "Cannot find vbox kernel module. Installation unsuccessful!"
        exit 1
      fi

6. **Cleans up** the ISO mount and temporary files.

7. **Removes compilers but keeps kernel development packages**:

   .. code-block:: bash

      dnf remove -y gcc cpp kernel-uek-devel

   Note what is **not** removed: ``kernel-devel`` and ``kernel-headers``.

8. **Reboots if needed**.


Why keep kernel-devel and kernel-headers?
-----------------------------------------

This is the key design decision. After Guest Additions are installed:

- The ``vboxsf``, ``vboxguest``, and ``vboxvideo`` kernel modules are compiled and loaded.
- These modules are built against the **current** kernel version.
- If the user runs ``dnf update`` inside the VM and a new kernel is installed, the modules
  need to be recompiled.

With kernel-devel and kernel-headers present:

.. code-block:: text

   User runs: dnf update (new kernel installed)
   Next boot: DKMS detects new kernel, recompiles GA modules automatically
   Result: Guest Additions work with the new kernel

Without kernel-devel and kernel-headers:

.. code-block:: text

   User runs: dnf update (new kernel installed)
   Next boot: DKMS cannot find headers, GA modules fail to load
   Result: No shared folders, no clipboard, no seamless mode
   Fix: Install kernel-devel, kernel-headers, gcc, make; recompile manually

Keeping these packages (~30 MB total) saves significant troubleshooting time.


What the installer creates
--------------------------

The ``VBoxLinuxAdditions.run`` script installs:

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Component
     - Purpose
   * - ``vboxguest.ko``
     - Core guest-host communication kernel module
   * - ``vboxsf.ko``
     - Shared folder filesystem kernel module
   * - ``vboxvideo.ko``
     - Video driver kernel module (not used headless)
   * - ``VBoxService``
     - Guest services daemon (time sync, clipboard, etc.)
   * - ``VBoxClient``
     - Client-side services (not used headless)
   * - ``mount.vboxsf``
     - Mount helper for shared folders
   * - DKMS configuration
     - Automatic module rebuild on kernel updates


Guest Additions on other platforms
----------------------------------

The script handles multiple platforms:

- **FreeBSD**: installs from ``pkg`` (``virtualbox-ose-additions-nox11``)
- **macOS**: skips (no GA for macOS)
- **aarch64**: uses ``VBoxLinuxAdditions-arm64.run``
- **Other hypervisors**: the entire script is skipped (only runs for ``virtualbox-iso``
  and ``virtualbox-ovf``)


Verification
------------

After the build, verify Guest Additions inside the VM:

.. code-block:: bash

   # Check vboxsf module is loaded
   lsmod | grep vbox

   # Check VBoxService is running
   systemctl status vboxadd-service

   # Check kernel-devel is present
   rpm -q kernel-devel

   # Check kernel-headers is present
   rpm -q kernel-headers

   # Check Guest Additions version
   cat /home/vagrant/.vbox_version


Related pages
-------------

- :doc:`build-tools` -- installs compilation prerequisites
- :doc:`cleanup` -- further compiler removal
- :doc:`/features/system-configuration` -- kernel headers retention policy
