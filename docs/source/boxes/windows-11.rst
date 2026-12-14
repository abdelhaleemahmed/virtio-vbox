Windows 11
==========

**Status**: Planned.


Overview
--------

Windows 11 support will extend the project to Microsoft's latest desktop OS. Windows 11
has stricter hardware requirements (TPM 2.0, Secure Boot) that need special handling in
VirtualBox.


VirtualBox considerations
-------------------------

Windows 11 requires:

- **TPM 2.0**: VirtualBox 7.0+ can emulate a TPM
- **Secure Boot**: may need to be configured in VirtualBox settings
- **EFI**: required (BIOS boot is not supported)
- **4 GB RAM minimum**: ``memory = 4096`` in pkrvars

The Autounattend.xml may need to bypass hardware checks for VirtualBox, as the virtual
hardware may not fully satisfy all Windows 11 requirements.


Planned specifications
----------------------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Property
     - Value
   * - OS
     - Windows 11 Enterprise (latest)
   * - Architecture
     - x86_64 (amd64)
   * - Boot mode
     - EFI with Secure Boot
   * - Filesystem
     - NTFS
   * - Disk size
     - 128 GB (131072 MB)
   * - RAM
     - 4096 MB (4 GB)
   * - CPUs
     - 2
   * - TPM
     - Emulated (VirtualBox 7.0+)


Differences from Windows 10
----------------------------

- Stricter hardware requirements (TPM, Secure Boot)
- Different Autounattend.xml (Windows 11 specific sections)
- Larger base installation size
- Additional bloatware to remove (Copilot, Widgets, etc.)


Build command (planned)
-----------------------

.. code-block:: bash

   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/windows/windows-11-x86_64.pkrvars.hcl" \
     .


Related pages
-------------

- :doc:`windows-10` -- Windows 10 Enterprise LTSC 2021 box (built)
- :doc:`/templates/packer-builder` -- Windows provisioner chain
