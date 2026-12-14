Verification Checklist
======================

Run these checks after every build to confirm the box is correctly configured.


Linux checks (23 items)
-----------------------

Run these inside the VM after ``vagrant ssh``:


1. Filesystem and disk
~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   # 1. Filesystem type is ext4
   df -Th /
   # Expected: Type = ext4

   # 2. Single root partition, no swap
   lsblk
   # Expected: one disk with an ext4 root partition (plus the EFI System
   # Partition on EFI boxes), no [SWAP]

   # 3. No LVM
   lvs 2>/dev/null || echo "No LVM (expected)"
   # Expected: no output or command not found

   # 4. Firmware type
   [ -d /sys/firmware/efi ] && echo "EFI" || echo "BIOS"
   # Expected: EFI (BIOS on the Ubuntu 20.04 and 24.04 boxes)

   # 5. Disk size is ~64 GB
   lsblk -b | grep -E "vda |sda "
   # Expected: ~68719476736 bytes (64 GiB)


2. TRIM and discard
~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   # 6. fstrim.timer is active
   sudo systemctl is-enabled fstrim.timer
   # Expected: enabled

   # 7. fstrim works
   sudo fstrim -v /
   # Expected: reports bytes trimmed (non-zero on fresh VM)

   # 8. Disk is marked non-rotational (run from host)
   # VBoxManage showvminfo "VM_NAME" --machinereadable | grep -i discard
   # Expected: discard="on"


3. CLI tools
~~~~~~~~~~~~~

.. code-block:: bash

   # 9. bat
   bat --version
   # Expected: bat X.Y.Z

   # 10. eza
   eza --version
   # Expected: eza - A modern, maintained replacement for ls

   # 11. btop
   btop --version
   # Expected: btop version: X.Y.Z

   # 12. ncdu
   ncdu --version
   # Expected: ncdu X.Y

   # 13. fzf
   fzf --version
   # Expected: X.Y.Z

   # 14. termshark
   termshark --version
   # Expected: termshark vX.Y.Z

   # 15. htop
   htop --version
   # Expected: htop X.Y.Z

   # 16. tmux
   tmux -V
   # Expected: tmux X.Y

   # 17. jq
   jq --version
   # Expected: jq-X.Y

   # 18. tree
   tree --version
   # Expected: tree vX.Y.Z

   # 19. vim
   vim --version | head -1
   # Expected: VIM - Vi IMproved X.Y


4. Shell environment
~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   # 20. Aliases active
   alias | grep -E "cat=|ls="
   # Expected: alias cat='bat --paging=never --style=plain'
   #           alias ls='eza'

   # 21. History timestamps
   echo $HISTTIMEFORMAT
   # Expected: %F %T


5. System configuration
~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   # 22. SELinux permissive
   getenforce
   # Expected: Permissive

   # 23. Firewall disabled
   sudo firewall-cmd --state 2>&1
   # Expected: not running

   # 24. kernel-devel present
   rpm -q kernel-devel
   # Expected: kernel-devel-X.Y.Z

   # 25. kernel-headers present
   rpm -q kernel-headers
   # Expected: kernel-headers-X.Y.Z

   # 26. Journal size capped
   journalctl --disk-usage
   # Expected: <= 50.0M


Windows checks (3 items)
------------------------

Run these in PowerShell inside the Windows 10 and Windows Server 2022 boxes:

.. code-block:: powershell

   # 1. Windows Updates installed
   Get-HotFix | Select-Object -Last 5

   # 2. Remote Desktop enabled
   Get-ItemProperty -Path "HKLM:\System\CurrentControlSet\Control\Terminal Server" -Name fDenyTSConnections
   # Expected: fDenyTSConnections = 0

   # 3. Windows Defender disabled
   Get-MpPreference | Select-Object DisableRealtimeMonitoring
   # Expected: DisableRealtimeMonitoring = True


Quick verification script
-------------------------

Copy and paste this one-liner to run all Linux checks at once:

.. code-block:: bash

   echo "=== Filesystem ===" && df -Th / | tail -1 && \
   echo "=== Partitions ===" && lsblk && \
   echo "=== Boot mode ===" && ([ -d /sys/firmware/efi ] && echo "EFI" || echo "BIOS") && \
   echo "=== fstrim ===" && sudo systemctl is-enabled fstrim.timer && \
   echo "=== Tools ===" && \
   bat --version 2>&1 | head -1 && \
   eza --version 2>&1 | head -1 && \
   btop --version 2>&1 | head -1 && \
   ncdu --version 2>&1 | head -1 && \
   fzf --version 2>&1 | head -1 && \
   termshark --version 2>&1 | head -1 && \
   htop --version 2>&1 | head -1 && \
   tmux -V 2>&1 && \
   jq --version 2>&1 && \
   tree --version 2>&1 | head -1 && \
   vim --version 2>&1 | head -1 && \
   echo "=== SELinux ===" && getenforce && \
   echo "=== Firewall ===" && (sudo firewall-cmd --state 2>&1 || true) && \
   echo "=== Kernel dev ===" && rpm -q kernel-devel kernel-headers && \
   echo "=== Journal ===" && journalctl --disk-usage && \
   echo "=== ALL CHECKS COMPLETE ==="


Related pages
-------------

- :doc:`/getting-started/quickstart` -- build and test walkthrough
- :doc:`troubleshooting` -- when checks fail
- :doc:`/boxes/rocky-linux-9` -- Rocky 9 specific details
