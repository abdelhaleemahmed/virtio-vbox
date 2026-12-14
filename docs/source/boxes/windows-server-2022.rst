Windows Server 2022
===================

**Status**: Built and tested (v1.0.0, Standard, Desktop Experience) —
``windows-2022-x86_64.virtualbox.box``, 6.1 GB, built in 2 h 33 m from local
volume-licensing media.

.. important::

   This box is **not published**. Microsoft's licence does not allow redistributing
   pre-built Windows images, so you must build it yourself from the templates, using your
   own Windows Server 2022 installation media.


Overview
--------

Windows Server 2022 is a **first-class Bento template**
(``os_pkrvars/windows/windows-2022-x86_64.pkrvars.hcl`` +
``packer_templates/win_answer_files/2022/Autounattend.xml``), so unlike the
Windows 10 template it did not have to be recovered from upstream history. The answer
file already uses the correct **UEFI / GPT** disk layout (EFI 500 MB + MSR 128 MB
+ Windows NTFS, install to partition 3), so the Windows 10 ``0x80300024`` BIOS-vs-UEFI
error does not occur here.

The build installs image **#2 "Windows Server 2022 SERVERSTANDARD"** — Standard
edition, **Desktop Experience** (full GUI). The media also carries
SERVERSTANDARDCORE, SERVERDATACENTERCORE, and SERVERDATACENTER; switch the
``/IMAGE/NAME`` in the answer file to pick another.


Specifications (as built)
-------------------------

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Property
     - Value
   * - OS
     - Windows Server 2022 Standard (Desktop Experience)
   * - Image name
     - ``Windows Server 2022 SERVERSTANDARD``
   * - Architecture
     - x86_64 (amd64)
   * - Boot mode
     - EFI (``--efi-boot on``, secure boot off)
   * - Filesystem
     - NTFS (GPT: EFI + MSR + Windows)
   * - Disk size
     - 128 GB (131072 MB)
   * - RAM
     - 4096 MB (4 GB)
   * - CPUs
     - **4** (bumped from the bento default of 2 — see gotchas)
   * - Disk controller
     - SATA
   * - Communicator
     - WinRM
   * - Answer-file delivery
     - native ``cd_files`` (ADK ``oscdimg``) — IMAPI2 fallback not needed
   * - Final box size
     - 6.1 GB (CompactOS compressed the OS 6.45 GB → 3.78 GB)
   * - Published
     - No -- build it yourself (licensing)


Activation (GVLK / KMS)
-----------------------

The answer file bakes the **Server 2022 Standard GVLK**
(``VDYBN-27WPP-V4HQT-9VMD4-VMK7H``) into ``<UserData><ProductKey>``. That is a
KMS-client key: it lets the unattended install proceed on volume media without a
prompt and leaves the box ready to activate later by **KMS** or **MAK**. No KMS
host is contacted during the build. (Datacenter GVLK, if you switch the image, is
``WX4NM-KYWYW-QJJR4-XV3QB-6VM33``.)


Key differences from the Linux boxes
------------------------------------

- **Guest Additions install from a signed installer** — no kernel-module compile,
  so the EL-kernel ``from_timer`` issue does not apply.
- **CleanMgr is auto-skipped on Server.** ``cleanup.ps1`` only runs CleanMgr when
  ``ProductType -eq 1`` (a workstation), so the 2.5-hour Windows 10 CleanMgr stall
  does **not** happen — ``DISM /StartComponentCleanup /ResetBase`` does the real
  component cleanup.
- **Larger box, longer build** — Desktop Experience + Windows Updates push the
  build to a couple of hours.


Build command
-------------

Use the wrapper, which pins the local ISO, puts the ADK ``oscdimg`` on ``PATH``, and sets
4 vCPUs, the output directory and the extended WinRM timeout (edit the ISO path and the
output directory in the script for your machine):

.. code-block:: bash

   ./build-scripts/windows-2022-x86_64-virtualbox-build.sh

It is equivalent to:

.. code-block:: bash

   export PATH="/c/Program Files (x86)/Windows Kits/10/Assessment and Deployment Kit/Deployment Tools/amd64/Oscdimg:$PATH"
   packer build -force \
     -var 'sources_enabled=["source.virtualbox-iso.vm"]' \
     -var "iso_target_path=C:/iso/en-us_windows_server_2022_x64_dvd.iso" \
     -var "iso_checksum=sha256:<sha256 of your ISO>" \
     -var "output_directory=C:/packer-build/win2022" \
     -var "cpus=4" \
     -var "winrm_timeout=2h" \
     -var-file="../os_pkrvars/windows/windows-2022-x86_64.pkrvars.hcl" \
     .

Pointing ``iso_target_path`` at the local file with a matching ``iso_checksum``
makes packer use the media already on disk and **never** download the eval
``iso_url`` baked into the pkrvars.


Build gotchas
-------------

Two settings made the difference between a clean build and a mid-install
failure on the build host. Both are already applied by the wrapper.

**1. Raise ``winrm_timeout`` — the bento default of 30 m is too short.**
The Desktop-Experience install legitimately takes longer than 30 minutes to
reach the ``FirstLogonCommands`` that enable WinRM. With the default, packer
reports *"Timeout waiting for WinRM"* and **deletes the VM** — even though Setup
was still happily installing (a screenshot showed it at *"Getting files ready for
installation"*, not stuck at a prompt). Set ``-var winrm_timeout=2h``.

.. tip::

   To diagnose a WinRM timeout, re-run with ``packer build -on-error=abort`` so
   the VM is **kept** on failure, then capture the screen with
   ``VBoxManage controlvm windows-2022-amd64 screenshotpng shot.png``. If Setup is
   mid-install (not at a prompt), the answer file is fine and the fix is more time.

**2. Keep ``output_directory`` out of antivirus real-time scanning.**
The build VM's disk lives in ``output_directory`` during the build. If an
antivirus product scans that directory in real time, it inspects every disk
write and slows the installation down badly. Put ``output_directory`` in a
directory that is excluded from real-time scanning.

.. note::

   **Stopping a build.** Killing the shell that runs the wrapper does not always
   stop the ``packer.exe`` child process. To stop a build cleanly:
   ``Get-Process packer* | Stop-Process -Force``, then
   ``VBoxManage controlvm windows-2022-amd64 poweroff`` and
   ``VBoxManage unregistervm windows-2022-amd64 --delete``. Run one build at a time.


Related pages
-------------

- :doc:`windows-10` -- Windows 10 Enterprise LTSC box
- :doc:`windows-11` -- planned Windows 11 box
