Ubuntu 26.04 LTS
================

**Status**: Built and tested (v1.0.0) -- ``ubuntu-26.04-x86_64.virtualbox.box`` (846 MB)
via the native ``virtualbox-iso`` flow, published as ``virtio-vbox/ubuntu-26.04``.


Use the published box
---------------------

Version 1.0.0 of this box is published on the GitHub release, with a catalog file that
Vagrant reads:

.. code-block:: bash

   vagrant init virtio-vbox/ubuntu-26.04 \
     https://abdelhaleemahmed.github.io/virtio-vbox/catalog/ubuntu-26.04.json
   vagrant up --provider virtualbox

See :doc:`/getting-started/using-published-boxes`.


Overview
--------

Ubuntu 26.04 LTS (Resolute Raccoon) is the latest long-term support release. It
uses the same Subiquity (cloud-init autoinstall) installer as 24.04/25.x, so it
shares this repo's ``packer_templates/http/ubuntu/user-data`` autoinstall and the
same GRUB ``e``-edit boot command -- no version-specific handling is needed
(unlike 20.04/focal, which required its own focal-compatible autoinstall).


Configuration
-------------

Identical to the other modern Ubuntu boxes:

- ``os_pkrvars/ubuntu/ubuntu-26.04-x86_64.pkrvars.hcl`` -- ISO (resolute),
  checksum, guest OS types, and the shared ``e``-edit boot command pointing at
  ``/ubuntu/``
- ``packer_templates/http/ubuntu/user-data`` -- the shared autoinstall (same as
  22.04/24.04/25.x): single ext4 root, the ``vagrant`` user, the standard
  package list, security updates, and the netplan ``dhcp-identifier`` fix
- Shared provisioning scripts (build tools, Guest Additions, shell environment,
  cleanup, minimize) and the ``virtio`` disk interface -- the same TRIM/zeroing
  treatment as the other Ubuntu boxes
- EFI firmware and 3 GB RAM (template defaults)


Build command
-------------

The build VDI is placed on a drive with space via ``output_directory``; the
final box still lands in ``builds/build_complete``:

.. code-block:: bash

   cd packer_templates
   packer build -force -only="virtualbox-iso.vm" \
     -var "output_directory=builds/ubuntu26" \
     -var-file="../os_pkrvars/ubuntu/ubuntu-26.04-x86_64.pkrvars.hcl" \
     .


Related pages
-------------

- :doc:`ubuntu-2404` -- Ubuntu 24.04 box (same build approach)
- :doc:`ubuntu-2004` -- Ubuntu 20.04 box (focal-specific autoinstall, by contrast)
- :doc:`/templates/cloud-init` -- Ubuntu autoinstall configuration
