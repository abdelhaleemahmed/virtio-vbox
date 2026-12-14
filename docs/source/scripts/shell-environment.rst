shell_environment.sh
====================

This is one of two customized scripts. It installs modern CLI tools and configures the
shell environment.

**Path**: ``scripts/rhel/shell_environment.sh``

**Customized**: Yes (fully custom for this project)


Source code
-----------

.. literalinclude:: ../../../packer_templates/scripts/rhel/shell_environment.sh
   :language: bash
   :caption: scripts/rhel/shell_environment.sh
   :linenos:


Section-by-section walkthrough
------------------------------

EPEL packages (lines 3-7)
~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   dnf -y install epel-release
   dnf -y install bat btop ncdu fzf htop

First installs the EPEL repository configuration, then installs five tools from it:

- **bat**: syntax-highlighting cat replacement
- **btop**: modern resource monitor
- **ncdu**: interactive disk usage analyzer
- **fzf**: fuzzy finder
- **htop**: interactive process viewer


GitHub binary installs (lines 12-25)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**eza** (lines 13-17):

.. code-block:: bash

   EZA_VERSION=$(curl -s https://api.github.com/repos/eza-community/eza/releases/latest \
     | grep tag_name | cut -d '"' -f 4)
   curl -Lo /tmp/eza.tar.gz "https://github.com/eza-community/eza/releases/download/..."
   tar xzf /tmp/eza.tar.gz -C /usr/local/bin/
   chmod +x /usr/local/bin/eza

Downloads the latest eza release from GitHub. The version is auto-detected from the GitHub
API. The binary is placed in ``/usr/local/bin/`` which is on the default PATH.

**termshark** (lines 20-25):

.. code-block:: bash

   TSHARK_VERSION=$(curl -s https://api.github.com/repos/gcla/termshark/releases/latest \
     | grep tag_name | cut -d '"' -f 4)
   curl -Lo /tmp/termshark.tar.gz "https://github.com/gcla/termshark/releases/download/..."
   tar xzf /tmp/termshark.tar.gz -C /tmp/
   cp /tmp/termshark_.../termshark /usr/local/bin/
   chmod +x /usr/local/bin/termshark

Similar approach: downloads the latest release, extracts the binary to ``/usr/local/bin/``.


Colored prompt (lines 30-36)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   cat > /etc/profile.d/vagrant-prompt.sh << 'PROMPT'
   if [ "$PS1" ]; then
     PS1='\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
   fi
   PROMPT

Creates a system-wide profile script that sets the prompt for all interactive shells.
The ``if [ "$PS1" ]`` guard ensures it only runs in interactive sessions.

Colors: green for user@host, blue for directory, default for ``$``.


Aliases (lines 41-54)
~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   cat > /etc/profile.d/vagrant-aliases.sh << 'ALIASES'
   alias cat='bat --paging=never --style=plain'
   alias ls='eza'
   alias ll='eza -la'
   alias la='eza -a'
   alias tree='eza --tree'
   alias grep='grep --color=auto'
   alias df='df -h'
   alias free='free -h'
   ALIASES

System-wide aliases that:

- Replace ``cat`` with ``bat`` (plain style, no paging -- acts like drop-in replacement)
- Replace ``ls`` with ``eza`` (colorized, Git-aware)
- Add ``ll``, ``la``, ``tree`` shortcuts
- Add human-readable defaults for ``df`` and ``free``
- Enable color for ``grep``


History improvements (lines 59-64)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   cat > /etc/profile.d/vagrant-history.sh << 'HISTORY'
   export HISTTIMEFORMAT="%F %T "
   export HISTSIZE=10000
   export HISTFILESIZE=20000
   HISTORY

- ``HISTTIMEFORMAT="%F %T "``: adds timestamps (``2024-01-15 14:30:22``) to ``history`` output
- ``HISTSIZE=10000``: keep 10,000 commands in memory (default 500)
- ``HISTFILESIZE=20000``: keep 20,000 commands on disk (default 1000)


MOTD (lines 69-78)
~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   cat > /etc/profile.d/vagrant-motd.sh << 'MOTD'
   echo ""
   echo "  OS:       $(cat /etc/redhat-release ...)"
   echo "  Hostname: $(hostname)"
   echo "  IP:       $(hostname -I | awk '{print $1}')"
   echo "  Disk:     $(df -h / | awk '...')"
   echo "  Uptime:   $(uptime -p)"
   echo ""
   MOTD

Displays dynamic system information on every login. This is separate from the static Bento
MOTD installed by ``motd.sh``.


Journal size limit (lines 83-87)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   mkdir -p /etc/systemd/journald.conf.d
   cat > /etc/systemd/journald.conf.d/size.conf << 'JOURNAL'
   [Journal]
   SystemMaxUse=50M
   JOURNAL

Caps the systemd journal at 50 MB. Without this, the journal can grow to 10% of the
filesystem (6.4 GB on a 64 GB disk).


Kernel parameters (lines 92-98)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   cat > /etc/sysctl.d/99-vagrant-lab.conf << 'SYSCTL'
   vm.swappiness=0
   net.ipv6.conf.all.disable_ipv6=1
   net.ipv6.conf.default.disable_ipv6=1
   SYSCTL

- ``vm.swappiness=0``: never attempt to swap (no swap partition exists)
- IPv6 disabled: reduces network complexity in labs


Auto-updates disabled (lines 103-104)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   systemctl disable dnf-automatic.timer 2>/dev/null || true
   systemctl disable dnf-automatic-install.timer 2>/dev/null || true

Prevents unexpected package updates during lab work.


cachefilesd enabled (line 109)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   systemctl enable cachefilesd 2>/dev/null || true

Enables local caching for NFS mounts.


Related pages
-------------

- :doc:`/features/modern-cli-tools` -- tool descriptions and sizes
- :doc:`/features/shell-environment` -- shell configuration details
- :doc:`/features/system-configuration` -- system-level settings
