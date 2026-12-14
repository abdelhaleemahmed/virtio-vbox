Troubleshooting
===============

Common issues and their solutions.


Build failures
--------------

Packer times out waiting for SSH
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**Symptom**: Build hangs at "Waiting for SSH to become available..."

**Causes and solutions**:

1. **Boot command failed**: the kickstart URL was not correctly typed into the boot menu.

   - Run with ``-var 'headless=false'`` to watch the VirtualBox GUI.
   - Check that the boot command in the pkrvars file matches the ISO's boot menu.

2. **Kickstart HTTP server not reachable**: the VM cannot reach Packer's HTTP server.

   - Check that VirtualBox NAT networking is working.
   - Ensure ``--nat-localhostreachable1 on`` is set (it is in the vboxmanage commands).

3. **SSH not starting**: the OS installed but SSH did not start.

   - Verify ``services --enabled=sshd`` in the kickstart.
   - Check the serial console output in Packer's log for installation errors.

4. **Firewall blocking SSH**: unlikely with ``firewall --disabled`` but check if the
   kickstart was modified.


Guest Additions compilation fails
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**Symptom**: ``Cannot find vbox kernel module. Installation unsuccessful!``

**Causes and solutions**:

1. **Kernel mismatch**: kernel-devel does not match the running kernel.

   - Ensure ``update_packages.sh`` runs and reboots before ``build_tools.sh``.
   - Check that ``build_tools.sh`` installs kernel-devel after the kernel update.

2. **Missing dependencies**: gcc, make, or perl not installed.

   - Check ``build_tools.sh`` output in the Packer log.

3. **VirtualBox version mismatch**: rare, but the GA version must match VirtualBox.

   - Update VirtualBox to the latest version.
   - Run ``packer init -upgrade .`` to update the VirtualBox plugin.


Build succeeds but box is too large
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**Symptom**: Box file is larger than expected (>1.5 GB for Rocky 9).

**Causes and solutions**:

1. **minimize.sh did not run**: check the Packer log for errors in the minimize step.
2. **Package cache not cleaned**: verify ``cleanup_dnf.sh`` ran ``dnf clean all``.
3. **Logs not truncated**: verify ``cleanup_dnf.sh`` truncated log files.


VDI conversion issues
---------------------

Conversion does not happen
~~~~~~~~~~~~~~~~~~~~~~~~~~~

**Symptom**: After ``vagrant up``, the disk is still VMDK.

**Causes and solutions**:

1. **Trigger did not fire**: check ``vagrant up`` output for the trigger name.
2. **VBoxManage not in PATH**: the trigger calls ``VBoxManage`` directly.
3. **Disk regex mismatch**: the trigger searches for ``-(0-0)"=.*\.(vmdk|vdi)``. If the
   VirtualBox output format changed, the regex may not match.

   - Run ``VBoxManage showvminfo "VM_ID" --machinereadable`` and look for the disk line.

4. **on_error = :continue**: the trigger silently continues on errors. Check for error
   messages in the ``vagrant up`` output.


Conversion fails with "medium locked"
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**Symptom**: ``clonemedium`` or ``closemedium`` fails with a locking error.

**Solutions**:

1. Ensure the VM is fully powered off before conversion.
2. Wait longer (increase the ``sleep(3)`` in the trigger).
3. Close VirtualBox Manager GUI if it is open (it can hold locks).


VM issues
---------

No network after boot
~~~~~~~~~~~~~~~~~~~~~

**Symptom**: ``vagrant ssh`` fails, VM has no IP address.

**Solutions**:

1. Check VirtualBox network settings: ``VBoxManage showvminfo "VM" | grep NIC``.
2. Inside the VM (via VirtualBox console): ``ip addr``, ``systemctl status NetworkManager``.
3. Verify the kickstart has ``network --bootproto=dhcp --onboot=on --activate``.


Guest Additions broken after kernel update
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**Symptom**: Shared folders or clipboard stop working after ``dnf update``.

**Solutions**:

If kernel-devel and kernel-headers are present (which they should be):

.. code-block:: bash

   sudo /sbin/rcvboxadd setup
   sudo reboot

If they are not present:

.. code-block:: bash

   sudo dnf install kernel-devel kernel-headers
   sudo /sbin/rcvboxadd setup
   sudo reboot


fstrim reports 0 bytes trimmed
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

**Symptom**: ``sudo fstrim -v /`` reports ``0 bytes trimmed``.

**Causes**:

1. **Disk is not VDI**: TRIM only works with VDI format.
2. **Discard not enabled**: check ``VBoxManage showvminfo`` for ``discard="on"``.
3. **No free space to trim**: all blocks are currently in use.
4. **Already trimmed**: if fstrim ran recently, there may be nothing new to trim.


Packer plugin issues
--------------------

Plugin not found
~~~~~~~~~~~~~~~~

**Symptom**: ``Error: Unrecognized remote plugin message``

**Solution**:

.. code-block:: bash

   packer init -upgrade .


Plugin version conflict
~~~~~~~~~~~~~~~~~~~~~~~

**Symptom**: ``Error: incompatible plugin version``

**Solution**:

.. code-block:: bash

   # Remove cached plugins
   rm -rf ~/.config/packer/plugins/  # Linux/macOS
   # or
   rm -rf %APPDATA%\packer\plugins\  # Windows

   # Reinstall
   packer init -upgrade .


General debugging
-----------------

Enable Packer debug logging
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. code-block:: bash

   # Linux/macOS
   PACKER_LOG=1 packer build ...

   # Windows PowerShell
   $env:PACKER_LOG=1
   packer build ...

   # Save to file
   PACKER_LOG=1 PACKER_LOG_PATH=packer.log packer build ...


Check VirtualBox logs
~~~~~~~~~~~~~~~~~~~~~

VirtualBox logs are stored in the VM directory:

.. code-block:: text

   ~/VirtualBox VMs/<vm_name>/Logs/VBox.log

These logs contain detailed information about hardware emulation, disk I/O, and guest
interactions.


Related pages
-------------

- :doc:`build-commands` -- correct command syntax
- :doc:`verification-checklist` -- post-build verification
- :doc:`/features/vdi-conversion` -- VDI trigger details
