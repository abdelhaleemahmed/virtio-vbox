update_packages.sh
==================

This script runs a full system update and reboots if the kernel was updated.

**Path**: ``scripts/_common/update_packages.sh``

**Customized**: No (upstream Bento)


Source code
-----------

.. literalinclude:: ../../../packer_templates/scripts/_common/update_packages.sh
   :language: bash
   :caption: scripts/_common/update_packages.sh
   :linenos:


What it does
------------

1. **Detects the OS** using ``uname`` and ``/etc/os-release``.
2. **Adds packer env_keep** to sudoers (preserves ``PACKER_*`` variables through sudo).
3. **Runs the appropriate update command**:

   - RHEL/Rocky: ``dnf -y upgrade``
   - Ubuntu/Debian: disables apt timers, then runs ``apt-get -y dist-upgrade``
   - openSUSE/SLES: ``zypper update -y``
   - FreeBSD: ``freebsd-update fetch install`` and ``pkg upgrade``
   - macOS: ``softwareupdate -i -r``

4. **Checks if reboot is needed**:

   - Debian/Ubuntu: checks ``/var/run/reboot-required``
   - RHEL: uses ``needs-restarting -r`` and ``needs-restarting -s``
   - Default: reboots anyway if detection is not available

5. **Reboots** if needed (``shutdown -r now``).


RHEL-specific behavior
----------------------

For Rocky Linux 9 (RHEL family), the script runs:

.. code-block:: bash

   dnf -y upgrade

This updates all installed packages to their latest versions, including:

- Kernel updates (triggers reboot)
- Security patches
- Bug fixes

The ``needs-restarting`` utility (from ``dnf-utils``) determines if a reboot is required by
checking if running processes use deleted libraries or if the kernel was updated.


Why update first?
-----------------

Updates run before Guest Additions installation because:

1. If the kernel is updated, Guest Additions must be compiled against the **new** kernel.
2. Running updates after GA installation would require recompiling GA.
3. The build_tools script (next in the pipeline) installs kernel-devel matching the
   **updated** kernel.


Ubuntu-specific behavior
------------------------

For Ubuntu, the script takes extra steps:

1. Stops and disables apt timers (``apt-daily.timer``, ``apt-daily-upgrade.timer``)
2. Disables periodic apt activities via ``/etc/apt/apt.conf.d/10periodic``
3. Disables release upgrades (``Prompt=never``)
4. Purges ``unattended-upgrades`` and ``ubuntu-release-upgrader-core``
5. Runs ``apt-get -y dist-upgrade``

This thorough approach prevents apt lock conflicts during the build and ensures no automatic
updates interfere with subsequent provisioning steps.


Related pages
-------------

- :doc:`build-tools` -- installs kernel-devel after update
- :doc:`guest-additions` -- compiles GA against updated kernel
- :doc:`/architecture/build-pipeline` -- execution order
