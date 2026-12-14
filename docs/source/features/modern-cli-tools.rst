Modern CLI Tools
================

Every box ships with a curated set of modern CLI tools that make the terminal experience
pleasant and productive. These are installed by ``scripts/rhel/shell_environment.sh``.


Tool inventory
--------------

.. list-table::
   :header-rows: 1
   :widths: 15 15 15 55

   * - Tool
     - Source
     - Size
     - Description
   * - **bat**
     - EPEL
     - ~5 MB
     - A ``cat`` clone with syntax highlighting, line numbers, and Git integration.
       Aliased as ``cat`` with ``--paging=never --style=plain`` for seamless replacement.
   * - **eza**
     - GitHub
     - ~2 MB
     - Modern replacement for ``ls`` with colors, Git awareness, and tree view.
       Aliased as ``ls``, ``ll`` (``eza -la``), ``la`` (``eza -a``), and ``tree``
       (``eza --tree``).
   * - **btop**
     - EPEL
     - ~2 MB
     - Resource monitor with CPU, memory, disk, and network graphs. A modern
       alternative to ``top`` and ``htop`` with mouse support and themes.
   * - **ncdu**
     - EPEL
     - ~200 KB
     - NCurses Disk Usage analyzer. Interactive ``du`` replacement that lets you
       browse directories by size and delete files.
   * - **fzf**
     - EPEL
     - ~3 MB
     - Fuzzy finder for the command line. Use it to search command history (Ctrl+R),
       find files, filter output, and more.
   * - **termshark**
     - GitHub
     - ~30 MB
     - Terminal-based Wireshark. Captures and analyzes network packets in the
       terminal using a familiar Wireshark-like interface.
   * - **htop**
     - EPEL
     - ~300 KB
     - Interactive process viewer. Improvement over ``top`` with color output,
       mouse support, and easier process management.
   * - **tmux**
     - Base repo
     - ~1 MB
     - Terminal multiplexer. Run multiple terminal sessions inside one window,
       detach and reattach sessions. Installed via kickstart.
   * - **jq**
     - Base repo
     - ~200 KB
     - Command-line JSON processor. Parse, filter, and transform JSON data.
       Installed via kickstart.
   * - **tree**
     - Base repo
     - ~100 KB
     - Display directory structures as a tree. Installed via kickstart, aliased
       to ``eza --tree`` for colored output.
   * - **vim-enhanced**
     - Base repo
     - ~1.5 MB
     - Full-featured Vim editor with syntax highlighting, plugins support,
       and the complete feature set. Installed via kickstart.


Installation methods
--------------------

**EPEL packages** (bat, btop, ncdu, fzf, htop):

.. code-block:: bash

   dnf -y install epel-release
   dnf -y install bat btop ncdu fzf htop

These come from the Extra Packages for Enterprise Linux repository, which is the standard
source for community packages on RHEL-family distributions.

**GitHub binary releases** (eza, termshark):

These tools are not available in EPEL for RHEL 9, so they are downloaded directly from
GitHub releases:

.. code-block:: bash

   # eza
   EZA_VERSION=$(curl -s https://api.github.com/repos/eza-community/eza/releases/latest \
     | grep tag_name | cut -d '"' -f 4)
   curl -Lo /tmp/eza.tar.gz \
     "https://github.com/eza-community/eza/releases/download/${EZA_VERSION}/eza_x86_64-unknown-linux-gnu.tar.gz"
   tar xzf /tmp/eza.tar.gz -C /usr/local/bin/
   chmod +x /usr/local/bin/eza

   # termshark
   TSHARK_VERSION=$(curl -s https://api.github.com/repos/gcla/termshark/releases/latest \
     | grep tag_name | cut -d '"' -f 4)
   curl -Lo /tmp/termshark.tar.gz \
     "https://github.com/gcla/termshark/releases/download/${TSHARK_VERSION}/termshark_${TSHARK_VERSION#v}_linux_x64.tar.gz"
   tar xzf /tmp/termshark.tar.gz -C /tmp/
   cp /tmp/termshark_${TSHARK_VERSION#v}_linux_x64/termshark /usr/local/bin/
   chmod +x /usr/local/bin/termshark

**Kickstart packages** (tmux, jq, tree, vim-enhanced):

These are installed during the OS installation via the kickstart ``%packages`` section:

.. code-block:: text

   tmux
   jq
   tree
   vim-enhanced


Aliases
-------

The following aliases are configured in ``/etc/profile.d/vagrant-aliases.sh``:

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

These aliases are system-wide (in ``/etc/profile.d/``) so they apply to all users, including
the ``vagrant`` user and ``root``.

.. note::

   The ``cat`` alias uses ``bat --paging=never --style=plain`` so it behaves like a drop-in
   replacement for ``cat``. To use bat with full features (syntax highlighting, line numbers,
   paging), call ``bat`` directly instead of ``cat``.


Verification
------------

After building, verify all tools are installed:

.. code-block:: bash

   bat --version
   eza --version
   btop --version
   ncdu --version
   fzf --version
   termshark --version
   htop --version
   tmux -V
   jq --version
   tree --version
   vim --version | head -1


Related pages
-------------

- :doc:`shell-environment` -- prompt, aliases, history, MOTD configuration
- :doc:`/scripts/shell-environment` -- full script walkthrough
