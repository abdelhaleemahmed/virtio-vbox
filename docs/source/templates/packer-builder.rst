Packer Builder (pkr-builder.pkr.hcl)
=====================================

The builder file defines the build pipeline: which scripts run, in what order, and how the
final box is packaged.


File structure
--------------

.. literalinclude:: ../../../packer_templates/pkr-builder.pkr.hcl
   :language: hcl
   :lines: 1-93
   :caption: Local variables and script lists


Script lists
------------

The builder defines three script lists:

**common_scripts** (lines 2-10)

These run for every Linux build, regardless of OS family:

1. ``motd.sh`` -- Bento MOTD banner
2. ``vagrant.sh`` -- Vagrant SSH key
3. ``sshd.sh`` -- SSH hardening
4. ``guest_tools_virtualbox.sh`` -- Guest Additions (runs only for VirtualBox builds)
5. ``guest_tools_vmware.sh`` -- VMware Tools (skipped for VirtualBox)
6. ``guest_tools_parallels.sh`` -- Parallels Tools (skipped for VirtualBox)
7. ``guest_tools_qemu.sh`` -- QEMU Guest Agent (skipped for VirtualBox)

**scripts** (OS-specific, lines 11-72)

For RHEL-family (Rocky Linux), these are:

1. ``shell_environment.sh`` -- CLI tools, prompt, aliases, sysctl
2. ``cleanup_dnf.sh`` -- cleanup, fstrim, old kernels

**Environment variables** (lines 73-86)

Every script receives:

- ``HOME_DIR=/home/vagrant``
- ``http_proxy``, ``https_proxy``, ``no_proxy`` (from host environment)


Build block
-----------

The ``build`` block defines the provisioner execution order:

.. literalinclude:: ../../../packer_templates/pkr-builder.pkr.hcl
   :language: hcl
   :lines: 96-170
   :caption: Linux provisioners

Each shell provisioner block has:

- ``expect_disconnect = true``: Packer expects the VM to reboot
- ``pause_before = "10s"``: wait 10 seconds before starting the script (allows SSH to settle)
- ``pause_after = "10s"``: wait 10 seconds after reboot for SSH to come back
- ``valid_exit_codes = [0, 143]``: accept success (0) or SIGTERM (143, from reboot)
- ``except``: conditionally skip based on OS type (Linux provisioners skip for Windows and
  vice versa)

The execute command:

.. code-block:: bash

   echo 'vagrant' | sudo -S -E sh -eux '/path/to/script.sh'

Flags: ``-S`` (read password from stdin), ``-E`` (preserve environment), ``-e`` (exit on
error), ``-u`` (unset variables are errors), ``-x`` (trace commands).


Windows provisioners
--------------------

.. literalinclude:: ../../../packer_templates/pkr-builder.pkr.hcl
   :language: hcl
   :lines: 172-223
   :caption: Windows provisioners

Windows builds use:

- ``powershell`` provisioners for configuration scripts
- ``windows-restart`` provisioners between steps
- ``windows-update`` provisioner to install Windows Updates
- ``elevated_user`` / ``elevated_password`` for admin access

These are skipped for Linux builds via the ``except`` clause.


Post-processors
---------------

.. literalinclude:: ../../../packer_templates/pkr-builder.pkr.hcl
   :language: hcl
   :lines: 225-244
   :caption: Post-processors

The ``vagrant`` post-processor:

- **compression_level = 9**: maximum compression for smaller box files
- **output**: ``builds/build_complete/{os}-{version}-{arch}.{provider}.box``
- **vagrantfile_template**: embeds the Vagrantfile template (with VDI trigger) into the box

The ``utm-vagrant`` post-processor handles UTM builds separately (not used in this project).


How the except clause works
---------------------------

Every provisioner uses ``except`` to run only for the appropriate OS type:

.. code-block:: hcl

   # Linux provisioners skip Windows builds
   except = var.is_windows ? local.source_names : null

   # Windows provisioners skip Linux builds
   except = var.is_windows ? null : local.source_names

When ``except`` is ``null``, the provisioner runs. When it contains source names, those
sources are excluded.


Related pages
-------------

- :doc:`packer-sources` -- source block configuration
- :doc:`packer-variables` -- variable declarations
- :doc:`/scripts/overview` -- script execution details
- :doc:`vagrantfile` -- Vagrantfile template with VDI trigger
