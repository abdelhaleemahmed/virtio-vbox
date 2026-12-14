Ubuntu 20.04 LTS
================

**Status**: Built and tested -- ``ubuntu-20.04-x86_64.virtualbox.box`` (847 MB), but **not
published in 1.0.0**. The box was built with the
:doc:`QEMU-assisted pipeline </architecture/qemu-assisted-build>`, BIOS firmware, 2 GB
RAM, a 20 GB disk and the disk on a SATA controller. It will be rebuilt with VirtIO storage
and a 64 GB disk and published in a later version; until then, build it yourself with the
instructions below.


Overview
--------

Ubuntu 20.04 LTS (Focal Fossa) is a long-term support release supported until April 2025
(with extended security maintenance until 2030). Like the newer Ubuntu boxes it uses the
Subiquity (cloud-init autoinstall) installer rather than kickstart, but it ships an older
Subiquity that does not accept some of the autoinstall keys used by 22.04+.


Why focal uses a separate autoinstall
--------------------------------------

The shared ``packer_templates/http/ubuntu/user-data`` targets 22.04 and later. It uses the
``source.id`` / ``source.search_drivers`` and ``kernel.package`` keys, which focal's older
Subiquity rejects during schema validation. To keep the *same* package set and customizations
while remaining installable, Ubuntu 20.04 is served its own autoinstall from
``packer_templates/http/ubuntu-focal/`` with those unsupported keys removed. The boot command
in the pkrvars file points the nocloud-net datasource at ``/ubuntu-focal/`` instead of
``/ubuntu/``.

Everything else -- identity, the full package list, the ``vagrant`` sudoers entry, the netplan
``dhcp-identifier`` fix, and the security-only updates -- is identical to the other Ubuntu boxes.


Differences from the Rocky Linux approach
------------------------------------------

.. list-table::
   :header-rows: 1
   :widths: 25 40 35

   * - Aspect
     - Rocky Linux
     - Ubuntu
   * - Installer
     - Anaconda (kickstart)
     - Subiquity (cloud-init autoinstall)
   * - Package manager
     - dnf
     - apt
   * - Security framework
     - SELinux
     - AppArmor
   * - Network config
     - NetworkManager
     - Netplan


Configuration files
--------------------

- ``os_pkrvars/ubuntu/ubuntu-20.04-x86_64.pkrvars.hcl`` -- ISO (20.04.6), checksum, guest OS
  types, and the focal boot command
- ``packer_templates/http/ubuntu-focal/user-data`` -- focal-compatible autoinstall
- ``packer_templates/http/ubuntu-focal/meta-data`` -- empty (required by nocloud-net)


Build command
-------------

The 1.0.0 box was produced by the QEMU-assisted pipeline, wrapped in
``build-scripts/ubuntu-20.04-x86_64-virtualbox-build.sh`` (see :doc:`/architecture/qemu-assisted-build`).
The direct ``virtualbox-iso`` build below works only where VirtualBox delivers the boot
keystrokes reliably (see `Build reliability note (this host)`_):

.. code-block:: bash

   cd packer_templates
   packer build -only="virtualbox-iso.vm" \
     -var-file="../os_pkrvars/ubuntu/ubuntu-20.04-x86_64.pkrvars.hcl" \
     .


.. _focal-historical-boot:

Boot method: how upstream bento handled focal
---------------------------------------------

20.04 was **dropped from upstream bento** -- the current ``os_pkrvars/ubuntu/``
starts at 22.04. The newer boxes (22.04+) interrupt the ISO's **GRUB** menu and
edit the ``linux`` line (``e`` -> arrow to the kernel line -> append
``autoinstall ds=...`` -> ``F10``), which works because those ISOs ship
``set timeout=30`` in ``grub.cfg``.

focal predates that. The last upstream tag that still carried focal,
`v202302.22.0 <https://github.com/chef/bento/blob/v202302.22.0/os_pkrvars/ubuntu/ubuntu-20.04-x86_64.pkrvars.hcl>`_,
used a **different boot method entirely** -- the **isolinux / gfxboot** menu
(the text menu with the ``F1 Help … F6 Other Options`` bar), not GRUB:

.. code-block:: hcl

   # chef/bento @ v202302.22.0 -- os_pkrvars/ubuntu/ubuntu-20.04-x86_64.pkrvars.hcl
   iso_url      = "https://releases.ubuntu.com/focal/ubuntu-20.04.5-live-server-amd64.iso"
   boot_command = [
     "<wait>",
     "<esc><wait>",
     "<esc><wait>",
     "<f6><wait>",
     "<esc><wait>",
     "<bs><bs><bs><bs>",
     " autoinstall",
     " ds=nocloud-net\\;s=http://{{.HTTPIP}}:{{.HTTPPort}}/ubuntu/",
     " ---",
     "<enter><wait>",
   ]

What the sequence does, step by step:

1. ``<esc><esc>`` -- leave the graphical gfxboot splash and drop to the text menu.
2. ``<f6>`` -- open the *Other Options* menu, which exposes the kernel command line.
3. ``<esc>`` -- close the F6 dropdown, leaving the editable boot line focused.
4. ``<bs><bs><bs><bs>`` -- backspace over the trailing ``---`` on the default line.
5. append ``autoinstall ds=nocloud-net;s=http://HTTPIP:HTTPPort/ubuntu/ ---``.
6. ``<enter>`` -- boot with autoinstall enabled.

Implications for this repo
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

- The historical method requires **BIOS firmware** (isolinux/gfxboot is the BIOS
  bootloader). Upstream focal also set ``hyperv_generation = 2`` and left
  ``vbox_firmware`` at its BIOS-era default. The modern templates here default
  ``vbox_firmware`` to ``efi``, where the ISO boots via **GRUB** instead -- so the
  isolinux ``F6`` keystrokes do **not** apply under EFI.
- Upstream served the autoinstall from the shared ``/ubuntu/`` path. This repo
  serves focal from its own ``/ubuntu-focal/`` path because the shared
  ``user-data`` uses ``source.id`` / ``search_drivers`` / ``kernel.package`` keys
  that focal's older Subiquity rejects
  (see `Why focal uses a separate autoinstall`_).

Build reliability note (this host)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The focal autoinstall config in this repo was verified end-to-end under QEMU
(``subiquity`` applied the autoinstall non-interactively and curtin partitioned
and wrote the disk). The remaining difficulty is purely the **installer
boot-menu interrupt under VirtualBox**: focal's ISO uses a 5-second GRUB timeout
(EFI) / the isolinux menu (BIOS), and VirtualBox's POST timing on the build host
is inconsistent, so injected keystrokes are not reliably delivered inside the
menu window. Options, in order of robustness:

1. Use the **isolinux/gfxboot boot command above with BIOS firmware**
   (``vbox_firmware = "bios"``), matching the retired upstream method.
2. Remaster the ISO to raise the GRUB ``timeout`` (5 -> 30) so the EFI GRUB
   ``e``-edit method used by the 22.04+ boxes applies.
3. Install under QEMU (reliable on this host) and package the resulting disk via
   the ``virtualbox-ovf`` source -- see :doc:`/architecture/qemu-assisted-build`
   for the full step-by-step pipeline.


Related pages
-------------

- :doc:`ubuntu-2204` -- Ubuntu 22.04 box
- :doc:`ubuntu-2404` -- Ubuntu 24.04 box
- :doc:`/templates/cloud-init` -- Ubuntu autoinstall configuration
