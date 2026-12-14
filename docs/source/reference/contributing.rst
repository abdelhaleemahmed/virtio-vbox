Contributing
============

This page explains how to add a new operating system, modify the package list, or make
other changes to the project.


Adding a new Linux OS
---------------------

To add support for a new Linux distribution (e.g., Alma Linux, CentOS Stream):

**Step 1: Create the pkrvars file**

Create ``os_pkrvars/<os_name>/<os_name>-<version>-x86_64.pkrvars.hcl``:

.. code-block:: hcl

   os_name    = "almalinux"
   os_version = "9"
   os_arch    = "x86_64"

   iso_url      = "https://..."
   iso_checksum = "sha256:..."

   boot_command = [
     "<up><wait><tab> inst.text inst.ks=http://{{ .HTTPIP }}:{{ .HTTPPort }}/rhel/ks.cfg<enter>"
   ]

   vbox_guest_os_type = "RedHat_64"
   # Optional overrides, e.g.:
   # vbox_firmware = "bios"   # default is "efi"
   # memory        = 4096     # default is 3072 for Linux

**Step 2: Create or reuse a kickstart file**

If the OS uses Anaconda (RHEL family), you can likely reuse ``http/rhel/ks.cfg``. If it
uses a different installer (Debian, cloud-init), create a new file under ``http/<os>/``.

**Step 3: Create OS-specific scripts (if needed)**

If the OS uses ``dnf``, the existing ``scripts/rhel/shell_environment.sh`` and
``scripts/rhel/cleanup_dnf.sh`` may work. For ``apt``-based systems, create new scripts
under ``scripts/<os>/``.

**Step 4: Update the builder script list**

In ``pkr-builder.pkr.hcl``, add the new OS to the ``scripts`` local:

.. code-block:: hcl

   var.os_name == "almalinux" ? [
     "${path.root}/scripts/rhel/shell_environment.sh",
     "${path.root}/scripts/rhel/cleanup_dnf.sh"
   ] : ...

**Step 5: Build and test**

.. code-block:: bash

   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/almalinux/almalinux-9-x86_64.pkrvars.hcl" \
     .

**Step 6: Run the verification checklist**

See :doc:`verification-checklist`.

**Step 7: Create documentation**

Create ``docs/source/boxes/<os_name>-<version>.rst`` and add it to ``index.rst``.


Adding a new Windows version
-----------------------------

**Step 1: Create the Autounattend.xml**

Place it in ``packer_templates/win_answer_files/<version>/Autounattend.xml``.

**Step 2: Create the pkrvars file**

.. code-block:: hcl

   os_name    = "windows"
   os_version = "11"
   os_arch    = "x86_64"
   is_windows = true

   iso_url      = "https://..."
   iso_checksum = "sha256:..."

   memory          = 4096
   disk_size       = 131072
   sources_enabled = ["source.virtualbox-iso.vm"]

**Step 3: Build and test**

.. code-block:: bash

   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/windows/windows-11-x86_64.pkrvars.hcl" \
     .


Modifying the package list
--------------------------

**To add a kickstart package** (installed during OS installation):

Edit ``packer_templates/http/rhel/ks.cfg`` and add the package name to the ``%packages``
section:

.. code-block:: cfg

   %packages --ignoremissing
   ...
   your-new-package
   %end

**To add an EPEL package** (installed during provisioning):

Edit ``packer_templates/scripts/rhel/shell_environment.sh`` and add to the dnf install line:

.. code-block:: bash

   dnf -y install bat btop ncdu fzf htop your-new-package

**To add a GitHub binary** (not in EPEL):

Add a download block to ``shell_environment.sh`` following the eza/termshark pattern:

.. code-block:: bash

   TOOL_VERSION=$(curl -s https://api.github.com/repos/OWNER/REPO/releases/latest \
     | grep tag_name | cut -d '"' -f 4)
   curl -Lo /tmp/tool.tar.gz "https://github.com/OWNER/REPO/releases/download/..."
   tar xzf /tmp/tool.tar.gz -C /usr/local/bin/
   chmod +x /usr/local/bin/tool
   rm -f /tmp/tool.tar.gz


Modifying shell environment
----------------------------

All shell environment files are in ``packer_templates/scripts/rhel/shell_environment.sh``:

- **Add an alias**: add to the ``/etc/profile.d/vagrant-aliases.sh`` heredoc
- **Change the prompt**: modify the ``PS1`` in ``/etc/profile.d/vagrant-prompt.sh``
- **Add a sysctl parameter**: add to ``/etc/sysctl.d/99-vagrant-lab.conf``
- **Change journal limit**: modify ``/etc/systemd/journald.conf.d/size.conf``


Modifying system configuration
-------------------------------

- **SELinux**: change ``selinux --permissive`` in the kickstart
- **Firewall**: change ``firewall --disabled`` in the kickstart
- **Boot mode**: change ``vbox_firmware`` in the pkrvars file and ``bootloader --location``
  in the kickstart
- **Disk size**: change ``disk_size`` in the pkrvars file or source block defaults
- **RAM**: change ``memory`` in the pkrvars file


Testing changes
---------------

After any change:

1. Run a full Packer build.
2. Add the box to Vagrant.
3. Create a VM and run the :doc:`verification-checklist`.
4. Verify the VDI conversion works (first ``vagrant up``).
5. Verify TRIM works (``sudo fstrim -v /``).

.. important::

   Do not test by modifying an existing VM. Always build from scratch to ensure
   reproducibility. This is the "research first, no trial-and-error" approach.


Keeping up with upstream Bento
-------------------------------

To pull upstream Bento changes:

.. code-block:: bash

   git remote add upstream https://github.com/chef/bento.git
   git fetch upstream
   git merge upstream/main

Resolve any conflicts in the customized files:

- ``packer_templates/http/rhel/ks.cfg``
- ``packer_templates/scripts/rhel/shell_environment.sh``
- ``packer_templates/scripts/rhel/cleanup_dnf.sh``
- ``packer_templates/vagrantfile-linux-virtualbox.template``

The non-customized files should merge cleanly.


Related pages
-------------

- :doc:`build-commands` -- all build command variants
- :doc:`verification-checklist` -- post-build testing
- :doc:`/architecture/repository-structure` -- file layout
