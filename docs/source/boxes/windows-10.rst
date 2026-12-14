Windows 10
==========

**Status**: Built and tested (v1.0.0) -- ``windows-10-x86_64.virtualbox.box`` (6.4 GB),
Windows 10 Enterprise LTSC 2021.

.. important::

   This box is **not published**. Microsoft's licence does not allow redistributing
   pre-built Windows images, so you must build it yourself from the templates, using your
   own Windows 10 Enterprise LTSC 2021 installation media.


Overview
--------

The box uses Windows 10 Enterprise LTSC 2021 (21H2, build 19044), the long-term servicing
channel release, which receives security updates until January 2027 and has no Microsoft
Store/UWP app churn. The installation is unattended through
``packer_templates/win_answer_files/10/Autounattend.xml``; provisioning uses the upstream
Bento PowerShell scripts.


Specifications
--------------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Property
     - Value
   * - OS
     - Windows 10 Enterprise LTSC 2021 (en-US, x64)
   * - Image name
     - ``Windows 10 Enterprise LTSC 2021``
   * - Architecture
     - x86_64 (amd64)
   * - Boot mode
     - EFI
   * - Filesystem
     - NTFS (GPT: EFI 500 MB + MSR 128 MB + Windows)
   * - Disk size
     - 128 GB (131072 MB)
   * - RAM
     - 4096 MB (4 GB)
   * - CPUs
     - 2
   * - Disk controller
     - SATA (Windows has no VirtIO storage driver out of the box)
   * - Communicator
     - WinRM
   * - Box size
     - 6.4 GB
   * - Published
     - No -- build it yourself (licensing)


Activation
----------

The answer file sets the public Windows 10 Enterprise LTSC 2021 KMS client setup key (GVLK)
``M7XTQ-FN8P6-TTKYV-9D4CC-J462D``. It lets the unattended installation proceed on volume
media without a product-key prompt; the installed system still needs to be activated by your
own KMS host or MAK.


Key differences from the Linux boxes
------------------------------------

- **No VDI conversion**: the box uses ``vagrantfile-windows.template``, which has no
  conversion trigger; the disk stays VMDK on the SATA controller.
- **No fstrim**: Windows uses ``Optimize-Volume`` for TRIM.
- **No shell environment customization**: the Linux shell setup does not apply.
- **Larger box, longer build**: Windows Updates and the cleanup steps make the build take
  hours rather than minutes.


Provisioning scripts
--------------------

The Windows provisioning chain in ``pkr-builder.pkr.hcl`` runs:

1. ``provision.ps1`` -- initial system configuration
2. ``remove-one-drive-and-teams.ps1`` -- remove OneDrive and Teams
3. ``remove-apps.ps1`` -- remove Windows Store apps
4. ``remove-capabilities.ps1`` -- remove optional capabilities
5. ``remove-features.ps1`` -- remove Windows features
6. Windows Update (``rgl/windows-update`` provisioner), with restarts
7. ``configure-power.ps1`` -- power settings for VMs
8. ``disable-windows-uac.ps1`` -- disable User Account Control
9. ``disable-system-restore.ps1`` -- disable System Restore
10. ``disable-screensaver.ps1`` -- disable screensaver
11. ``ui-tweaks.ps1`` -- Explorer and UI settings
12. ``disable-windows-updates.ps1`` -- disable automatic updates
13. ``disable-windows-defender.ps1`` -- disable Defender
14. ``enable-remote-desktop.ps1`` -- enable RDP
15. ``enable-file-sharing.ps1`` -- enable file sharing
16. ``eject-media.ps1`` -- eject the installation media
17. ``cleanup.ps1`` -- disk cleanup (CleanMgr on workstation editions) and DISM component
    cleanup
18. ``optimize.ps1`` -- CompactOS and volume optimization


Build command
-------------

Copy the ISO to a path without spaces or brackets (Packer's URL parser does not accept
them), then point the build at it. The answer file is delivered on a CD that Packer creates
with ``oscdimg`` from the Windows ADK Deployment Tools, so ``oscdimg`` must be on ``PATH``:

.. code-block:: bash

   export PATH="/c/Program Files (x86)/Windows Kits/10/Assessment and Deployment Kit/Deployment Tools/amd64/Oscdimg:$PATH"
   cd packer_templates
   packer build -force \
     -var 'sources_enabled=["source.virtualbox-iso.vm"]' \
     -var "iso_target_path=C:/win10-iso/en-us_windows_10_enterprise_ltsc_2021_x64.iso" \
     -var "iso_checksum=sha256:<sha256 of your ISO>" \
     -var-file="../os_pkrvars/windows/windows-10-x86_64.pkrvars.hcl" \
     .

The wrapper ``build-scripts/windows-10-x86_64-virtualbox-build.sh`` encodes the same command.

**Without the Windows ADK**: ``build-scripts/windows-10-x86_64-virtualbox-build-noadk.sh`` builds
the answer-file ISO with ``tools/New-AnswerIso.ps1`` (IMAPI2, built into Windows) and layers
``os_pkrvars/windows/windows-10-x86_64-noadk-overlay.pkrvars.hcl`` on top of the normal
pkrvars. The overlay disables ``cd_files`` and attaches the generated ISO through
``vboxmanage`` instead.

Then add the box locally:

.. code-block:: bash

   vagrant box add --name windows-10 ../builds/build_complete/windows-10-x86_64.virtualbox.box


Related pages
-------------

- :doc:`windows-server-2022` -- Windows Server 2022 box
- :doc:`windows-11` -- planned Windows 11 box
- :doc:`/templates/packer-builder` -- Windows provisioner chain
