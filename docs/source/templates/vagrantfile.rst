Vagrantfile Templates
=====================

The Vagrantfile template is embedded inside every ``.box`` file. It runs on every
``vagrant up`` and handles the VMDK-to-VDI conversion.


Available templates
-------------------

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Template
     - Used for
   * - ``vagrantfile-linux-virtualbox.template``
     - Linux VirtualBox boxes (our primary template)
   * - ``vagrantfile-windows.template``
     - Windows VirtualBox/VMware boxes
   * - ``vagrantfile-freebsd.template``
     - FreeBSD VirtualBox/VMware boxes
   * - ``vagrantfile-utm.template``
     - Linux UTM boxes (macOS)
   * - ``vagrantfile-freebsd-utm.template``
     - FreeBSD UTM boxes
   * - ``vagrantfile-windows-utm.template``
     - Windows UTM boxes

The template selection happens in ``pkr-builder.pkr.hcl``:

.. code-block:: hcl

   vagrantfile_template = var.is_windows ? "${path.root}/vagrantfile-windows.template" : (
     var.os_name == "freebsd" ? "${path.root}/vagrantfile-freebsd.template" :
       "${path.root}/vagrantfile-linux-virtualbox.template"
   )


Linux VirtualBox template
-------------------------

This is the primary template used by all Linux boxes in this project:

.. literalinclude:: ../../../packer_templates/vagrantfile-linux-virtualbox.template
   :language: ruby
   :caption: vagrantfile-linux-virtualbox.template
   :linenos:


Template walkthrough
--------------------

**Lines 1-3: Vagrant configuration block**

.. code-block:: ruby

   Vagrant.configure(2) do |config|

The ``2`` specifies the Vagrant configuration version.

**Lines 5-6: Disable synced folder**

.. code-block:: ruby

   config.vm.synced_folder ".", "/vagrant", disabled: true

Disables the default shared folder mount. This avoids errors when Guest Additions shared
folder support is not fully configured, and prevents accidental exposure of host files.

**Lines 8-10: Disable vagrant-vbguest**

.. code-block:: ruby

   if Vagrant.has_plugin?("vagrant-vbguest")
     config.vbguest.auto_update = false
   end

If the ``vagrant-vbguest`` plugin is installed, disable automatic Guest Additions updates.
The box already has GA installed, and auto-update can cause version conflicts.

**Lines 13-77: VDI conversion trigger**

The trigger fires ``after :up`` and ``after :reload``:

.. code-block:: ruby

   config.trigger.after :up, :reload do |trigger|
     trigger.name = "Convert VMDK to VDI and enable discard"
     trigger.on_error = :continue

``on_error = :continue`` ensures the VM remains usable even if the conversion fails.

**Lines 18-20: Get VM ID**

.. code-block:: ruby

   vm_id = machine.id
   next if vm_id.nil?

The VM ID is needed for all VBoxManage commands. If the VM has not been created yet
(``nil``), skip the trigger.

**Lines 22-23: Parse VM info**

.. code-block:: ruby

   info = `VBoxManage showvminfo "#{vm_id}" --machinereadable 2>&1`

Runs VBoxManage to get machine-readable VM information, which includes disk paths and
controller names.

**Lines 25-29: Find disk path**

.. code-block:: ruby

   disk_line = info.lines.find { |l| l =~ /-(0-0)"=.*\.(vmdk|vdi)/i }
   next if disk_line.nil?
   disk_path = disk_line.split("=", 2).last.strip.gsub('"', '')
   controller = disk_line.split("-").first.gsub('"', '')

Searches the VM info for the disk attached at port 0, device 0. Extracts the full disk
path and the storage controller name (e.g., ``"VirtIO"``).

**Lines 31-37: Already VDI?**

.. code-block:: ruby

   if disk_path.end_with?(".vdi")
     system("VBoxManage", "storageattach", vm_id,
       "--storagectl", controller, "--port", "0", "--device", "0",
       "--discard", "on", "--nonrotational", "on")
     next
   end

If the disk is already VDI, just ensure discard flags are set and skip the rest. This is
the fast path for subsequent boots.

**Lines 39-73: Convert VMDK to VDI**

The full conversion flow: shutdown, clone, detach, close, attach, delete, restart. See
:doc:`/features/vdi-conversion` for the detailed explanation.


How the template is embedded
-----------------------------

Packer's ``vagrant`` post-processor embeds the template in the ``.box`` file:

.. code-block:: text

   rockylinux-9.8-x86_64.virtualbox.box (TAR archive)
   +-- box.ovf                              (VM configuration)
   +-- rockylinux-9.8-amd64-disk001.vmdk    (virtual disk, always VMDK)
   +-- rockylinux-9.8-amd64.nvram           (EFI variable store)
   +-- metadata.json                        (provider info)
   +-- Vagrantfile                          (our template)

When ``vagrant box add`` imports the box, this Vagrantfile is stored in
``~/.vagrant.d/boxes/<name>/<version>/<provider>/Vagrantfile``.

When ``vagrant up`` runs, Vagrant merges Vagrantfile configurations from multiple sources
(in order of increasing priority):

1. Box Vagrantfile (our template)
2. User's ``~/.vagrant.d/Vagrantfile``
3. Project Vagrantfile (in the working directory)

The trigger in the box Vagrantfile runs regardless of what the user's Vagrantfile contains.


Related pages
-------------

- :doc:`/features/vdi-conversion` -- detailed conversion flow
- :doc:`packer-builder` -- how the template is selected
