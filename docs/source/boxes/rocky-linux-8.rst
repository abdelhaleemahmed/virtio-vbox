Rocky Linux 8
=============

**Status**: Built and tested (v1.0.0) -- ``rockylinux-8.10-x86_64.virtualbox.box``
(610 MB) via the native ``virtualbox-iso`` flow, published as
``virtio-vbox/rockylinux-8``. Kickstart aligned to Rocky 9/10 with two Rocky
8-only compatibility deviations (below).


Use the published box
---------------------

Version 1.0.0 of this box is published on the GitHub release, with a catalog file that
Vagrant reads:

.. code-block:: bash

   vagrant init virtio-vbox/rockylinux-8 \
     https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-8.json
   vagrant up --provider virtualbox

See :doc:`/getting-started/using-published-boxes`.


Overview
--------

Rocky Linux 8 (8.10, the final Rocky 8 point release) extends the project to the
previous RHEL generation. Its kickstart (``http/rhel/8ks.cfg``) now mirrors the
Rocky 9/10 kickstart (``http/rhel/ks.cfg``) so the resulting box matches: same
single ext4 root, permissive SELinux, disabled firewall, the same package/tool
set, and the same ``%post``. The shared provisioning scripts and VirtualBox disk
interface apply identically (see `TRIM, zeroing, and the virtio disk`_).


Configuration vs Rocky 9/10
---------------------------

``8ks.cfg`` is identical to ``ks.cfg`` **except** the two items anaconda on
Rocky 8 requires differently. Everything else (SELinux ``permissive``, firewall
``disabled``, ``part / --fstype=ext4 --grow``, ``@^minimal-environment`` + the
full tool list, the ``%post`` sudo/networkd config) is the same.

.. list-table::
   :header-rows: 1
   :widths: 22 39 39

   * - Item
     - Rocky 9/10 (``ks.cfg``)
     - Rocky 8 (``8ks.cfg``) -- why it differs
   * - Partitioning
     - ``clearpart --all --initlabel`` + ``part / --fstype=ext4 --grow``
     - same, **plus ``reqpart``**. Rocky 8 anaconda reports "Kickstart
       insufficient" for a lone root partition because it needs the
       platform boot partition (e.g. ``biosboot``) declared; ``reqpart`` adds
       exactly that. 9/10 anaconda adds it implicitly. Root FS layout is
       unchanged (single ext4, no swap, no LVM).
   * - ``linux-firmware``
     - excluded via ``-*firmware``
     - **kept** (the ``-*firmware`` exclude is removed). On Rocky 8
       ``kernel-core`` has a hard ``Requires: linux-firmware``; excluding it
       breaks anaconda dependency resolution ("Error checking software
       dependencies"). 9/10 made it a weak ``Recommends``, so the exclude is
       harmless there.

Both deviations are commented inline in ``8ks.cfg``.

.. note::

   AppStream does **not** need to be declared in the kickstart. Although the
   boot command's ``inst.repo`` points only at BaseOS, anaconda auto-adds
   AppStream from the install tree's ``.treeinfo`` (confirmed in the anaconda
   log: ``Setting up repos: ['AppStream', ...]``). An explicit ``repo --name``
   line just creates a duplicate.


TRIM, zeroing, and the virtio disk
----------------------------------

Rocky 8 gets the same disk treatment as 9/10, all from shared template/scripts:

- **virtio disk interface** -- ``local.vbox_hard_drive_interface`` resolves to
  ``virtio`` for all Linux builds (``pkr-sources.pkr.hcl``). virtio carries the
  guest's TRIM/discard down to the VDI.
- **fstrim.timer enabled** -- ``scripts/rhel/cleanup_dnf.sh`` runs
  ``systemctl enable fstrim.timer`` (the pipeline runs this script for
  ``rockylinux``), giving the guest periodic automatic TRIM/discard.
- **free-space zeroed** -- ``scripts/_common/minimize.sh`` writes ``/dev/zero``
  to fill ``/`` (and ``/boot``), then deletes it, so freed blocks are zeroed and
  the box compresses small.

.. note:: **The zeroing does not balloon the VDI on this host.**

   ``minimize.sh`` deliberately fills the 64 GB virtual disk with zeros, which
   would normally need ~64 GB free on the host drive holding the VDI. On this
   host VirtualBox's **virtio + discard discards the zero-writes inline**, so the
   VDI stayed at ~4 GB throughout the zeroing (verified by watching the ``.vdi``
   file size). That is why the build completes with far less than 64 GB free on
   the VDI's drive.


Build command
-------------

``output_directory`` puts the (transient) build VDI on a drive with space; the
final box still lands in ``builds/build_complete``:

.. code-block:: bash

   cd packer_templates
   packer build -force -only="virtualbox-iso.vm" \
     -var "output_directory=C:/rocky8-build" \
     -var-file="../os_pkrvars/rockylinux/rockylinux-8-x86_64.pkrvars.hcl" \
     .

The pkrvars also points ``inst.repo`` at the Fastly CDN mirror
(``dl.rockylinux.org``) instead of the load-balanced ``download.rockylinux.org``,
which on this host resolved to a slow mirror; the installed package set is
unchanged.


Build issues encountered (and fixes)
-------------------------------------

This box was non-trivial to build on the Windows/VirtualBox host; the problems
and resolutions, for future reference:

1. **Slow ISO mirror / Packer's 30-min download timeout.** ``download.rockylinux.org``
   served the ~1 GB boot ISO too slowly; Packer aborted with
   ``context deadline exceeded``. *Fix:* pre-download the ISO (BITS/curl is more
   robust than Packer's downloader here) into ``builds/iso/`` so Packer uses the
   cached copy, and point ``inst.repo`` at the CDN mirror.
2. **D: drive filled during install.** The build VDI defaulted to
   ``builds/build_files`` on D:; the growing VDI filled D: and VirtualBox aborted
   the VM mid-install. *Fix:* ``-var output_directory=C:/rocky8-build`` to put
   the VDI on a drive with space.
3. **``ks.cfg`` rejected by Rocky 8 anaconda.** Reusing 9/10's kickstart verbatim
   stalled at the install summary: "Kickstart insufficient" (partitioning) and
   "Error checking software dependencies". *Fix:* ``reqpart`` and keeping
   ``linux-firmware`` (see above). Anaconda's logs were read via its text
   consoles (``Ctrl+Alt+F1`` -> tmux windows ``log`` / ``program-log``).
4. **Intermittent VirtualBox VM termination.** On a heavily loaded host (a second
   large VM running, post-reboot session) the build VM occasionally
   "terminated unexpectedly" / deregistered itself mid-build, independent of
   disk space. Retrying succeeded; keeping the install short (CDN mirror) and the
   host less loaded reduces exposure.

.. note::

   Rocky Linux 8 reaches end of life in May 2029.


Related pages
-------------

- :doc:`rocky-linux-9` -- Rocky 9 box (reference kickstart ``ks.cfg``)
- :doc:`rocky-linux-10` -- Rocky 10 box
- :doc:`/templates/kickstart` -- kickstart template reference
