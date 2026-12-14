Using the Published Boxes
=========================

You do not have to build these Linux boxes yourself. Version 1.0.0 of five Linux boxes is
published as assets of the `v1.0.0 GitHub release
<https://github.com/abdelhaleemahmed/virtio-vbox/releases/tag/v1.0.0>`_, for the
``virtualbox`` provider.

Each box also has a small **catalog file** (Vagrant box metadata in JSON) on this site. The
catalog lists every version of the box with its download URL and SHA256 checksum. When you
point Vagrant at it with ``config.vm.box_url``, Vagrant verifies the download and can tell
you when a newer version is out, just as it did with a registry.

.. note::

   Why not a Vagrant registry? HashiCorp stopped accepting new boxes on the HCP Vagrant
   Registry on October 1, 2026, and shuts the service down on December 31, 2026
   (`announcement <https://developer.hashicorp.com/hcp/docs/vagrant/hcp-vagrant-eol>`_).
   GitHub releases plus catalog files give the same result without depending on it.


Available boxes
---------------

.. list-table::
   :header-rows: 1
   :widths: 30 20 10 10 30

   * - Box name
     - Operating system
     - Version
     - Size
     - Catalog
   * - ``virtio-vbox/rockylinux-8``
     - Rocky Linux 8.10
     - 1.0.0
     - 610 MB
     - `rockylinux-8.json <https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-8.json>`_
   * - ``virtio-vbox/rockylinux-9``
     - Rocky Linux 9.8
     - 1.0.0
     - 447 MB
     - `rockylinux-9.json <https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json>`_
   * - ``virtio-vbox/rockylinux-10``
     - Rocky Linux 10.2
     - 1.0.0
     - 464 MB
     - `rockylinux-10.json <https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-10.json>`_
   * - ``virtio-vbox/ubuntu-26.04``
     - Ubuntu 26.04 LTS
     - 1.0.0
     - 846 MB
     - `ubuntu-26.04.json <https://abdelhaleemahmed.github.io/virtio-vbox/catalog/ubuntu-26.04.json>`_
   * - ``virtio-vbox/debian-13``
     - Debian 13.5
     - 1.0.0
     - 1.25 GB
     - `debian-13.json <https://abdelhaleemahmed.github.io/virtio-vbox/catalog/debian-13.json>`_

.. note::

   The Ubuntu 20.04 and 24.04 boxes are built but not published in 1.0.0. They will be
   rebuilt with VirtIO storage (and a 64 GB disk for 20.04) and published in a later
   version; until then, build them yourself (see :doc:`/boxes/ubuntu-2004` and
   :doc:`/boxes/ubuntu-2404`).

.. note::

   The Windows 10 and Windows Server 2022 boxes are **not** published. Microsoft's licence
   does not allow redistributing pre-built Windows images, so you must build them yourself
   from the templates in this repository. See :doc:`/boxes/windows-10` and
   :doc:`/boxes/windows-server-2022`.


Requirements
------------

- VirtualBox 7.x
- Vagrant 2.4 or newer
- ``VBoxManage`` on your ``PATH`` (the embedded Vagrantfile trigger calls it to convert the
  disk; on Windows add ``C:\Program Files\Oracle\VirtualBox`` to ``PATH``)
- Enough free disk space for the box plus the converted VDI (see below)


Quick start
-----------

.. code-block:: bash

   mkdir rocky9-lab && cd rocky9-lab
   vagrant init virtio-vbox/rockylinux-9 https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json
   vagrant up --provider virtualbox
   vagrant ssh

``vagrant init`` with two arguments writes both ``config.vm.box`` and ``config.vm.box_url``
into the new Vagrantfile. ``vagrant up`` reads the catalog, downloads the box from the GitHub
release the first time it is used, checks its SHA256 checksum, and caches it
under ``~/.vagrant.d/boxes``. Later projects that use the same box start from the cache.

To download a box without creating a VM, or to pin a version:

.. code-block:: bash

   vagrant box add https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json
   vagrant box add https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json --box-version 1.0.0

The box is added under the name in the catalog, ``virtio-vbox/rockylinux-9``.


Using a box in your own Vagrantfile
-----------------------------------

.. code-block:: ruby

   Vagrant.configure("2") do |config|
     config.vm.box         = "virtio-vbox/ubuntu-26.04"
     config.vm.box_url     = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/ubuntu-26.04.json"
     config.vm.box_version = "1.0.0"
     config.vm.hostname    = "lab1"

     config.vm.provider "virtualbox" do |vb|
       vb.memory = 4096
       vb.cpus   = 2
     end
   end

The settings in your own Vagrantfile are merged with the Vagrantfile embedded in the box, so
the VMDK-to-VDI conversion trigger still runs. See :doc:`/templates/vagrantfile`.


What happens on the first ``vagrant up``
----------------------------------------

The box contains a **VMDK** disk, not a VDI. VirtualBox's OVF importer accepts only VMDK and
RAW disks: an OVF that references a VDI fails to import with
``Unsupported format for virtual disk image ... in OVF``. The Vagrantfile embedded in each
Linux box therefore converts the disk after import:

1. Vagrant imports the box and boots the VM from the VMDK.
2. The trigger shuts the VM down and clones the VMDK to a VDI with
   ``VBoxManage clonemedium``.
3. It attaches the VDI with ``--discard on --nonrotational on``, deletes the VMDK, and starts
   the VM again.

The first ``vagrant up`` therefore takes longer than later ones. On every later
``vagrant up`` or ``vagrant reload`` the trigger only makes sure discard and non-rotational
are still enabled. See :doc:`/features/vdi-conversion` for details.


Default credentials
-------------------

The boxes follow the usual Vagrant conventions:

- User ``vagrant``, password ``vagrant``, password-less ``sudo``
- Vagrant's insecure public key is installed; Vagrant replaces it with a generated key on the
  first ``vagrant up``

These boxes are meant for local lab use. Do not expose them to untrusted networks without
changing the credentials. See :doc:`/security`.


Updating and removing boxes
---------------------------

.. code-block:: bash

   vagrant box outdated                        # in a project directory; reads the catalog
   vagrant box update                          # download a newer version, if any
   vagrant box list                            # show installed boxes
   vagrant box remove virtio-vbox/rockylinux-9 --box-version 1.0.0
   vagrant box prune                           # remove old versions

Updating a box does not change existing VMs; destroy and recreate them to use the new
version. See :doc:`/reference/updating`.


Related pages
-------------

- :doc:`overview` -- what every box contains
- :doc:`quickstart` -- build a box yourself
- :doc:`/reference/comparison-matrix` -- side-by-side comparison of the boxes
