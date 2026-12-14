virtio-vbox
===========

Vagrant boxes for VirtualBox, built with Packer from Chef's
`Bento <https://github.com/chef/bento>`_ templates (Apache 2.0). Each box uses a VirtIO
disk controller, an ext4 root filesystem, TRIM/discard support, and a set of modern CLI
tools, and converts its disk from VMDK to VDI on the first ``vagrant up`` -- ready for
DevOps lab environments.

- Source code: https://github.com/abdelhaleemahmed/virtio-vbox
- Pre-built Linux boxes: the v1.0.0 GitHub release, with a Vagrant catalog file for each box
  (see :doc:`getting-started/using-published-boxes`)

.. toctree::
   :maxdepth: 2
   :caption: Getting Started

   getting-started/overview
   getting-started/using-published-boxes
   getting-started/prerequisites
   getting-started/quickstart

.. toctree::
   :maxdepth: 2
   :caption: Architecture

   architecture/how-it-works
   architecture/repository-structure
   architecture/build-pipeline
   architecture/qemu-assisted-build

.. toctree::
   :maxdepth: 2
   :caption: Packer Templates

   templates/packer-sources
   templates/packer-builder
   templates/packer-variables
   templates/packer-plugins
   templates/kickstart
   templates/cloud-init
   templates/vagrantfile

.. toctree::
   :maxdepth: 2
   :caption: Provisioning Scripts

   scripts/overview
   scripts/update-packages
   scripts/build-tools
   scripts/guest-additions
   scripts/shell-environment
   scripts/cleanup
   scripts/minimize

.. toctree::
   :maxdepth: 2
   :caption: Available Boxes

   boxes/rocky-linux-9
   boxes/rocky-linux-8
   boxes/rocky-linux-10
   boxes/ubuntu-2004
   boxes/ubuntu-2204
   boxes/ubuntu-2404
   boxes/ubuntu-2604
   boxes/debian-13
   boxes/windows-10
   boxes/windows-11
   boxes/windows-server-2022

.. toctree::
   :maxdepth: 2
   :caption: Features

   features/vdi-conversion
   features/trim-discard
   features/ext4-filesystem
   features/modern-cli-tools
   features/shell-environment
   features/system-configuration

.. toctree::
   :maxdepth: 2
   :caption: Technical Background

   background/vdi-vs-vmdk
   background/ovf-format
   background/trim-how-it-works
   background/ext4-vs-xfs

.. toctree::
   :maxdepth: 2
   :caption: Reference

   reference/build-commands
   reference/verification-checklist
   reference/troubleshooting
   reference/contributing
   reference/convert-script
   reference/tutorials
   reference/translation
   reference/examples
   reference/comparison-matrix

.. toctree::
   :maxdepth: 2
   :caption: Additional Resources

   faq
   glossary
   security
   benchmarks
   migration
   changelog
   reference/updating
   known-issues


Indices and tables
==================

* :ref:`genindex`
* :ref:`search`
