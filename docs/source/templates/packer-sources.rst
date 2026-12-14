Packer Sources (pkr-sources.pkr.hcl)
=====================================

The sources file defines how Packer creates VMs for each hypervisor. This page explains the
VirtualBox source block in detail.


File overview
-------------

``pkr-sources.pkr.hcl`` contains:

1. A ``data "host-info"`` block to detect the host OS.
2. A ``locals`` block with computed defaults for every hypervisor.
3. Source blocks for: ``hyperv-iso``, ``parallels-ipsw``, ``parallels-iso``, ``qemu``,
   ``utm-iso``, ``virtualbox-iso``, ``virtualbox-ovf``, ``vmware-iso``.

We only use ``virtualbox-iso``, but the other source blocks are preserved for upstream
compatibility.

.. literalinclude:: ../../../packer_templates/pkr-sources.pkr.hcl
   :language: hcl
   :lines: 1-8
   :caption: Host info data source


VirtualBox locals
-----------------

The computed defaults for VirtualBox are in the ``locals`` block:

.. literalinclude:: ../../../packer_templates/pkr-sources.pkr.hcl
   :language: hcl
   :lines: 140-201
   :caption: VirtualBox local variables

Key values for Linux builds:

- ``vbox_chipset``: ``"ich9"`` -- the ICH9 chipset provides modern AHCI/USB support
- ``vbox_gfx_controller``: ``"vboxsvga"`` -- VMSVGA-compatible graphics adapter
- ``vbox_gfx_vram_size``: ``33`` MB -- sufficient for headless/console use
- ``vbox_guest_additions_mode``: ``"upload"`` -- Packer uploads the GA ISO to the VM
- ``vbox_hard_drive_interface``: ``"virtio"`` -- VirtIO for best disk performance
- ``vbox_iso_interface``: ``"virtio"`` -- VirtIO for the install ISO as well


VirtualBox source block
-----------------------

.. literalinclude:: ../../../packer_templates/pkr-sources.pkr.hcl
   :language: hcl
   :lines: 481-527
   :caption: virtualbox-iso source block

Key settings explained:

``chipset = local.vbox_chipset``
   ICH9 is the modern chipset option in VirtualBox. It provides native AHCI support and
   better USB controller emulation than the older PIIX3.

``firmware = var.vbox_firmware``
   Defaults to ``"efi"`` in the variable declaration, but our pkrvars file overrides this to
   ``"bios"`` for the single-partition layout.

``gfx_controller = local.vbox_gfx_controller``
   VMSVGA (reported as ``"vboxsvga"`` in VBoxManage) is the recommended graphics adapter for
   Linux guests. It provides the best driver support with Guest Additions.

``hard_drive_interface = local.vbox_hard_drive_interface``
   VirtIO provides near-native I/O performance. The disk appears as ``/dev/vda`` in the guest.
   SATA (``/dev/sda``) is the fallback for Windows guests.

``guest_additions_mode = local.vbox_guest_additions_mode``
   ``"upload"`` means Packer downloads the GA ISO and uploads it via SCP. The
   ``guest_tools_virtualbox.sh`` script then mounts and installs it.

``disk_size = local.disk_size``
   65536 MB (64 GB) for Linux, 131072 MB (128 GB) for Windows.


Common source settings
----------------------

These settings are shared across all hypervisors:

.. literalinclude:: ../../../packer_templates/pkr-sources.pkr.hcl
   :language: hcl
   :lines: 259-285
   :caption: Common local variables

- ``communicator``: ``"ssh"`` for Linux, ``"winrm"`` for Windows
- ``disk_size``: 65536 for Linux, 131072 for Windows
- ``memory``: 3072 for Linux, 4096 for Windows
- ``shutdown_command``: ``echo 'vagrant' | sudo -S /sbin/halt -h -p``
- ``vm_name``: ``{os_name}-{os_version}-amd64``


VBoxManage commands
-------------------

The ``vboxmanage`` local defines extra VBoxManage commands run after VM creation:

.. code-block:: hcl

   ["modifyvm", "{{.Name}}", "--audio-enabled", "off"],
   ["modifyvm", "{{.Name}}", "--nat-localhostreachable1", "on"],
   ["modifyvm", "{{.Name}}", "--cableconnected1", "on"],
   ["modifyvm", "{{.Name}}", "--usb-xhci", "on"],
   ["modifyvm", "{{.Name}}", "--mouse", "usb"],
   ["modifyvm", "{{.Name}}", "--keyboard", "usb"],
   ["storagectl", "{{.Name}}", "--name", "IDE Controller", "--remove"],

These commands:

- Disable audio (unnecessary for headless VMs)
- Enable NAT localhost reachable (allows the guest to reach host services)
- Ensure the network cable is connected
- Enable USB 3.0 (xHCI) controller
- Set USB mouse and keyboard (better than PS/2 for modern guests)
- Remove the IDE controller (we use VirtIO for everything)


How pkrvars override defaults
-----------------------------

A pkrvars file can override any of these defaults. For example, the Ubuntu 20.04 file
switches the firmware to BIOS because its boot command drives the isolinux menu:

.. code-block:: hcl

   # In os_pkrvars/ubuntu/ubuntu-20.04-x86_64.pkrvars.hcl
   vbox_firmware = "bios"     # Override default "efi"

The Rocky Linux pkrvars files keep the defaults (EFI, 3072 MB). The VirtualBox source is
selected on the command line with ``-only="virtualbox-iso.vm"`` or
``-var 'sources_enabled=["source.virtualbox-iso.vm"]'``.

The override chain is: variable default -> pkrvars file -> command-line ``-var`` flag.


Related pages
-------------

- :doc:`packer-variables` -- all variable declarations
- :doc:`packer-builder` -- build pipeline
- :doc:`packer-plugins` -- required plugins
