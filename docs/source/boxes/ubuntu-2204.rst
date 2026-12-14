Ubuntu 22.04 LTS
================

**Status**: Planned -- cloud-init user-data exists (upstream), customization pending.


Overview
--------

Ubuntu 22.04 LTS (Jammy Jellyfish) is a long-term support release supported until April 2027
(with extended security maintenance until 2032). It uses cloud-init autoinstall instead of
kickstart for unattended installation.


Differences from Rocky Linux approach
--------------------------------------

.. list-table::
   :header-rows: 1
   :widths: 25 40 35

   * - Aspect
     - Rocky Linux
     - Ubuntu
   * - Installer
     - Anaconda (kickstart)
     - Subiquity (cloud-init autoinstall)
   * - Package manager
     - dnf
     - apt
   * - Init system
     - systemd
     - systemd
   * - Security framework
     - SELinux
     - AppArmor
   * - Default filesystem
     - XFS (overridden to ext4)
     - ext4 (no override needed)
   * - Network config
     - NetworkManager
     - Netplan
   * - EPEL equivalent
     - EPEL
     - Universe repository (built-in)


Planned customizations
----------------------

1. **Partitioning**: single ext4 partition, no LVM, no swap (cloud-init storage layout)
2. **Packages**: install bat, eza, btop, ncdu, fzf, termshark, htop, tmux, jq, tree
3. **Shell environment**: same prompt, aliases, history, MOTD as Rocky Linux
4. **System config**: disable AppArmor or set to complain mode, disable UFW, disable
   unattended-upgrades
5. **TRIM**: enable fstrim.timer
6. **Guest Additions**: keep linux-headers for recompilation


Package availability
--------------------

Most tools are available in the Ubuntu universe repository:

- bat: ``apt install bat`` (binary is ``batcat``, needs alias adjustment)
- eza: PPA or GitHub release
- btop: ``apt install btop``
- ncdu: ``apt install ncdu``
- fzf: ``apt install fzf``
- termshark: GitHub release
- htop: ``apt install htop``

.. note::

   On Ubuntu, the ``bat`` package installs the binary as ``batcat`` due to a naming conflict
   with another package. The alias will need to reference ``batcat`` instead of ``bat``.


Build command (planned)
-----------------------

.. code-block:: bash

   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/ubuntu/ubuntu-2204-x86_64.pkrvars.hcl" \
     .


Related pages
-------------

- :doc:`/templates/cloud-init` -- Ubuntu autoinstall configuration
- :doc:`ubuntu-2404` -- Ubuntu 24.04 box (built)
- :doc:`rocky-linux-9` -- completed Rocky 9 box for reference
