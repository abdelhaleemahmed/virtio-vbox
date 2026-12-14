minimize.sh
===========

This script zeroes all free space on the filesystem to maximize compression in the final
box file.

**Path**: ``scripts/_common/minimize.sh``

**Customized**: No (upstream Bento)


Source code
-----------

.. literalinclude:: ../../../packer_templates/scripts/_common/minimize.sh
   :language: bash
   :caption: scripts/_common/minimize.sh
   :linenos:


What it does
------------

The script is the last one to run before Packer packages the box.

1. **Skips UTM/QEMU builds** (compression is handled differently).

2. **Removes the packer sudoers file** (``/etc/sudoers.d/_packer_env``).

3. **Platform-specific handling**:

   - **FreeBSD**: disables ZFS compression, fills with zeros, re-enables compression
   - **macOS**: disables Spotlight, removes hibernation, screensaver videos, logs, swap
   - **Linux**: zeros free space on all partitions (our path)

4. **For Linux, zeros the root filesystem**:

   .. code-block:: bash

      count=$(df --sync -kP / | tail -n1 | awk -F ' ' '{print $4}')
      count=$((count - 1))
      dd if=/dev/zero of=/tmp/whitespace bs=1M count=$count || echo "dd exit code $? is suppressed"
      rm /tmp/whitespace

   This creates a file filled with zeros that takes up all free space, then deletes it. The
   ``|| echo`` suppresses the expected "No space left on device" error from ``dd``.

5. **Zeros the /boot filesystem**:

   .. code-block:: bash

      count=$(df --sync -kP /boot | tail -n1 | awk -F ' ' '{print $4}')
      count=$((count - 1))
      dd if=/dev/zero of=/boot/whitespace bs=1M count=$count || echo "dd exit code $? is suppressed"
      rm /boot/whitespace

   In our single-partition layout, ``/boot`` is on the same filesystem as ``/``, so this
   step is somewhat redundant but harmless.

6. **Zeros the swap partition** (if one exists):

   .. code-block:: bash

      swapuuid="$(/sbin/blkid -o value -l -s UUID -t TYPE=swap)"
      swappart="$(readlink -f /dev/disk/by-uuid/"$swapuuid")"
      /sbin/swapoff "$swappart" || true
      dd if=/dev/zero of="$swappart" bs=1M || echo "dd exit code $? is suppressed"
      /sbin/mkswap -U "$swapuuid" "$swappart"

   Since our kickstart creates no swap partition, ``blkid`` finds nothing and this section
   is skipped.

7. **Syncs to disk** to ensure all zeros are written.


Why zeroing matters
-------------------

Virtual disk files use thin provisioning: only blocks that have been written consume space
in the host file. However, blocks that were written and then deleted are indistinguishable
from blocks containing data -- they still consume space.

Zeroing converts all free blocks to a uniform pattern (all zeros). This has two benefits:

1. **Better compression**: the ``vagrant`` post-processor compresses the box file at level 9.
   Zero blocks compress to almost nothing, while random data (from deleted files) does not
   compress well.

2. **Smaller initial VDI**: after the VMDK-to-VDI conversion, the VDI file starts at the
   minimum size because VirtualBox knows that zero blocks are empty.

Typical impact:

.. list-table::
   :header-rows: 1
   :widths: 40 30 30

   * - Scenario
     - Box size without zeroing
     - Box size with zeroing
   * - Rocky 9 minimal + tools
     - ~1.2 GB
     - ~900 MB
   * - Savings
     -
     - ~25-30%


Performance considerations
--------------------------

Zeroing takes 2-5 minutes depending on the free space and host disk speed. It writes
sequentially, so SSDs handle it quickly.

The ``dd`` command uses ``bs=1M`` (1 MB blocks) for efficient large writes. The ``count``
is calculated from the available free space minus 1 MB (to avoid completely filling the
filesystem, which could cause system issues).


Related pages
-------------

- :doc:`cleanup` -- runs before minimize
- :doc:`/architecture/build-pipeline` -- minimize is the final step
- :doc:`/features/vdi-conversion` -- VDI benefits from zeroed blocks
