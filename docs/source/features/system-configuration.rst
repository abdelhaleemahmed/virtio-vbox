System Configuration
====================

This page covers the system-level configuration choices: SELinux, firewall, auto-updates,
cachefilesd, and kernel headers retention.


SELinux: permissive
-------------------

The kickstart sets SELinux to permissive mode:

.. code-block:: text

   selinux --permissive

In permissive mode, SELinux logs policy violations but does not enforce them. This is a
compromise between:

- **Enforcing** (production default): blocks unauthorized actions, which can interfere with
  lab experiments and tool installations.
- **Disabled**: completely removes SELinux from the kernel, making it impossible to test
  SELinux policies.

Permissive mode lets you:

- See what SELinux would block (via ``ausearch`` and ``audit.log``)
- Test SELinux policies without being locked out
- Run tools that might not have proper SELinux contexts

To switch to enforcing mode after boot:

.. code-block:: bash

   sudo setenforce 1
   # Or permanently:
   sudo sed -i 's/^SELINUX=permissive/SELINUX=enforcing/' /etc/selinux/config

.. note::

   Compare with the upstream Rocky 8 kickstart (``8ks.cfg``) which uses
   ``selinux --enforcing``. The Rocky 9 kickstart was customized to permissive for lab use.


Firewall: disabled
------------------

The kickstart disables the firewall:

.. code-block:: text

   firewall --disabled

In a lab environment behind NAT (which is the VirtualBox default), the host firewall provides
sufficient protection. Disabling the guest firewall:

- Eliminates a common source of "why can't I connect to port X?" confusion
- Simplifies multi-VM networking experiments
- Reduces the number of services running

To re-enable the firewall:

.. code-block:: bash

   sudo systemctl start firewalld
   sudo systemctl enable firewalld
   sudo firewall-cmd --state


Auto-updates: disabled
----------------------

The ``shell_environment.sh`` script disables automatic updates:

.. code-block:: bash

   systemctl disable dnf-automatic.timer 2>/dev/null || true
   systemctl disable dnf-automatic-install.timer 2>/dev/null || true

This prevents:

- Unexpected package version changes during experiments
- Bandwidth consumption during demonstrations
- Kernel updates that could break Guest Additions


cachefilesd: enabled
--------------------

.. code-block:: bash

   systemctl enable cachefilesd 2>/dev/null || true

``cachefilesd`` provides local caching for network filesystems (NFS, AFS). When the VM mounts
NFS shares (common in lab setups with shared Ansible inventories or Docker registries),
cachefilesd stores recently accessed files locally, reducing network latency on repeated
reads.

The ``cachefilesd`` package is installed via the kickstart ``%packages`` section.


Kernel headers: retained
-------------------------

This is one of the most important customizations. After Guest Additions are installed,
the ``guest_tools_virtualbox.sh`` script removes compilers but **keeps** kernel development
packages:

.. code-block:: bash

   echo "removing compilers (keeping kernel-devel and kernel-headers for GA recompilation)"
   if [ -f "/bin/dnf" ]; then
     dnf remove -y gcc cpp kernel-uek-devel
   fi

And the ``cleanup_dnf.sh`` script confirms:

.. code-block:: bash

   echo "Remove development packages (keeping kernel-devel and kernel-headers for Guest Additions)"
   dnf -y remove gcc cpp gc glibc-devel elfutils-libelf-devel glibc-headers

Why this matters:

1. When the guest kernel is updated (e.g., ``dnf update kernel``), Guest Additions kernel
   modules need to be recompiled against the new kernel.
2. With kernel-devel and kernel-headers present, DKMS (Dynamic Kernel Module Support) can
   automatically recompile the modules on the next boot.
3. Without these packages, Guest Additions would break after a kernel update, requiring
   manual intervention and internet access to download the packages.

Verify the packages are present:

.. code-block:: bash

   rpm -q kernel-devel
   rpm -q kernel-headers


fstrim.timer: enabled
---------------------

The ``cleanup_dnf.sh`` script enables the TRIM timer:

.. code-block:: bash

   systemctl enable fstrim.timer

This works with the VDI disk's ``--discard on`` flag to keep the virtual disk file small.
See :doc:`/features/trim-discard` for the full explanation.


GRUB timeout: 1 second
-----------------------

The ``cleanup_dnf.sh`` script reduces the GRUB menu timeout:

.. code-block:: bash

   sed -i -e 's/^GRUB_TIMEOUT=[0-9]\+$/GRUB_TIMEOUT=1/' /etc/default/grub
   grub2-mkconfig -o /boot/grub2/grub.cfg

The kickstart sets ``--timeout=0`` (no GRUB menu), but the cleanup script changes it to 1
second. This gives a brief window to interrupt boot if needed (e.g., to boot into rescue
mode) while still booting quickly.


IPv6: disabled
--------------

IPv6 is disabled at two levels:

1. **Kickstart**: ``network --noipv6``
2. **Sysctl**: ``net.ipv6.conf.all.disable_ipv6=1`` and ``net.ipv6.conf.default.disable_ipv6=1``

Lab environments rarely need IPv6, and disabling it:

- Reduces DNS resolution time (no AAAA queries)
- Simplifies network troubleshooting
- Eliminates IPv6 link-local addresses from ``ip addr`` output


Summary of customizations vs. upstream
--------------------------------------

.. list-table::
   :header-rows: 1
   :widths: 30 35 35

   * - Setting
     - Upstream Bento / RHEL default
     - This project
   * - SELinux
     - Enforcing
     - Permissive
   * - Firewall
     - Enabled (SSH only)
     - Disabled
   * - Auto-updates
     - Enabled
     - Disabled
   * - kernel-devel
     - Removed after GA install
     - Kept
   * - kernel-headers
     - Removed after GA install
     - Kept
   * - fstrim.timer
     - Not enabled
     - Enabled
   * - GRUB timeout
     - 5 seconds
     - 1 second
   * - IPv6
     - Enabled
     - Disabled
   * - Journal max size
     - 4 GB (10% of fs)
     - 50 MB
   * - cachefilesd
     - Not installed
     - Installed and enabled


Related pages
-------------

- :doc:`/features/shell-environment` -- prompt, aliases, history
- :doc:`/features/trim-discard` -- TRIM/discard configuration
- :doc:`/scripts/cleanup` -- cleanup script walkthrough
- :doc:`/scripts/guest-additions` -- Guest Additions installation
