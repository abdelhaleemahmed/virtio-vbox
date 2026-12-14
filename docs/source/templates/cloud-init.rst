Cloud-Init Configuration (Ubuntu)
==================================

Ubuntu uses cloud-init autoinstall instead of kickstart for unattended installation. This
page explains the ``user-data`` file.


Full user-data file
-------------------

.. literalinclude:: ../../../packer_templates/http/ubuntu/user-data
   :language: yaml
   :caption: http/ubuntu/user-data -- Ubuntu autoinstall configuration
   :linenos:


Section-by-section explanation
------------------------------

Header
~~~~~~

.. code-block:: yaml

   #cloud-config
   autoinstall:
     version: 1

The ``#cloud-config`` header identifies this as a cloud-init configuration file. The
``autoinstall`` key triggers Ubuntu's Subiquity installer in automated mode. ``version: 1``
is the only supported autoinstall schema version.


Identity
~~~~~~~~

.. code-block:: yaml

   identity:
     hostname: vagrant
     username: vagrant
     password: '$6$rounds=4096$5CU3LEj/MQvbkfPb$LmKEF9pCfU8R.dA...'

Sets the hostname and creates the ``vagrant`` user with an encrypted password. The password
hash is SHA-512 (``$6$``), which is the standard format for ``/etc/shadow``. The plaintext
password is ``vagrant``.


Early commands
~~~~~~~~~~~~~~

.. code-block:: yaml

   early-commands:
     - systemctl stop ssh.service
     - systemctl stop ssh.socket

Stops the SSH service during installation. Without this, Packer's SSH connection attempts
would start too early and exceed the maximum retry count before the installer finishes.


SSH
~~~

.. code-block:: yaml

   ssh:
     install-server: yes
     allow-pw: yes

Installs the OpenSSH server and allows password authentication (required for Packer to
connect with the ``vagrant`` password).


Late commands
~~~~~~~~~~~~~

.. code-block:: yaml

   late-commands:
     - |
       if [ -f /target/etc/netplan/00-installer-config.yaml ]; then
         sed -i "s/dhcp4: true/&\n      dhcp-identifier: mac/" /target/etc/netplan/00-installer-config.yaml
       fi
     - echo 'vagrant ALL=(ALL) NOPASSWD:ALL' > /target/etc/sudoers.d/vagrant

Late commands run in the installed system (``/target`` prefix). These:

1. **Fix DHCP identifier**: adds ``dhcp-identifier: mac`` to the Netplan configuration. This
   ensures the VM gets a consistent IP address based on its MAC address rather than a DUID,
   which changes on every ``vagrant destroy``/``vagrant up`` cycle.

2. **Configure sudo**: grants passwordless sudo to the vagrant user.

3. **Hyper-V daemons**: conditionally installs Hyper-V daemons if running on Hyper-V (not
   applicable for VirtualBox builds).


Differences from Rocky Linux kickstart
---------------------------------------

.. list-table::
   :header-rows: 1
   :widths: 25 40 35

   * - Feature
     - Rocky (kickstart)
     - Ubuntu (cloud-init)
   * - Installer
     - Anaconda
     - Subiquity (autoinstall)
   * - Format
     - INI-like directives
     - YAML
   * - Partitioning
     - Explicit (ext4, single part)
     - Default (ext4 with LVM by default)
   * - Packages
     - ``%packages`` section
     - ``packages`` key (not shown -- uses defaults)
   * - Post-install
     - ``%post`` script
     - ``late-commands`` list
   * - File location
     - Served via HTTP (kickstart URL)
     - Served as cloud-init NoCloud data source


Customizations in this repository
---------------------------------

The shared ``http/ubuntu/user-data`` (used by Ubuntu 24.04 and 26.04) differs from the
upstream Bento file:

- ``storage.layout: direct`` -- a plain partition layout with an ext4 root, no LVM
- ``source.id: ubuntu-server-minimal`` and ``kernel.package: linux-generic``
- An extended ``packages`` list that mirrors the Rocky Linux tool set (vim, git, jq, tree,
  tmux, htop, tcpdump, traceroute, mtr, net-tools, nfs-common, bash-completion, and others)
- ``updates: security`` and a ``late-commands`` step that adds password-less sudo for
  ``vagrant`` and the netplan ``dhcp-identifier: mac`` fix

Ubuntu 20.04 uses its own copy in ``http/ubuntu-focal/user-data`` without the ``source``
and ``kernel`` keys, which focal's older Subiquity rejects (see :doc:`/boxes/ubuntu-2004`).
The modern CLI tools, shell environment and sysctl settings are added later by
``scripts/ubuntu/shell_environment.sh``.


Related pages
-------------

- :doc:`kickstart` -- Rocky Linux kickstart (fully customized)
- :doc:`/boxes/ubuntu-2004` -- Ubuntu 20.04 box status (focal-specific autoinstall)
- :doc:`/boxes/ubuntu-2204` -- Ubuntu 22.04 box status
- :doc:`/boxes/ubuntu-2404` -- Ubuntu 24.04 box status
- :doc:`/boxes/ubuntu-2604` -- Ubuntu 26.04 box status
