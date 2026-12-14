OVF Format and VMDK Requirement
================================

This page explains why Packer exports VMs with VMDK disks and why we must convert to VDI
after the fact.


What is OVF?
-------------

OVF (Open Virtualization Format) is a packaging standard for distributing virtual machine
images across hypervisors. It was developed by the DMTF (Distributed Management Task Force)
and is defined in the `OVF specification (DSP0243)
<https://www.dmtf.org/standards/ovf>`_.

An OVF package consists of:

- **OVF descriptor** (``.ovf``): an XML file describing the VM configuration (CPUs, RAM,
  network adapters, disk controllers)
- **Virtual disk files** (``.vmdk``): the actual disk images
- **Manifest** (``.mf``): SHA checksums of all files (optional)
- **Certificate** (``.cert``): digital signature (optional)

An OVA file is simply a TAR archive containing all of the above.


Why the box disk is VMDK
------------------------

The OVF descriptor names each disk's format with a URI, and in practice VMDK
(``http://www.vmware.com/interfaces/specifications/vmdk.html#streamOptimized``) is the
format every OVF tool understands. Two VirtualBox behaviours make it the only practical
choice for a Vagrant box:

1. **Export always writes VMDK.** ``VBoxManage export`` -- which Packer uses -- converts the
   disk to a stream-optimized VMDK regardless of the VM's internal disk format.
2. **Import accepts only VMDK and RAW.** VirtualBox's OVF importer rejects any other disk
   format. This was verified by importing an OVF whose disk is a VDI:

   .. code-block:: text

      VBoxManage: error: Unsupported format for virtual disk image box-disk001.vdi in OVF:
      "http://www.virtualbox.org/VirtualBox/ExtPack/VDI"

VMDK is also the most portable format: VMware, VirtualBox, QEMU and most other hypervisors
read it, while VDI is VirtualBox-only.


VirtualBox OVF export behavior
------------------------------

When VirtualBox exports a VM to OVF/OVA (which is what Packer's ``vagrant`` post-processor
does), it:

1. Converts the VM's disk to VMDK format (regardless of the internal format).
2. Writes an OVF descriptor with the VM configuration.
3. Packages everything into the output directory.

This means even if you could build with VDI during the Packer build phase, the post-processor
would convert it back to VMDK for the box file.

You can verify this by examining a ``.box`` file (which is a TAR archive):

.. code-block:: bash

   # List contents of a box file
   tar tf rockylinux-9.8-x86_64.virtualbox.box

   # Typical contents:
   # Vagrantfile
   # box.ovf
   # metadata.json
   # rockylinux-9.8-amd64-disk001.vmdk
   # rockylinux-9.8-amd64.nvram        (EFI variable store, EFI boxes only)


Packer source block evidence
-----------------------------

Looking at the VirtualBox source block in ``pkr-sources.pkr.hcl``:

.. code-block:: hcl

   source "virtualbox-iso" "vm" {
     hard_drive_interface = local.vbox_hard_drive_interface  # "virtio"
     # ...
     disk_size            = local.disk_size                  # 65536
   }

Notice there is no ``format`` option. The Packer VirtualBox builder always creates the disk
in the format VirtualBox uses internally during the build, then the post-processor exports
to OVF (which forces VMDK).

The ``vbox_disk_format`` variable exists in the variables file but is not wired into the
source block. Even when the build disk format is changed (see :doc:`/templates/packer-plugins`),
the export still produces VMDK.


The conversion solution
-----------------------

Since the box file always contains VMDK, the conversion must happen at ``vagrant up`` time:

.. code-block:: text

   Packer build
   +-- VirtualBox creates VM with internal disk format
   +-- vagrant post-processor exports to OVF (VMDK)
   +-- box file contains: .ovf + .vmdk + Vagrantfile
           |
           v
   vagrant box add
   +-- extracts .ovf and .vmdk
           |
           v
   vagrant up (first time)
   +-- imports OVF into VirtualBox (creates VM with VMDK)
   +-- boots VM
   +-- trigger fires: detects VMDK, converts to VDI
   +-- VM now uses VDI with discard support

See :doc:`/features/vdi-conversion` for the trigger implementation.


Could we avoid VMDK entirely?
------------------------------

Not for a box that Vagrant imports. Vagrant's VirtualBox provider imports the box's
``box.ovf`` with VirtualBox's OVF importer, and that importer accepts only VMDK and RAW
disks. A box that contains a VDI -- whether produced by repackaging the exported box or by
a modified Packer plugin -- fails at ``vagrant up`` with the ``Unsupported format for
virtual disk image`` error shown above.

The conversion therefore has to happen after the import, which is what the trigger in the
embedded Vagrantfile does. It keeps the standard Packer workflow intact and handles the
conversion transparently. The Packer plugin's ``disk_format`` option (available in a fork,
see :doc:`/templates/packer-plugins`) changes only the disk format used during the build,
not the exported box.


Related pages
-------------

- :doc:`vdi-vs-vmdk` -- format comparison
- :doc:`/features/vdi-conversion` -- the conversion trigger
