Kickstart Configuration (ks.cfg)
================================

The kickstart file automates the Rocky Linux installation. Every directive is explained below.


Full kickstart file
-------------------

.. literalinclude:: ../../../packer_templates/http/rhel/ks.cfg
   :language: cfg
   :caption: http/rhel/ks.cfg -- Rocky Linux 9 kickstart
   :linenos:


Line-by-line explanation
------------------------

System configuration
~~~~~~~~~~~~~~~~~~~~

``lang en_US.UTF-8``
   Sets the system language to US English with UTF-8 encoding.

``keyboard us``
   Sets the keyboard layout to US English.

``network --bootproto=dhcp --noipv6 --onboot=on --activate``
   Configures networking:

   - ``--bootproto=dhcp``: use DHCP for IP address assignment
   - ``--noipv6``: disable IPv6 (reduces complexity in lab environments)
   - ``--onboot=on``: activate the interface at boot
   - ``--activate``: activate during installation (needed for package downloads)

``rootpw --plaintext vagrant``
   Sets the root password to ``vagrant`` in plaintext. This is standard for Vagrant boxes
   and is not a security concern because the box is for local lab use only.

``firewall --disabled``
   Disables the firewall entirely. See :doc:`/features/system-configuration` for rationale.

``selinux --permissive``
   Sets SELinux to permissive mode (logs violations but does not enforce).
   See :doc:`/features/system-configuration` for rationale.

``timezone UTC``
   Sets the timezone to UTC. Lab VMs should use UTC to avoid timezone confusion when
   correlating logs across machines.

``bootloader --timeout=0 --location=mbr --append="console=tty0 console=ttyS0,115200n8 no_timer_check"``
   Configures the GRUB bootloader:

   - ``--timeout=0``: no GRUB menu delay (overridden to 1 second by ``cleanup_dnf.sh``)
   - ``--location=mbr``: install GRUB in the Master Boot Record on BIOS firmware; under
     EFI (the template default) Anaconda installs GRUB to the EFI System Partition
   - ``--append``: kernel command line arguments:
     - ``console=tty0``: primary console on virtual terminal
     - ``console=ttyS0,115200n8``: serial console for Packer to see boot messages
     - ``no_timer_check``: skip timer calibration (faster boot in VMs)

``skipx``
   Do not install or configure the X Window System (graphical desktop). This is a server/CLI
   box.

``zerombr``
   Clear any existing MBR data. Required for clean partition creation.

``clearpart --all --initlabel``
   Remove all existing partitions and create a new disk label. ``--initlabel`` creates the
   default label for the platform (GPT on EFI).

``reqpart``
   Add the partition the platform requires to boot -- the EFI System Partition on EFI
   firmware, or a ``biosboot`` partition on BIOS with GPT. Without it, current Anaconda
   reports "Kickstart insufficient" for a lone root partition.

``part / --fstype=ext4 --grow --size=1``
   Create a single root partition:

   - ``--fstype=ext4``: use ext4 filesystem (overriding RHEL default XFS)
   - ``--grow``: expand to fill all available disk space
   - ``--size=1``: minimum size 1 MB (``--grow`` takes it to maximum)

   This creates a single partition with no separate ``/boot``, no swap, and no LVM.
   See :doc:`/features/ext4-filesystem` for rationale.

``firstboot --disabled``
   Disable the firstboot setup wizard.

``reboot --eject``
   Reboot after installation and eject the install media.

``user --name=vagrant --plaintext --password vagrant``
   Create the ``vagrant`` user with password ``vagrant``.

``services --enabled=sshd``
   Enable the SSH daemon at boot.


Addon section
~~~~~~~~~~~~~

.. code-block:: cfg

   %addon com_redhat_kdump --disable
   %end

Disables the kernel crash dump service (kdump). Lab VMs do not need crash dumps, and kdump
reserves memory that would otherwise be available to the VM.


Packages section
~~~~~~~~~~~~~~~~

.. code-block:: cfg

   %packages --ignoremissing
   @^minimal-environment
   @core
   openssh-clients
   sudo
   ...
   %end

``--ignoremissing``
   Continue if a package is not found in any repository.

``@^minimal-environment``
   Install the minimal server environment group (smallest RHEL install).

``@core``
   Include the core package group.

Individual packages:

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Package
     - Purpose
   * - ``openssh-clients``
     - SSH client tools (scp, sftp) for file transfers
   * - ``sudo``
     - Privilege escalation for the vagrant user
   * - ``wget``, ``curl``
     - HTTP download tools
   * - ``tar``, ``bzip2``
     - Archive utilities (needed for Guest Additions install)
   * - ``rsync``
     - Efficient file synchronization
   * - ``nfs-utils``
     - NFS client for Vagrant synced folders
   * - ``net-tools``
     - Legacy networking tools (ifconfig, netstat)
   * - ``bind-utils``
     - DNS utilities (dig, nslookup, host)
   * - ``vim-enhanced``
     - Full Vim editor with syntax highlighting
   * - ``bash-completion``
     - Tab completion for bash commands
   * - ``tmux``
     - Terminal multiplexer
   * - ``tcpdump``
     - Network packet capture
   * - ``traceroute``
     - Network path tracing
   * - ``telnet``
     - TCP connection testing
   * - ``mtr``
     - Combined ping and traceroute
   * - ``lsof``
     - List open files
   * - ``strace``
     - System call tracer
   * - ``sysstat``
     - System performance tools (sar, iostat, mpstat)
   * - ``tree``
     - Directory tree display
   * - ``jq``
     - JSON processor
   * - ``deltarpm``
     - Delta RPM support for faster updates
   * - ``dnf-utils``
     - DNF plugin utilities
   * - ``git``
     - Version control
   * - ``python3-pip``
     - Python package manager (for Ansible, etc.)
   * - ``glibc-langpack-en``
     - English locale data
   * - ``cachefilesd``
     - NFS local caching daemon

Excluded packages (with ``-`` prefix):

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Package
     - Reason for exclusion
   * - ``dracut-config-rescue``
     - Rescue mode not needed in disposable VMs
   * - ``fprintd-pam``
     - Fingerprint authentication not applicable
   * - ``intltool``
     - Internationalization tools not needed
   * - ``*firmware``
     - Hardware firmware blobs not needed in VMs (~200 MB saved)
   * - ``microcode_ctl``
     - CPU microcode not applicable in VMs
   * - ``plymouth*``
     - Graphical boot splash not needed (serial console)
   * - ``fedora-release-notes``
     - Release notes not needed
   * - ``mcelog``
     - Machine check exceptions not applicable in VMs
   * - ``smartmontools``
     - SMART monitoring not applicable for virtual disks
   * - ``usbutils``
     - USB tools not needed for headless VMs


Post-install section
~~~~~~~~~~~~~~~~~~~~

.. code-block:: cfg

   %post
   echo 'Defaults:vagrant !requiretty' > /etc/sudoers.d/vagrant
   echo '%vagrant ALL=(ALL) NOPASSWD: ALL' >> /etc/sudoers.d/vagrant
   chmod 440 /etc/sudoers.d/vagrant

Configures passwordless sudo for the vagrant user, which is required by Vagrant for
provisioning.

.. code-block:: cfg

   cat > /etc/systemd/network/99-dhcp-all.network << 'EOT'
   [Match]
   Name=*

   [Network]
   DHCP=yes
   LLMNR=no
   EOT

Configures systemd-networkd as a fallback for DHCP on all interfaces. LLMNR is disabled to
reduce network traffic.

.. code-block:: cfg

   if [ $(virt-what) == "hyperv" ]; then
     dnf -y install hyperv-daemons cifs-utils
     ...
   fi

Conditionally installs Hyper-V daemons if running on Hyper-V (not applicable for VirtualBox
builds).


Comparison with upstream Rocky 8 kickstart
------------------------------------------

.. list-table::
   :header-rows: 1
   :widths: 25 35 40

   * - Directive
     - Rocky 8 (8ks.cfg)
     - Rocky 9 (ks.cfg, customized)
   * - SELinux
     - ``--enforcing``
     - ``--permissive``
   * - Firewall
     - ``--enabled --ssh``
     - ``--disabled``
   * - Partitioning
     - ``autopart --nohome --nolvm --noboot``
     - ``part / --fstype=ext4 --grow --size=1``
   * - Packages
     - ``@^server-product-environment``
     - ``@^minimal-environment``
   * - Package list
     - Basic (no CLI tools)
     - Extended (vim, tmux, jq, tree, git, etc.)


Related pages
-------------

- :doc:`/features/ext4-filesystem` -- why ext4 and single partition
- :doc:`/features/system-configuration` -- SELinux, firewall choices
- :doc:`cloud-init` -- Ubuntu equivalent
