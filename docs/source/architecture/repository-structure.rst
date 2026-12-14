Repository Structure
====================

This page describes the directory layout of the virtio-vbox repository and the purpose
of each file.


Top-level layout
----------------

.. code-block:: text

   virtio-vbox/
   ├── builds/                          # Build output (gitignored)
   ├── docs/                            # Sphinx documentation
   ├── os_pkrvars/                      # Per-OS variable files
   ├── packer_templates/                # HCL templates, scripts, kickstarts
   ├── .gitignore
   └── README.md


Packer templates directory
--------------------------

.. code-block:: text

   packer_templates/
   ├── pkr-builder.pkr.hcl             # Build block: script order, post-processors
   ├── pkr-plugins.pkr.hcl             # Required Packer plugins
   ├── pkr-sources.pkr.hcl             # Source blocks for all hypervisors
   ├── pkr-variables.pkr.hcl           # Variable declarations with defaults
   ├── vagrantfile-linux-virtualbox.template   # VDI conversion trigger
   ├── vagrantfile-freebsd.template
   ├── vagrantfile-freebsd-utm.template
   ├── vagrantfile-utm.template
   ├── vagrantfile-windows.template
   ├── vagrantfile-windows-utm.template
   ├── http/                            # Kickstart and cloud-init files
   │   ├── rhel/
   │   │   ├── ks.cfg                   # Rocky 9 kickstart (customized)
   │   │   └── 8ks.cfg                  # Rocky 8 kickstart (upstream)
   │   ├── ubuntu/
   │   │   ├── user-data                # Cloud-init autoinstall
   │   │   └── meta-data
   │   ├── amazon/
   │   ├── debian/
   │   ├── freebsd/
   │   ├── opensuse/
   │   ├── sles/
   │   └── solaris/
   ├── scripts/
   │   ├── _common/                     # Cross-OS scripts
   │   │   ├── update_packages.sh
   │   │   ├── build_tools.sh
   │   │   ├── motd.sh
   │   │   ├── vagrant.sh
   │   │   ├── sshd.sh
   │   │   ├── guest_tools_virtualbox.sh
   │   │   ├── guest_tools_vmware.sh
   │   │   ├── guest_tools_parallels.sh
   │   │   ├── guest_tools_qemu.sh
   │   │   ├── minimize.sh
   │   │   └── parallels_post_cleanup_debian_ubuntu.sh
   │   ├── rhel/                        # RHEL-family specific (customized)
   │   │   ├── shell_environment.sh     # CLI tools, prompt, aliases
   │   │   └── cleanup_dnf.sh          # Cleanup, fstrim, old kernels
   │   ├── ubuntu/
   │   ├── debian/
   │   ├── fedora/
   │   ├── freebsd/
   │   ├── macos/
   │   ├── suse/
   │   ├── solaris/
   │   ├── virtualbox/
   │   └── windows/
   └── win_answer_files/                # Windows Autounattend.xml files


OS variable files directory
---------------------------

.. code-block:: text

   os_pkrvars/
   └── rockylinux/
       └── rockylinux-9-x86_64.pkrvars.hcl

Each ``.pkrvars.hcl`` file sets OS-specific variables such as:

- ``os_name``, ``os_version``, ``os_arch``
- ``iso_url``, ``iso_checksum``
- ``boot_command`` (kernel command line with kickstart URL)
- ``vbox_guest_os_type`` and the other hypervisors' guest OS types
- optional overrides such as ``vbox_firmware = "bios"`` (Ubuntu 20.04) or
  ``boot_keygroup_interval`` (Debian 13)


Builds directory
----------------

.. code-block:: text

   builds/                              # Created during build, gitignored
   ├── build_complete/                  # Final .box files
   │   └── rockylinux-9.8-x86_64.virtualbox.box
   ├── build_files/                     # Intermediate VM files
   │   └── packer-rockylinux-9-amd64-virtualbox/
   │       ├── rockylinux-9-amd64.ovf
   │       ├── rockylinux-9-amd64-disk001.vmdk
   │       └── ...
   └── iso/                             # Cached ISO downloads
       └── rockylinux-9-x86_64-XXXXXXXX.iso

The ``builds/`` directory is in ``.gitignore`` and is created automatically during the first
build.


Key files for customization
----------------------------

If you want to customize these boxes, these are the files you will modify most often:

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - File
     - What to change
   * - ``os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl``
     - ISO URL, boot command, memory, firmware mode
   * - ``packer_templates/http/rhel/ks.cfg``
     - Partitioning, packages, post-install steps
   * - ``packer_templates/scripts/rhel/shell_environment.sh``
     - CLI tools, aliases, prompt, sysctl
   * - ``packer_templates/scripts/rhel/cleanup_dnf.sh``
     - Cleanup steps, fstrim, GRUB timeout
   * - ``packer_templates/vagrantfile-linux-virtualbox.template``
     - VDI conversion trigger behavior


Files we do NOT modify
----------------------

These files are kept as close to upstream Bento as possible:

- ``pkr-sources.pkr.hcl`` -- source blocks for all hypervisors (our pkrvars override values)
- ``pkr-builder.pkr.hcl`` -- build pipeline (script order is upstream)
- ``pkr-plugins.pkr.hcl`` -- plugin versions
- ``pkr-variables.pkr.hcl`` -- variable declarations (we add new variables here only if needed)
- ``scripts/_common/*`` -- cross-OS scripts like ``update_packages.sh``, ``minimize.sh``

This approach minimizes merge conflicts when pulling upstream Bento updates.
