Known Issues and Limitations
============================

This page documents known behavior, limitations, and edge cases in our custom Bento
boxes. These are not bugs -- they are expected behavior that users should be aware of.

.. contents:: On this page
   :local:
   :depth: 2


VDI Conversion on First Boot
-----------------------------

**Symptom:** The first ``vagrant up`` after importing a box takes approximately 60
seconds longer than expected before the VM becomes accessible.

**Cause:** VirtualBox OVF format only supports VMDK disk images. Our ``.box`` files
contain a VMDK, and a Vagrant trigger automatically converts it to VDI format on
first boot using ``VBoxManage clonemedium``.

**Impact:** One-time delay of ~60 seconds on the very first ``vagrant up``. All
subsequent boots (``vagrant halt`` then ``vagrant up``, or ``vagrant reload``) are
normal speed because the VDI is already in place.

**Workaround:** None needed. This is by design. The conversion is fully automatic
and only runs once per VM instance.


Guest Additions Kernel Rebuild
------------------------------

**Symptom:** If the ``vagrant-vbguest`` plugin is installed and the host VirtualBox
version is updated, the plugin may attempt to recompile Guest Additions inside the VM
during ``vagrant up``.

**Cause:** The ``vagrant-vbguest`` plugin detects a version mismatch between the
host VirtualBox and the Guest Additions installed in the box. It then tries to
compile new Guest Additions from source, which requires kernel headers.

**Impact:** Provisioning takes several extra minutes while Guest Additions are
recompiled. In rare cases, the compilation may fail if kernel headers are
incompatible.

**Workaround:** Our recommended Vagrantfile template disables auto-update:

.. code-block:: ruby

   if Vagrant.has_plugin?("vagrant-vbguest")
     config.vbguest.auto_update = false
   end

If you remove this block or override it, the ``kernel-devel`` and ``kernel-headers``
packages are present in the box to support recompilation.


Shared Folders Disabled by Default
-----------------------------------

**Symptom:** The ``/vagrant`` directory inside the VM is empty or does not exist. Files
from the host project directory are not visible inside the VM.

**Cause:** The default VirtualBox shared folder sync mechanism (``vboxsf``) is disabled
in our Vagrantfile template to prevent mount errors that can occur when Guest Additions
versions do not match perfectly.

**Impact:** No automatic file sharing between host and guest out of the box.

**Workaround:** Explicitly configure synced folders using ``rsync`` or ``NFS`` type:

.. code-block:: ruby

   # Rsync (works on all host operating systems)
   config.vm.synced_folder "./src", "/home/vagrant/src", type: "rsync"

   # NFS (macOS and Linux hosts only)
   config.vm.synced_folder "./src", "/home/vagrant/src", type: "nfs"

See :doc:`reference/examples` for complete synced folder examples.


HCL Syntax Highlighting in Documentation
-----------------------------------------

**Symptom:** Sphinx build output shows warnings like::

   WARNING: Could not lex literal_block as "hcl". Highlighting skipped.

**Cause:** Pygments (the syntax highlighter used by Sphinx) does not fully support
HashiCorp Configuration Language (HCL) syntax. Packer template code blocks using
``.. code-block:: hcl`` trigger this warning.

**Impact:** Cosmetic only. The code blocks render correctly but without syntax
highlighting. The documentation builds successfully.

**Workaround:** This is a known Pygments limitation. The warnings can be suppressed
in ``conf.py`` if desired, but the documentation content is unaffected.


OVF Format Limitation
---------------------

**Symptom:** The ``.box`` file contains a VMDK disk even though VDI is the desired
runtime format.

**Cause:** The Open Virtualization Format (OVF) specification only supports VMDK disk
images for VirtualBox. Packer's VirtualBox builder outputs OVF, and Vagrant packages
the OVF into a ``.box`` file. There is no way to include a VDI disk directly in the
``.box`` file.

**Impact:** The box file is slightly larger than it would be with a VDI, and the first
boot requires the VMDK-to-VDI conversion step.

**Workaround:** The automatic VDI conversion trigger handles this transparently. An
earlier approach used bash post-processor scripts to convert before packaging, but that
had portability issues on Windows hosts. The Vagrant trigger approach is more reliable
across all host operating systems.


Windows Path Issues with Post-Processors
-----------------------------------------

**Symptom:** Packer builds using ``shell-local`` post-processors to run bash scripts
may fail on Windows hosts with path-related errors.

**Cause:** Windows uses backslash (``\``) path separators while bash expects forward
slashes (``/``). Scripts that manipulate file paths may break when run in a Windows
shell environment, even with Git Bash or WSL.

**Impact:** Affects an earlier build approach that used post-processor scripts for VDI
conversion. Does not affect the current Vagrant trigger approach.

**Workaround:** The current architecture avoids this entirely by using Vagrant triggers
instead of Packer post-processor scripts. The VDI conversion happens at ``vagrant up``
time using ``VBoxManage``, which handles paths correctly on all platforms.


Rocky ISO Mirror Speed
-----------------------

**Symptom:** The Packer build appears to hang during the early stages, showing slow
download progress or no progress at all.

**Cause:** Packer downloads the Rocky Linux ISO from official mirrors. Mirror speed
varies by geographic location, time of day, and server load.

**Impact:** First build may take significantly longer than estimated if the mirror is
slow. The ISO is approximately 1.8 GB for Rocky 9 minimal.

**Workaround:** The ISO is cached locally after the first download. Subsequent builds
use the cached copy. If a specific mirror is consistently slow, you can override the
``iso_url`` variable in the Packer template to point to a faster mirror or a local
copy:

.. code-block:: bash

   packer build -var "iso_url=file:///path/to/Rocky-9.8-x86_64-minimal.iso" .


No Swap and vm.swappiness=0
----------------------------

**Symptom:** Applications that require more memory than the configured RAM may be
killed by the OOM (Out of Memory) killer without warning.

**Cause:** Our boxes are configured with no swap partition and ``vm.swappiness=0``
via sysctl. This is intentional for DevOps lab environments where predictable
performance is preferred over graceful degradation.

**Impact:** VMs must have sufficient RAM for their workload. The default 3 GB is
adequate for most CLI tools and lightweight services. Memory-intensive workloads
(databases, Java applications, Kubernetes) should increase the VM memory allocation.

**Workaround:** Increase VM memory in the Vagrantfile:

.. code-block:: ruby

   config.vm.provider "virtualbox" do |vb|
     vb.memory = 4096  # 4 GB for heavier workloads
   end

Alternatively, add a swap file inside the VM if needed:

.. code-block:: bash

   sudo fallocate -l 2G /swapfile
   sudo chmod 600 /swapfile
   sudo mkswap /swapfile
   sudo swapon /swapfile
   echo '/swapfile swap swap defaults 0 0' | sudo tee -a /etc/fstab


IPv6 Disabled
-------------

**Symptom:** IPv6 connectivity does not work inside the VM. Commands like
``ping6`` or services binding to IPv6 addresses fail.

**Cause:** IPv6 is disabled via sysctl settings in our boxes:

.. code-block:: ini

   net.ipv6.conf.all.disable_ipv6 = 1
   net.ipv6.conf.default.disable_ipv6 = 1

This is intentional for lab environments that do not require IPv6 and avoids
potential network configuration complexity.

**Impact:** Any application or service that requires IPv6 will not function. DNS
resolution falls back to IPv4 (A records) automatically.

**Workaround:** Re-enable IPv6 by modifying the sysctl settings inside the VM:

.. code-block:: bash

   sudo sysctl -w net.ipv6.conf.all.disable_ipv6=0
   sudo sysctl -w net.ipv6.conf.default.disable_ipv6=0

To make the change persistent, edit ``/etc/sysctl.d/99-custom.conf`` (or the relevant
sysctl drop-in file) and change the values to ``0``, then reboot.

Alternatively, add this to your Vagrantfile provisioner:

.. code-block:: ruby

   config.vm.provision "shell", inline: <<-SHELL
     sed -i 's/disable_ipv6 = 1/disable_ipv6 = 0/g' /etc/sysctl.d/*.conf
     sysctl --system
   SHELL


SELinux in Permissive Mode
--------------------------

**Symptom:** SELinux is running but not enforcing policies. Security-sensitive
workloads may behave differently than on a production system with SELinux enforcing.

**Cause:** Our Rocky Linux boxes set SELinux to permissive mode to reduce friction in
lab environments. Permissive mode logs policy violations but does not block them.

**Impact:** Applications that depend on SELinux enforcing mode for security boundaries
will not have those boundaries active. AVC denial messages still appear in
``/var/log/audit/audit.log``.

**Workaround:** Switch to enforcing mode:

.. code-block:: bash

   sudo setenforce 1

To make it persistent across reboots, edit ``/etc/selinux/config``:

.. code-block:: ini

   SELINUX=enforcing

.. warning::

   Switching to enforcing mode may break services that were configured without
   proper SELinux contexts. Test carefully after enabling enforcement.
