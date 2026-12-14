Using the Published Boxes
=========================

You do not have to build these Linux boxes yourself. Version 1.0.0 of five Linux boxes is
published on the `HCP Vagrant Registry <https://portal.cloud.hashicorp.com/vagrant/discover>`_
under the ``abdelhaleemahmed`` namespace, for the ``virtualbox`` provider.


Available boxes
---------------

.. list-table::
   :header-rows: 1
   :widths: 40 30 15 15

   * - Box name
     - Operating system
     - Version
     - Size
   * - ``abdelhaleemahmed/rockylinux-8``
     - Rocky Linux 8.10
     - 1.0.0
     - 610 MB
   * - ``abdelhaleemahmed/rockylinux-9``
     - Rocky Linux 9.8
     - 1.0.0
     - 447 MB
   * - ``abdelhaleemahmed/rockylinux-10``
     - Rocky Linux 10.2
     - 1.0.0
     - 464 MB
   * - ``abdelhaleemahmed/ubuntu-26.04``
     - Ubuntu 26.04 LTS
     - 1.0.0
     - 846 MB
   * - ``abdelhaleemahmed/debian-13``
     - Debian 13.5
     - 1.0.0
     - 1.25 GB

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
   vagrant init abdelhaleemahmed/rockylinux-9
   vagrant up --provider virtualbox
   vagrant ssh

``vagrant up`` downloads the box from the registry the first time it is used and caches it
under ``~/.vagrant.d/boxes``. Later projects that use the same box start from the cache.

To download a box without creating a VM, or to pin a version:

.. code-block:: bash

   vagrant box add abdelhaleemahmed/rockylinux-9 --provider virtualbox
   vagrant box add abdelhaleemahmed/rockylinux-9 --provider virtualbox --box-version 1.0.0


Using a box in your own Vagrantfile
-----------------------------------

.. code-block:: ruby

   Vagrant.configure("2") do |config|
     config.vm.box         = "abdelhaleemahmed/ubuntu-26.04"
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

   vagrant box outdated                        # in a project directory
   vagrant box update                          # download a newer version, if any
   vagrant box list                            # show installed boxes
   vagrant box remove abdelhaleemahmed/rockylinux-9 --box-version 1.0.0
   vagrant box prune                           # remove old versions

Updating a box does not change existing VMs; destroy and recreate them to use the new
version. See :doc:`/reference/updating`.


Related pages
-------------

- :doc:`overview` -- what every box contains
- :doc:`quickstart` -- build a box yourself
- :doc:`/reference/comparison-matrix` -- side-by-side comparison of the boxes
