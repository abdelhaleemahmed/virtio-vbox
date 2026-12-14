Frequently Asked Questions
==========================

General Questions
-----------------

Why not use bento/rockylinux-9 from Vagrant Cloud?
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

The official ``bento/rockylinux-9`` box from Vagrant Cloud is an excellent
starting point, but it uses the ``server-product-environment`` group set which
installs approximately 1200 packages. It also ships with a VMDK disk, XFS
filesystem, and does not include TRIM/discard support out of the box.

Our custom boxes start from ``minimal-environment`` (~300 packages), use ext4
for better compaction, ship with VDI conversion and TRIM support built into
the Vagrantfile, and include a curated set of modern CLI tools. The result is
a box that is roughly 400MB instead of 2.5GB, with disk images that stay lean
over time thanks to automatic TRIM.

Where can I download the boxes?
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Five Linux boxes (Rocky Linux 8, 9 and 10, Debian 13 and Ubuntu 26.04) are
published on the v1.0.0 GitHub release, with a Vagrant catalog file for each,
for example:

.. code-block:: bash

   vagrant init virtio-vbox/rockylinux-9 https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json
   vagrant up

Ubuntu 20.04 and 24.04 are not published in 1.0.0; they will be rebuilt with
VirtIO storage and published later. The Windows boxes are not published, because
Microsoft's licence does not allow redistributing pre-built Windows images; build
them from the templates. See
:doc:`/getting-started/using-published-boxes`.


Why VDI instead of VMDK?
^^^^^^^^^^^^^^^^^^^^^^^^^

VDI (VirtualBox Disk Image) is the native disk format for VirtualBox and
supports features that VMDK does not when used with VirtualBox:

- **Online compaction**: VDI disks can be compacted with ``VBoxManage
  modifymedium --compact`` to reclaim space freed by ``fstrim`` inside the
  guest. VMDK disks do not support this operation.
- **Discard/TRIM passthrough**: VirtualBox can pass TRIM commands from the
  guest OS through to the VDI file, automatically releasing freed blocks on the
  host filesystem. This requires the ``discard`` and ``nonrotational`` flags on
  the SATA controller, which only work with VDI.
- **No functional downside**: For VirtualBox-only workflows, VDI offers
  strictly better features with no performance penalty.

The only reason to keep VMDK is cross-hypervisor compatibility (e.g., VMware).
Since these boxes target VirtualBox exclusively, VDI is the better choice.

Why ext4 instead of XFS?
^^^^^^^^^^^^^^^^^^^^^^^^^

Both ext4 and XFS are mature, production-quality filesystems. We chose ext4
for this project because:

- **Better compaction**: ext4 tends to zero out freed blocks more effectively,
  leading to better compression ratios when compacting the disk image.
- **fstrim behavior**: ext4 works reliably with ``fstrim`` for TRIM/discard
  operations in virtual environments.
- **Simplicity**: ext4 does not require special flags for online shrinking
  operations and has a well-understood behavior in VM contexts.

XFS is the default in RHEL/Rocky and is perfectly fine for production servers.
For lab VMs where disk image size matters, ext4 has a practical advantage.

Why no swap?
^^^^^^^^^^^^

Swap is disabled for several reasons in our lab boxes:

- **Disk image bloat**: Swap writes to disk, which causes the thin-provisioned
  virtual disk to grow. Even after the swap data is no longer needed, the
  allocated space remains in VMDK format (and is harder to reclaim even in VDI).
- **Lab VMs have enough RAM**: With 3 GB of RAM and typical lab workloads,
  memory pressure is rare. If a process needs more memory, it is better to
  increase the VM's RAM allocation than to add swap.
- **Faster builds**: No swap partition means the disk layout is simpler,
  kickstart is faster, and the final image is smaller.

If you need swap for a specific use case, you can add a swap file post-build
with ``dd`` and ``mkswap``.

Security Questions
------------------

Why SELinux permissive?
^^^^^^^^^^^^^^^^^^^^^^^

SELinux in enforcing mode adds significant complexity when experimenting with
new services, custom configurations, and development tools. In a lab
environment, the constant ``avc: denied`` messages and need for custom policies
slow down learning and experimentation.

We set SELinux to **permissive** rather than disabled so that:

- SELinux still logs policy violations (visible in ``/var/log/audit/audit.log``).
- You can test and develop SELinux policies without being blocked.
- Switching back to enforcing is a single command (``setenforce 1`` or edit
  ``/etc/selinux/config``).

See :doc:`security` for instructions on re-enabling enforcing mode.

Why firewall disabled?
^^^^^^^^^^^^^^^^^^^^^^

The firewall (``firewalld``) is disabled because:

- Lab VMs typically run behind a NAT or host-only network managed by
  VirtualBox, which already provides isolation from external networks.
- Port forwarding, service testing, and multi-VM networking is simpler without
  firewall rules interfering.
- Re-enabling the firewall is straightforward: ``systemctl enable --now
  firewalld``.

See :doc:`security` for a complete hardening guide.

Can I re-enable SELinux enforcing and the firewall?
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Yes. Both changes are straightforward and fully supported:

.. code-block:: bash

   # Re-enable SELinux enforcing
   sudo setenforce 1
   sudo sed -i 's/^SELINUX=permissive/SELINUX=enforcing/' /etc/selinux/config

   # Re-enable firewall
   sudo systemctl enable --now firewalld
   sudo firewall-cmd --permanent --add-service=ssh
   sudo firewall-cmd --reload

After re-enabling SELinux enforcing, it is recommended to run
``sudo restorecon -Rv /`` to relabel the filesystem.

Disk and Storage Questions
--------------------------

Can I change the disk size?
^^^^^^^^^^^^^^^^^^^^^^^^^^^

Yes. The disk size is set in the ``.pkrvars.hcl`` variables file. The default
is 64GB, thin-provisioned (the actual file only uses space as data is written).

To change it, edit the ``disk_size`` variable in your pkrvars file:

.. code-block:: hcl

   disk_size = "128000"   # 128GB in MB

Note that making the disk smaller than the installed OS requires is not
supported. You can always make it larger.

Why is the box ~400MB not ~2GB?
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

Several factors contribute to the small box size:

1. **Minimal package set**: ``minimal-environment`` installs ~300 packages
   instead of ~1200, so there is simply less data on disk.
2. **ext4 compaction**: ext4 zeros freed blocks more effectively than XFS,
   leading to better compression in the final box file.
3. **Cleanup script**: The build runs a cleanup script that removes package
   caches, temporary files, log files, and other unnecessary data.
4. **Minimize script**: A minimize script fills the disk with zeros and then
   deletes the zero-filled file, ensuring all free space is truly zeroed for
   optimal compression.
5. **Vagrant box compression**: The final ``.box`` file is a tar.gz archive,
   and zeroed/empty regions compress extremely well.

How do I add packages?
^^^^^^^^^^^^^^^^^^^^^^

You have two options:

**At build time** (recommended for packages you always want):

Add packages to the ``shell_environment.sh`` script or create a new
provisioning script and add it to the Packer template's build block.

**After build** (for one-off needs):

Simply use ``dnf install`` inside the running VM:

.. code-block:: bash

   sudo dnf install -y <package-name>

Note that packages installed after build will increase the disk image size.
Run ``sudo fstrim -av`` periodically to reclaim space from removed packages.

Why does the first vagrant up take longer?
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

The first ``vagrant up`` runs a trigger that converts the disk from VMDK to
VDI format. This is necessary because the box has to contain a VMDK
(``VBoxManage export`` writes VMDK and VirtualBox's OVF importer accepts only
VMDK and RAW disks), but we want VDI for compaction and discard support.

The conversion process:

1. Identifies the VMDK disk file in the VM directory.
2. Runs ``VBoxManage clonemedium`` to convert VMDK to VDI.
3. Detaches the old VMDK and attaches the new VDI.
4. Enables ``discard`` and ``nonrotational`` on the SATA port.
5. Deletes the original VMDK file.

This adds roughly 30-60 seconds to the first boot. Subsequent ``vagrant up``
commands skip this step and boot normally (~20 seconds).

Can I use these boxes without VirtualBox?
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

These boxes are built specifically for VirtualBox and use VirtualBox-specific
features (VDI conversion, SATA controller flags, VBoxManage commands in
Vagrantfile triggers). They will not work with VMware, libvirt/KVM, or
Hyper-V without significant modifications.

If you need multi-provider support, consider using the upstream Bento boxes
from Vagrant Cloud, which are available for multiple providers.

How do I update to a newer box version?
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

When a new version of the box is built:

1. Add the new box (or replace the old one):

   .. code-block:: bash

      vagrant box add --force my-custom-box /path/to/new-box.box

2. Destroy the old VM and recreate it:

   .. code-block:: bash

      vagrant destroy -f
      vagrant up

Note that ``vagrant destroy`` deletes the VM and all its data. Back up any
important files from inside the VM before destroying it.

Alternatively, if you want to keep the old VM running while testing the new
box, create a new Vagrantfile in a separate directory pointing to the new box.
