Shell Environment
=================

Every box ships with a carefully configured shell environment that makes the terminal
immediately productive. All settings are system-wide via ``/etc/profile.d/`` scripts.


Colored prompt
--------------

A colored Bash prompt is installed to ``/etc/profile.d/vagrant-prompt.sh``:

.. code-block:: bash

   PS1='\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '

This produces:

.. code-block:: text

   vagrant@vagrant:~$

Where:

- ``vagrant@vagrant`` is bold green
- ``:`` is default color
- ``~`` (working directory) is bold blue
- ``$`` is default color

The colors make it easy to distinguish the prompt from command output, especially when
scrolling through terminal history.


Aliases
-------

Modern tool aliases are installed to ``/etc/profile.d/vagrant-aliases.sh``:

.. code-block:: bash

   # Modern replacements
   alias cat='bat --paging=never --style=plain'
   alias ls='eza'
   alias ll='eza -la'
   alias la='eza -a'
   alias tree='eza --tree'

   # Colorized defaults
   alias grep='grep --color=auto'
   alias df='df -h'
   alias free='free -h'

These aliases mean you get the benefits of modern tools without changing your muscle memory.
Type ``ls`` and get colorized ``eza`` output. Type ``cat`` and get ``bat`` with syntax
highlighting (plain style, no paging).

See :doc:`modern-cli-tools` for details on each tool.


History improvements
--------------------

Bash history is enhanced via ``/etc/profile.d/vagrant-history.sh``:

.. code-block:: bash

   export HISTTIMEFORMAT="%F %T "
   export HISTSIZE=10000
   export HISTFILESIZE=20000

This gives you:

- **Timestamps**: every history entry shows when the command was run (``2024-01-15 14:30:22``).
  Invaluable for debugging ("when did I run that command?").
- **Larger history**: 10,000 commands in memory, 20,000 on disk (default is 500/1000).


MOTD (Message of the Day)
--------------------------

A dynamic MOTD is installed to ``/etc/profile.d/vagrant-motd.sh``:

.. code-block:: bash

   echo ""
   echo "  OS:       $(cat /etc/redhat-release 2>/dev/null || ...)"
   echo "  Hostname: $(hostname)"
   echo "  IP:       $(hostname -I | awk '{print $1}')"
   echo "  Disk:     $(df -h / | awk 'NR==2{print $3 " / " $2 " (" $5 " used)"}')"
   echo "  Uptime:   $(uptime -p)"
   echo ""

On every login, you see:

.. code-block:: text

     OS:       Rocky Linux release 9.5 (Blue Onyx)
     Hostname: vagrant
     IP:       10.0.2.15
     Disk:     1.8G / 63G (3% used)
     Uptime:   up 5 minutes

This is in addition to the static Bento MOTD installed by ``motd.sh``.


Journal size limit
------------------

The systemd journal is capped at 50 MB to prevent disk growth:

.. code-block:: ini

   # /etc/systemd/journald.conf.d/size.conf
   [Journal]
   SystemMaxUse=50M

Without this limit, the journal can grow to 4 GB (10% of filesystem by default). In a 64 GB
VM, that is a significant waste of space. The 50 MB cap keeps enough history for debugging
while preventing runaway growth.


Kernel parameters (sysctl)
--------------------------

Lab-specific kernel parameters are set in ``/etc/sysctl.d/99-vagrant-lab.conf``:

.. code-block:: ini

   # No swap -- tell kernel to never try
   vm.swappiness=0
   # Disable IPv6 (already disabled in kickstart, ensure it stays off)
   net.ipv6.conf.all.disable_ipv6=1
   net.ipv6.conf.default.disable_ipv6=1

- **vm.swappiness=0**: since there is no swap partition, this tells the kernel not to attempt
  swapping. Without this, the kernel might try to swap and get I/O errors.
- **IPv6 disabled**: lab environments rarely need IPv6, and disabling it reduces network
  complexity and speeds up DNS resolution.


Auto-updates disabled
---------------------

Automatic updates are disabled to prevent unexpected changes during lab work:

.. code-block:: bash

   systemctl disable dnf-automatic.timer 2>/dev/null || true
   systemctl disable dnf-automatic-install.timer 2>/dev/null || true

In a lab environment, you want full control over when packages are updated. Automatic updates
can break running experiments, change package versions, or consume bandwidth during
demonstrations.


cachefilesd enabled
-------------------

The ``cachefilesd`` service is enabled for NFS performance:

.. code-block:: bash

   systemctl enable cachefilesd 2>/dev/null || true

This is useful when the VM mounts NFS shares from the host or other VMs. ``cachefilesd``
caches NFS data locally to reduce network traffic and improve read performance.


Configuration file locations
----------------------------

All shell environment files are in ``/etc/profile.d/``:

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - File
     - Purpose
   * - ``/etc/profile.d/vagrant-prompt.sh``
     - Colored Bash prompt
   * - ``/etc/profile.d/vagrant-aliases.sh``
     - Modern tool aliases
   * - ``/etc/profile.d/vagrant-history.sh``
     - History timestamps and size
   * - ``/etc/profile.d/vagrant-motd.sh``
     - Dynamic system info on login
   * - ``/etc/systemd/journald.conf.d/size.conf``
     - Journal size limit
   * - ``/etc/sysctl.d/99-vagrant-lab.conf``
     - Kernel parameters


Related pages
-------------

- :doc:`modern-cli-tools` -- details on each installed tool
- :doc:`system-configuration` -- SELinux, firewall, kernel headers
- :doc:`/scripts/shell-environment` -- full script walkthrough
