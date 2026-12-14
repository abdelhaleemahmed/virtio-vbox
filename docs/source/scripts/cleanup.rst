cleanup_dnf.sh
==============

This is one of two customized scripts. It performs final system cleanup, enables TRIM, and
removes unnecessary packages while preserving kernel development files.

**Path**: ``scripts/rhel/cleanup_dnf.sh``

**Customized**: Yes (customized for this project)


Source code
-----------

.. literalinclude:: ../../../packer_templates/scripts/rhel/cleanup_dnf.sh
   :language: bash
   :caption: scripts/rhel/cleanup_dnf.sh
   :linenos:


Section-by-section walkthrough
------------------------------

Enable fstrim.timer (lines 3-4)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   echo "Enable fstrim for automatic TRIM/discard support on SSD/VDI"
   systemctl enable fstrim.timer

Enables the weekly TRIM timer. This is critical for keeping the VDI file small over time.
See :doc:`/features/trim-discard`.


Reduce GRUB timeout (lines 6-8)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   sed -i -e 's/^GRUB_TIMEOUT=[0-9]\+$/GRUB_TIMEOUT=1/' /etc/default/grub
   grub2-mkconfig -o /boot/grub2/grub.cfg

Changes GRUB timeout from 0 (set by kickstart) to 1 second. This provides a brief window
to interrupt boot for rescue mode while keeping boot fast.


Remove development packages (lines 10-11)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   echo "Remove development packages (keeping kernel-devel and kernel-headers for Guest Additions)"
   dnf -y remove gcc cpp gc glibc-devel elfutils-libelf-devel glibc-headers

Removes compilers and development libraries that were used to build Guest Additions. The
comment explicitly documents that kernel-devel and kernel-headers are kept. This saves
~100 MB while preserving the ability to recompile GA after kernel updates.


Remove orphaned packages (lines 13-14)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   dnf -y autoremove

Removes packages that were installed as dependencies but are no longer needed after the
development packages were removed.


Remove old kernels (lines 16-17)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   dnf -y remove "$(dnf repoquery --installonly --latest-limit=-1 -q)"

Removes all kernels except the currently running one. RHEL keeps previous kernels for
rollback, but in a Vagrant box, only the latest kernel is needed. This saves ~200 MB.


Remove firmware packages (lines 20-26)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   distro="$(rpm -qf --queryformat '%{NAME}' /etc/redhat-release | cut -f 1 -d '-')"
   if [ "$distro" != 'oraclelinux' ]; then
     echo "Removing extra firmware packages"
     dnf -y remove linux-firmware
   fi

Removes the ``linux-firmware`` package (~200 MB) which contains firmware for physical
hardware (WiFi cards, GPUs, etc.) that does not exist in a VM. Oracle Linux is excluded
because removing firmware there can break the UEK kernel.

.. note::

   The ``-*firmware`` exclusion in the kickstart ``%packages`` section tries to prevent
   firmware installation, but some packages pull it in as a dependency. This cleanup step
   ensures it is removed.


Clean package cache (lines 28-29)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   dnf -y clean all --enablerepo=\*

Removes all cached package data from all repositories. This cleans the ``/var/cache/dnf/``
directory, saving several hundred MB.


Network cleanup (lines 31-44)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   rm -rf /etc/udev/rules.d/70-persistent-net.rules
   mkdir -p /etc/udev/rules.d/70-persistent-net.rules
   rm -rf /lib/udev/rules.d/75-persistent-net-generator.rules
   rm -rf /dev/.udev/

Removes persistent network interface rules. When the VM is imported on a different host,
the MAC address changes. Without this cleanup, the old rules would conflict with the new
network interface.

The script also strips ``HWADDR`` and ``UUID`` lines from network interface configuration
files for the same reason.


Log truncation (line 47)
~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   find /var/log -type f -exec truncate --size=0 {} \;

Truncates all log files to zero bytes. Build-time logs are not useful in the final box and
would waste space.


Final cleanup (lines 49-65)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   rm -f /root/anaconda-ks.cfg /root/original-ks.cfg
   rm -rf /tmp/* /var/tmp/*
   rm -f /var/lib/systemd/random-seed
   truncate -s 0 /etc/machine-id
   truncate -s 0 /var/lib/dbus/machine-id
   rm -f /root/.wget-hsts
   export HISTSIZE=0

- **Kickstart files**: removes the installation kickstart copies
- **Temp files**: cleans temporary directories
- **Random seed**: forces a new seed on first boot (security)
- **Machine ID**: wipes the machine-id so each ``vagrant up`` gets a unique ID (important
  for DHCP and systemd-networkd)
- **History**: clears the shell history to remove build commands


What gets preserved
-------------------

After cleanup, these customizations survive:

.. list-table::
   :header-rows: 1
   :widths: 50 50

   * - Preserved
     - Reason
   * - kernel-devel, kernel-headers
     - Guest Additions recompilation
   * - bat, eza, btop, ncdu, fzf, termshark, htop
     - Modern CLI tools
   * - ``/etc/profile.d/vagrant-*.sh``
     - Shell environment
   * - ``/etc/sysctl.d/99-vagrant-lab.conf``
     - Kernel parameters
   * - ``/etc/systemd/journald.conf.d/size.conf``
     - Journal limit
   * - fstrim.timer (enabled)
     - TRIM support
   * - cachefilesd (enabled)
     - NFS caching


Related pages
-------------

- :doc:`/features/trim-discard` -- fstrim.timer details
- :doc:`/features/system-configuration` -- kernel headers policy
- :doc:`guest-additions` -- what packages GA needs
- :doc:`minimize` -- runs after cleanup
