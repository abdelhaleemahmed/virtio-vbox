Security Considerations
=======================

.. warning::

   These boxes are designed for **local development and lab use only**. They
   are intentionally configured with relaxed security defaults to minimize
   friction during experimentation. **Do not use these boxes in production
   or expose them to untrusted networks without hardening.**

What We Disabled and Why
------------------------

SELinux (Set to Permissive)
^^^^^^^^^^^^^^^^^^^^^^^^^^^

SELinux is set to permissive mode rather than enforcing. In permissive mode,
SELinux logs policy violations but does not block them. This allows you to
experiment freely with services, configurations, and custom applications
without hitting unexpected ``avc: denied`` errors.

SELinux is **not disabled** -- it continues to log violations, which means you
can review ``/var/log/audit/audit.log`` to understand what policies would be
needed if you switch to enforcing mode.

Firewall (Disabled)
^^^^^^^^^^^^^^^^^^^

``firewalld`` is stopped and disabled. VirtualBox's NAT networking already
isolates the VM from the external network, and the host-only or bridged
networks used in lab environments are typically trusted. Disabling the firewall
simplifies testing of networked services without needing to manage firewall
rules for each port.

Default Credentials
-------------------

These boxes ship with well-known default credentials, standard for Vagrant
boxes:

.. list-table::
   :header-rows: 1
   :widths: 20 20 40

   * - User
     - Password
     - Notes
   * - ``vagrant``
     - ``vagrant``
     - Primary user with full ``sudo`` (passwordless)
   * - ``root``
     - ``vagrant``
     - Root account, direct login enabled

These credentials are publicly documented in the Vagrant and Bento
communities. **Anyone who knows you are running a Vagrant box can attempt to
log in with these credentials.**

Vagrant Insecure SSH Key
------------------------

Vagrant ships with a well-known "insecure" SSH keypair that is embedded in
all base boxes. This key allows ``vagrant ssh`` to work immediately after
``vagrant up``.

On the **first** ``vagrant up``, Vagrant automatically:

1. Detects the insecure key.
2. Generates a new, unique keypair.
3. Replaces the insecure public key in the VM with the new one.
4. Stores the new private key in ``.vagrant/machines/<name>/virtualbox/private_key``.

This means the insecure key is only valid for the brief period during the
first boot. After replacement, only the locally-generated key can access the
VM via SSH.

.. note::

   If you set ``config.ssh.insert_key = false`` in your Vagrantfile, Vagrant
   will **not** replace the insecure key. Avoid this setting unless you have
   a specific reason and understand the implications.

Hardening Guide
---------------

If you need to tighten security (e.g., for a shared lab environment or a
VM exposed on a bridged network), follow these steps.

Re-enable SELinux Enforcing
^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Immediately switch to enforcing (temporary, reverts on reboot)
   sudo setenforce 1

   # Make it permanent
   sudo sed -i 's/^SELINUX=permissive/SELINUX=enforcing/' /etc/selinux/config

   # Relabel the entire filesystem (recommended after running in permissive)
   sudo restorecon -Rv /

   # Verify
   getenforce   # Should output: Enforcing

After re-enabling enforcing mode, some services may fail if they have been
running with contexts that SELinux would normally deny. Check the audit log
for denials:

.. code-block:: bash

   sudo ausearch -m AVC,USER_AVC -ts recent

Re-enable the Firewall
^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Enable and start firewalld
   sudo systemctl enable --now firewalld

   # Allow SSH (so you don't lock yourself out)
   sudo firewall-cmd --permanent --add-service=ssh

   # Add any other services you need
   sudo firewall-cmd --permanent --add-service=http
   sudo firewall-cmd --permanent --add-service=https
   sudo firewall-cmd --permanent --add-port=8080/tcp

   # Apply changes
   sudo firewall-cmd --reload

   # Verify
   sudo firewall-cmd --list-all

Change Default Passwords
^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Change vagrant user password
   sudo passwd vagrant

   # Change root password
   sudo passwd root

   # Or lock the root account entirely
   sudo passwd -l root

Disable Root SSH Login
^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: bash

   # Edit SSH configuration
   sudo sed -i 's/^#*PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config

   # Also disable password authentication if using keys only
   sudo sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config

   # Restart SSH daemon
   sudo systemctl restart sshd

Remove Passwordless Sudo
^^^^^^^^^^^^^^^^^^^^^^^^^

The vagrant user has passwordless sudo configured via
``/etc/sudoers.d/vagrant``. To require a password:

.. code-block:: bash

   # Edit the sudoers file
   sudo visudo -f /etc/sudoers.d/vagrant

   # Change from:
   #   vagrant ALL=(ALL) NOPASSWD: ALL
   # To:
   #   vagrant ALL=(ALL) ALL

.. warning::

   Removing passwordless sudo will break ``vagrant provision``,
   ``vagrant halt``, and other Vagrant commands that execute commands inside
   the VM via sudo. Only do this if you are managing the VM manually.

Network Exposure Considerations
-------------------------------

NAT Mode (Default)
^^^^^^^^^^^^^^^^^^

In NAT mode, the VM is isolated behind VirtualBox's NAT engine. The VM can
reach the internet, but nothing on the local network can reach the VM unless
you explicitly configure port forwarding. This is the safest default.

Host-Only Mode
^^^^^^^^^^^^^^

Host-only networks create a private network between the host and VMs. Other
machines on your physical network cannot reach the VM. This is safe for most
lab scenarios but be aware that all VMs on the same host-only network can
communicate with each other.

Bridged Mode
^^^^^^^^^^^^

In bridged mode, the VM appears as a separate machine on your physical
network. This means:

- Other machines on the network can reach the VM.
- The VM is exposed to the same threats as any other machine on that network.
- Default credentials and disabled firewalls become a real security risk.

**If using bridged mode**, apply the hardening steps above before connecting
the VM to the network.

Port Forwarding
^^^^^^^^^^^^^^^

When using NAT with port forwarding (e.g., forwarding host port 8080 to guest
port 80), only the forwarded ports are accessible. However, anyone who can
reach your host machine on the forwarded port can reach the VM service. Be
mindful of what services you expose.

Summary Checklist
-----------------

For lab environments on a trusted network, the defaults are fine. For
anything else, consider:

.. code-block:: text

   [ ] Re-enable SELinux enforcing
   [ ] Re-enable firewalld
   [ ] Change vagrant and root passwords
   [ ] Disable root SSH login
   [ ] Disable password-based SSH authentication
   [ ] Remove passwordless sudo (if not using Vagrant commands)
   [ ] Use NAT or host-only networking instead of bridged
   [ ] Review port forwarding rules
