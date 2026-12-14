Overview
========

What is virtio-vbox?
--------------------

virtio-vbox customizes the `Chef Bento <https://github.com/chef/bento>`_ Packer templates
(Apache 2.0) to build Vagrant boxes optimized for VirtualBox lab environments. The upstream
Bento project provides minimal, well-tested base boxes for multiple hypervisors. This project
narrows the focus to **VirtualBox only** and adds a set of opinionated defaults that make the
boxes immediately useful for DevOps learning and experimentation.

The project is maintained by Ahmed Abdelhaleem. Source code:
https://github.com/abdelhaleemahmed/virtio-vbox

Every Linux box ships with:

- **VMDK disk inside the box, converted to VDI** by the embedded Vagrantfile trigger on the
  first ``vagrant up`` (VirtualBox's OVF importer accepts only VMDK and RAW disks, so the
  box itself cannot carry a VDI -- see :doc:`/features/vdi-conversion`)
- **ext4 root filesystem** -- no LVM and no swap on the Rocky Linux boxes (Debian uses the
  installer's LVM layout, see :doc:`/boxes/debian-13`)
- **EFI firmware** by default (the Bento template default); the Ubuntu 20.04 and 24.04
  boxes were built with BIOS firmware
- **64 GB thin-provisioned disk**, 3 GB RAM (2 GB on the Ubuntu 20.04 and 24.04 boxes),
  2 vCPUs
- **VirtIO storage controller** (the Ubuntu 20.04 and 24.04 boxes use SATA), VBoxSVGA
  graphics adapter, ICH9 chipset
- **Modern CLI tools**: bat, eza, btop, ncdu, fzf, termshark, htop, plus tmux, jq, tree and
  vim on Rocky and Ubuntu
- **Colored prompt**, smart aliases (``cat`` -> bat, ``ls`` -> eza), history timestamps, MOTD
- **Journal capped at 50 MB**, automatic updates disabled; on Rocky Linux also SELinux
  permissive, firewall disabled and ``fstrim.timer`` enabled
- **Guest Additions** installed during the build (on Rocky Linux, kernel-devel/headers are
  kept for recompilation after kernel updates)


Why not use upstream Bento boxes directly?
------------------------------------------

Upstream Bento boxes are excellent base images, but they target the broadest possible audience.
That means:

.. list-table::
   :header-rows: 1
   :widths: 40 30 30

   * - Concern
     - Upstream Bento
     - This Project
   * - Disk format
     - VMDK (OVF standard)
     - VMDK in the box, converted to VDI (VirtualBox native, supports compact) on first
       ``vagrant up``
   * - Filesystem
     - XFS with LVM (RHEL family)
     - ext4 (single partition on Rocky Linux)
   * - Disk size
     - 65 GB
     - 64 GB (65536 MB)
   * - CLI tools
     - Minimal
     - bat, eza, btop, ncdu, fzf, termshark, htop, tmux, jq, tree
   * - Shell environment
     - Default
     - Colored prompt, aliases, history timestamps, MOTD
   * - TRIM/discard
     - Not configured
     - fstrim.timer + VirtualBox discard flags
   * - Guest Additions headers
     - Removed after build
     - kernel-devel and kernel-headers kept (Rocky Linux)


Target audience
---------------

These boxes are designed for:

- **DevOps engineers** building lab environments on their workstations
- **Students** learning Linux system administration, Ansible, Terraform, or Kubernetes
- **Developers** who need reproducible VirtualBox VMs with sensible defaults
- **Anyone** who wants a VM that feels ready to use the moment it boots


Supported operating systems
---------------------------

Version 1.0.0 contains nine boxes, all built and tested. Five Linux boxes are published on
the HCP Vagrant Registry (see :doc:`using-published-boxes`). Ubuntu 20.04 and 24.04 are not
published in 1.0.0: they will be rebuilt with VirtIO storage (and a 64 GB disk for 20.04)
and published in a later version. The Windows boxes are **not** published, because
Microsoft's licence does not allow redistributing pre-built Windows images; build them
yourself from the templates.

.. list-table::
   :header-rows: 1
   :widths: 26 14 12 48

   * - Operating System
     - Status
     - Box size
     - Published as
   * - Rocky Linux 8.10
     - Built
     - 610 MB
     - ``abdelhaleemahmed/rockylinux-8``
   * - Rocky Linux 9.8
     - Built
     - 447 MB
     - ``abdelhaleemahmed/rockylinux-9``
   * - Rocky Linux 10.2
     - Built
     - 464 MB
     - ``abdelhaleemahmed/rockylinux-10``
   * - Ubuntu 20.04 LTS
     - Built
     - 847 MB
     - Not in 1.0.0 (to be rebuilt on VirtIO)
   * - Ubuntu 24.04 LTS
     - Built
     - 738 MB
     - Not in 1.0.0 (to be rebuilt on VirtIO)
   * - Ubuntu 26.04 LTS
     - Built
     - 846 MB
     - ``abdelhaleemahmed/ubuntu-26.04``
   * - Debian 13.5
     - Built
     - 1.25 GB
     - ``abdelhaleemahmed/debian-13``
   * - Windows 10 Enterprise LTSC 2021
     - Built
     - 6.4 GB
     - Not published (build it yourself)
   * - Windows Server 2022
     - Built
     - 6.1 GB
     - Not published (build it yourself)
   * - Ubuntu 22.04 LTS
     - Planned
     - --
     - --
   * - Windows 11
     - Planned
     - --
     - --


How to read this documentation
------------------------------

- To use a ready-made box, read :doc:`using-published-boxes`.
- To build a box yourself, start with :doc:`prerequisites` and :doc:`quickstart`.
- Read :doc:`/architecture/how-it-works` to understand the build pipeline.
- Explore :doc:`/features/vdi-conversion` and :doc:`/features/modern-cli-tools` to see what
  makes these boxes different.
- Use :doc:`/reference/verification-checklist` after every build to confirm correctness.
- Consult :doc:`/reference/troubleshooting` when things go wrong.
