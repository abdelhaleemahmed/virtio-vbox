Packer Variables (pkr-variables.pkr.hcl)
=========================================

The variables file declares all input variables with their types, defaults, and descriptions.
These variables are overridden by ``.pkrvars.hcl`` files or ``-var`` command-line flags.


Variable categories
-------------------

The variables are organized into these categories:

1. **General variables** -- OS identity, proxy settings, source selection
2. **Hypervisor-specific variables** -- settings for each hypervisor (Hyper-V, Parallels,
   QEMU, UTM, VirtualBox, VMware)
3. **Common source variables** -- shared across all hypervisors (boot, disk, network, SSH)
4. **Builder variables** -- script overrides


General variables
-----------------

.. list-table::
   :header-rows: 1
   :widths: 25 15 15 45

   * - Variable
     - Type
     - Default
     - Description
   * - ``os_name``
     - string
     - (required)
     - OS brand name (e.g., ``rockylinux``, ``ubuntu``)
   * - ``os_version``
     - string
     - (required)
     - OS version number (e.g., ``9``, ``22.04``)
   * - ``os_arch``
     - string
     - (required)
     - Architecture: ``x86_64`` or ``aarch64``
   * - ``is_windows``
     - bool
     - ``false``
     - Switches between Linux and Windows provisioning
   * - ``http_proxy``
     - string
     - ``env("http_proxy")``
     - HTTP proxy URL
   * - ``https_proxy``
     - string
     - ``env("https_proxy")``
     - HTTPS proxy URL
   * - ``no_proxy``
     - string
     - ``env("no_proxy")``
     - No-proxy list
   * - ``sources_enabled``
     - list(string)
     - all sources
     - Which hypervisor sources to build


VirtualBox-specific variables
-----------------------------

These are the variables most relevant to this project:

.. list-table::
   :header-rows: 1
   :widths: 30 15 15 40

   * - Variable
     - Type
     - Default
     - Description
   * - ``vbox_firmware``
     - string
     - ``"efi"``
     - Boot firmware: ``"bios"`` or ``"efi"`` (we override to ``"bios"``)
   * - ``vbox_chipset``
     - string
     - null (-> ``"ich9"``)
     - Chipset type
   * - ``vbox_gfx_controller``
     - string
     - null (-> ``"vboxsvga"``)
     - Graphics adapter
   * - ``vbox_gfx_vram_size``
     - number
     - null (-> 33)
     - Video RAM in MB
   * - ``vbox_hard_drive_interface``
     - string
     - null (-> ``"virtio"``)
     - Disk controller type
   * - ``vbox_iso_interface``
     - string
     - null (-> ``"virtio"``)
     - ISO/CD controller type
   * - ``vbox_guest_additions_mode``
     - string
     - null (-> ``"upload"``)
     - How GA ISO is provided to the VM
   * - ``vbox_guest_additions_path``
     - string
     - ``"VBoxGuestAdditions_{{ .Version }}.iso"``
     - Path where GA ISO is saved in the VM
   * - ``vbox_guest_os_type``
     - string
     - null
     - VirtualBox guest OS type hint
   * - ``vbox_disk_format``
     - string
     - ``"VDI"``
     - Disk format (reserved for future use)
   * - ``vbox_rtc_time_base``
     - string
     - ``"UTC"``
     - RTC time base
   * - ``vbox_usb``
     - bool
     - ``false``
     - Enable USB 2.0 controller
   * - ``vbox_nested_virt``
     - bool
     - null
     - Enable nested virtualization
   * - ``vboxmanage``
     - list(list(string))
     - null (-> computed)
     - Extra VBoxManage commands


Common source variables
-----------------------

.. list-table::
   :header-rows: 1
   :widths: 25 15 15 45

   * - Variable
     - Type
     - Default
     - Description
   * - ``boot_command``
     - list(string)
     - null
     - Boot keystrokes (set in pkrvars)
   * - ``cpus``
     - number
     - 2
     - Number of virtual CPUs
   * - ``disk_size``
     - number
     - null (-> 65536 Linux, 131072 Windows)
     - Disk size in MB
   * - ``headless``
     - bool
     - ``true``
     - Run without GUI window
   * - ``iso_url``
     - string
     - null
     - ISO download URL (set in pkrvars)
   * - ``iso_checksum``
     - string
     - null
     - ISO checksum (set in pkrvars)
   * - ``memory``
     - number
     - null (-> 3072 Linux, 4096 Windows)
     - RAM in MB
   * - ``ssh_username``
     - string
     - ``"vagrant"``
     - SSH user for provisioning
   * - ``ssh_password``
     - string
     - ``"vagrant"``
     - SSH password for provisioning
   * - ``ssh_timeout``
     - string
     - ``"15m"``
     - SSH connection timeout
   * - ``shutdown_timeout``
     - string
     - ``"15m"``
     - Shutdown wait timeout


How variables are resolved
--------------------------

Variables are resolved in this priority order (highest wins):

1. ``-var 'key=value'`` on the command line
2. ``-var-file="path.pkrvars.hcl"`` file
3. ``*.auto.pkrvars.hcl`` files in the working directory
4. Environment variables (``PKR_VAR_key``)
5. Default values in ``pkr-variables.pkr.hcl``

Example:

.. code-block:: bash

   # memory is 3072 (default) -> 4096 (command line)
   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-9-x86_64.pkrvars.hcl" \
     -var 'memory=4096' \
     .


Related pages
-------------

- :doc:`packer-sources` -- how variables are used in source blocks
- :doc:`packer-builder` -- how variables control the build pipeline
- :doc:`/reference/build-commands` -- complete build command examples
