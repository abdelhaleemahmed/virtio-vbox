Packer Plugins (pkr-plugins.pkr.hcl)
=====================================

The plugins file declares the Packer plugins required to build boxes.


Full plugin list
----------------

.. literalinclude:: ../../../packer_templates/pkr-plugins.pkr.hcl
   :language: hcl
   :caption: pkr-plugins.pkr.hcl


Plugin descriptions
-------------------

.. list-table::
   :header-rows: 1
   :widths: 25 15 60

   * - Plugin
     - Version
     - Purpose
   * - ``stromweld/host-info``
     - >= 1.0.0
     - Data source that detects the host OS type. Used by ``pkr-sources.pkr.hcl`` to set
       platform-specific defaults (e.g., macOS-specific QEMU paths).
   * - ``hashicorp/hyperv``
     - >= 1.0.3
     - Hyper-V builder. Not used in this project but required by the template.
   * - ``parallels/parallels``
     - >= 1.1.6
     - Parallels Desktop builder. Not used in this project.
   * - ``hashicorp/qemu``
     - >= 1.1.0
     - QEMU/KVM builder. Not used in this project.
   * - ``naveenrajm7/utm``
     - >= 0.4.0
     - UTM (macOS virtualization) builder. Not used in this project.
   * - ``hashicorp/vagrant``
     - >= 1.1.0
     - Vagrant post-processor. Packages the VM into a ``.box`` file. **Essential** for this
       project.
   * - ``hashicorp/virtualbox``
     - >= 1.1.2
     - VirtualBox builder. Provides ``virtualbox-iso`` and ``virtualbox-ovf`` source types.
       **Essential** for this project.
   * - ``hashicorp/vmware``
     - >= 1.1.0
     - VMware builder. Not used in this project.
   * - ``rgl/windows-update``
     - >= 0.14.1
     - Windows Update provisioner. Required for Windows builds. Installed for all builds
       because the plugin system requires all declared plugins to be present.


Installing plugins
------------------

Run ``packer init`` to download all declared plugins:

.. code-block:: bash

   cd packer_templates
   packer init -upgrade .

This downloads plugins to the Packer plugin directory:

- **Linux/macOS**: ``~/.config/packer/plugins/``
- **Windows**: ``%APPDATA%\packer\plugins\``

The ``-upgrade`` flag ensures you have the latest compatible version of each plugin.


Plugin version constraints
--------------------------

The ``>=`` version constraint means "this version or any newer compatible version." Packer
uses semantic versioning, so ``>= 1.1.2`` accepts ``1.1.2``, ``1.1.3``, ``1.2.0``, etc.,
but not ``2.0.0``.

To pin to an exact version (not recommended unless debugging):

.. code-block:: hcl

   virtualbox = {
     version = "= 1.1.2"
     source  = "github.com/hashicorp/virtualbox"
   }


Why all plugins are declared
-----------------------------

Even though we only use ``virtualbox-iso`` and ``vagrant``, all plugins are declared because:

1. The HCL templates reference all source types (``hyperv-iso``, ``qemu``, etc.).
2. Packer validates all source blocks at parse time, even if they are not selected for the
   build.
3. Missing plugin declarations cause parse errors.

The ``-only="virtualbox-iso.vm"`` flag on ``packer build`` selects which source to actually
build, but all plugins must be installed for parsing to succeed.


The ``disk_format`` fork of the VirtualBox plugin
-------------------------------------------------

The templates in this repository use the official ``github.com/hashicorp/virtualbox``
plugin, as declared in ``pkr-plugins.pkr.hcl``. The upstream plugin always creates the
build VM's disk as a VDI and has no option to change that.

A fork, ``github.com/abdelhaleemahmed/virtualbox`` (current release v1.2.1, which is
upstream 1.1.6 plus ``disk_format``; source:
https://github.com/abdelhaleemahmed/packer-plugin-virtualbox), adds a single option, ``disk_format``, to the ``virtualbox-iso`` builder. It was proposed upstream as
`hashicorp/packer-plugin-virtualbox#176
<https://github.com/hashicorp/packer-plugin-virtualbox/pull/176>`_.

- ``disk_format`` selects the format of the disks created **during the build**: ``VDI``
  (the default, same as upstream), ``VMDK`` or ``VHD``.
- It does **not** change the exported box. ``VBoxManage export`` always writes VMDK, so a
  box built with the fork still contains a VMDK disk.
- An earlier version of the fork also converted the exported disk to VDI. That was dropped,
  because VirtualBox's OVF importer accepts only VMDK and RAW disks -- importing an OVF
  whose disk is a VDI fails with::

     VBoxManage: error: Unsupported format for virtual disk image box-disk001.vdi in OVF:
     "http://www.virtualbox.org/VirtualBox/ExtPack/VDI"

  This is why the boxes ship a VMDK and the embedded Vagrantfile converts it to VDI on the
  first ``vagrant up`` (see :doc:`/features/vdi-conversion`).

When to use it
~~~~~~~~~~~~~~

Use the fork only if you need the build-time disk in a format other than VDI -- for example
a VHD or VMDK working disk for tooling on the build host that reads those formats, or to
keep the build disk in the same format as the exported one. For the boxes in this
repository it makes no difference to the result, so the official plugin is used.

To try it, change the ``virtualbox`` entry in ``pkr-plugins.pkr.hcl`` and set the option in
the ``virtualbox-iso`` source:

.. code-block:: hcl

   virtualbox = {
     version = ">= 1.2.1"
     source  = "github.com/abdelhaleemahmed/virtualbox"
   }

.. code-block:: text

   source "virtualbox-iso" "vm" {
     # ...
     disk_format = "VMDK"   # VDI (default), VMDK or VHD
   }

Then run ``packer init -upgrade .`` again. The ``vbox_disk_format`` variable in
``pkr-variables.pkr.hcl`` is not connected to the source block; wire it to ``disk_format``
yourself if you want to set the format from a pkrvars file.


Related pages
-------------

- :doc:`packer-sources` -- source blocks that use these plugins
- :doc:`/getting-started/prerequisites` -- installation instructions
