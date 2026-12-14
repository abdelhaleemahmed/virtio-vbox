Vagrantfile Examples
====================

Complete, working Vagrantfile examples for use with our custom Bento boxes. Each example
includes inline comments and can be copied directly into a project directory.

.. note::

   Our boxes disable the default ``/vagrant`` synced folder to avoid VirtualBox shared
   folder mount errors. All examples that need synced folders use ``rsync`` or ``NFS``
   type explicitly.

.. contents:: On this page
   :local:
   :depth: 2


Basic Single VM
---------------

The simplest possible Vagrantfile. Boots a Rocky 9 box with default settings (3 GB RAM,
2 CPUs, 64 GB disk).

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   Vagrant.configure("2") do |config|
     # Use the custom Rocky 9 box with VDI conversion trigger
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"

     # Disable default synced folder (our box already does this,
     # but being explicit avoids surprises)
     config.vm.synced_folder ".", "/vagrant", disabled: true

     # Prevent vagrant-vbguest from auto-updating Guest Additions
     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end
   end


Custom Resources
----------------

Override the default CPU count, RAM, and display settings. Useful when running
memory-intensive workloads or compiling software inside the VM.

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   Vagrant.configure("2") do |config|
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"
     config.vm.synced_folder ".", "/vagrant", disabled: true

     config.vm.provider "virtualbox" do |vb|
       # Allocate 4 GB of RAM
       vb.memory = 4096

       # Allocate 4 CPU cores
       vb.cpus = 4

       # Name the VM in VirtualBox GUI
       vb.name = "rocky9-dev"

       # Enable nested virtualization (useful for Docker/KVM)
       vb.customize ["modifyvm", :id, "--nested-hw-virt", "on"]

       # Graphics controller is already VMSVGA in the box,
       # but you can increase video memory if needed
       vb.customize ["modifyvm", :id, "--vram", "32"]
     end

     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end
   end


Multi-VM Setup
--------------

Three VMs on the same private network: a web server, a database server, and a load
balancer. All three can communicate with each other by hostname.

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   Vagrant.configure("2") do |config|
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"
     config.vm.synced_folder ".", "/vagrant", disabled: true

     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end

     # --- Load Balancer ---
     config.vm.define "lb" do |lb|
       lb.vm.hostname = "lb.lab.local"
       lb.vm.network "private_network", ip: "192.168.56.10"

       lb.vm.provider "virtualbox" do |vb|
         vb.memory = 1024
         vb.cpus = 1
         vb.name = "lab-lb"
       end

       lb.vm.provision "shell", inline: <<-SHELL
         dnf install -y nginx
         systemctl enable --now nginx
         echo "Load balancer ready"
       SHELL
     end

     # --- Web Server ---
     config.vm.define "web" do |web|
       web.vm.hostname = "web.lab.local"
       web.vm.network "private_network", ip: "192.168.56.11"

       web.vm.provider "virtualbox" do |vb|
         vb.memory = 2048
         vb.cpus = 2
         vb.name = "lab-web"
       end

       web.vm.provision "shell", inline: <<-SHELL
         dnf install -y httpd
         systemctl enable --now httpd
         echo "<h1>Web Server</h1>" > /var/www/html/index.html
         echo "Web server ready"
       SHELL
     end

     # --- Database Server ---
     config.vm.define "db" do |db|
       db.vm.hostname = "db.lab.local"
       db.vm.network "private_network", ip: "192.168.56.12"

       db.vm.provider "virtualbox" do |vb|
         vb.memory = 2048
         vb.cpus = 2
         vb.name = "lab-db"
       end

       db.vm.provision "shell", inline: <<-SHELL
         dnf install -y postgresql-server
         postgresql-setup --initdb
         systemctl enable --now postgresql
         echo "Database server ready"
       SHELL
     end
   end


Private Networking
------------------

Examples of host-only and internal network configurations. Host-only networks allow
the host to reach the VM. Internal networks isolate VMs from the host.

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   Vagrant.configure("2") do |config|
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"
     config.vm.synced_folder ".", "/vagrant", disabled: true

     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end

     # Host-only network: host can reach the VM at this IP
     # VirtualBox creates a vboxnet adapter on the host
     config.vm.define "frontend" do |fe|
       fe.vm.hostname = "frontend"
       fe.vm.network "private_network", ip: "192.168.56.20"

       fe.vm.provider "virtualbox" do |vb|
         vb.name = "frontend"
       end
     end

     # Internal network: VMs can talk to each other, but the host
     # cannot reach them on this network. Useful for isolated backend traffic.
     config.vm.define "backend1" do |b1|
       b1.vm.hostname = "backend1"
       b1.vm.network "private_network", ip: "192.168.56.21"
       b1.vm.network "private_network",
         ip: "10.0.1.10",
         virtualbox__intnet: "backend-net"

       b1.vm.provider "virtualbox" do |vb|
         vb.name = "backend1"
       end
     end

     config.vm.define "backend2" do |b2|
       b2.vm.hostname = "backend2"
       b2.vm.network "private_network", ip: "192.168.56.22"
       b2.vm.network "private_network",
         ip: "10.0.1.11",
         virtualbox__intnet: "backend-net"

       b2.vm.provider "virtualbox" do |vb|
         vb.name = "backend2"
       end
     end
   end


Port Forwarding
---------------

Expose services running inside the VM to the host. Each forwarded port maps a guest
port to a host port.

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   Vagrant.configure("2") do |config|
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"
     config.vm.synced_folder ".", "/vagrant", disabled: true

     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end

     # SSH is forwarded automatically (guest 22 -> host 2222)

     # HTTP: access at http://localhost:8080 on the host
     config.vm.network "forwarded_port", guest: 80, host: 8080

     # HTTPS: access at https://localhost:8443 on the host
     config.vm.network "forwarded_port", guest: 443, host: 8443

     # PostgreSQL: connect from host with psql -h localhost -p 15432
     config.vm.network "forwarded_port", guest: 5432, host: 15432

     # Node.js dev server
     config.vm.network "forwarded_port", guest: 3000, host: 3000

     # Redis
     config.vm.network "forwarded_port", guest: 6379, host: 6379

     # Use auto_correct to avoid port collisions when running
     # multiple VMs simultaneously
     config.vm.network "forwarded_port",
       guest: 8080,
       host: 8081,
       auto_correct: true

     config.vm.provider "virtualbox" do |vb|
       vb.name = "port-forward-demo"
     end
   end


Provisioning with Shell
-----------------------

Two approaches: inline scripts for short commands, and external script files for
complex setup.

Inline Provisioner
^^^^^^^^^^^^^^^^^^

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   Vagrant.configure("2") do |config|
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"
     config.vm.synced_folder ".", "/vagrant", disabled: true

     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end

     # Inline shell provisioner runs as root by default
     config.vm.provision "shell", inline: <<-SHELL
       # Install development tools
       dnf install -y git gcc make cmake

       # Install Node.js from the module stream
       dnf module install -y nodejs:20

       # Create a project directory for the vagrant user
       mkdir -p /home/vagrant/projects
       chown vagrant:vagrant /home/vagrant/projects

       echo "Provisioning complete!"
     SHELL
   end

External Script Provisioner
^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   Vagrant.configure("2") do |config|
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"
     config.vm.synced_folder ".", "/vagrant", disabled: true

     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end

     # Upload and run a local script as root
     config.vm.provision "shell", path: "scripts/setup.sh"

     # Run a script as the vagrant user instead of root
     config.vm.provision "shell",
       path: "scripts/user-setup.sh",
       privileged: false

     # Pass environment variables to the script
     config.vm.provision "shell",
       path: "scripts/configure-app.sh",
       env: {
         "APP_ENV" => "development",
         "DB_HOST" => "192.168.56.12"
       }
   end


Provisioning with Ansible
--------------------------

Using the ``ansible_local`` provisioner, which installs Ansible inside the VM and runs
playbooks there. This avoids requiring Ansible on the host (useful on Windows).

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   Vagrant.configure("2") do |config|
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"

     # Synced folder with rsync to upload the playbook into the VM
     config.vm.synced_folder ".", "/vagrant", type: "rsync",
       rsync__exclude: [".git/", "*.box"]

     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end

     # ansible_local installs Ansible inside the guest and runs it there
     config.vm.provision "ansible_local" do |ansible|
       ansible.playbook = "playbook.yml"
       ansible.install_mode = "pip"
       ansible.pip_install_cmd = "sudo dnf install -y python3-pip && sudo pip3 install"
       ansible.compatibility_mode = "2.0"

       # Extra variables passed to the playbook
       ansible.extra_vars = {
         app_name: "myapp",
         app_port: 8080
       }

       # Verbose output for debugging (remove for production)
       ansible.verbose = "v"
     end
   end

Place a ``playbook.yml`` in the same directory as the Vagrantfile:

.. code-block:: yaml

   ---
   - name: Configure application server
     hosts: all
     become: true

     tasks:
       - name: Install required packages
         dnf:
           name:
             - nginx
             - python3
             - python3-pip
           state: present

       - name: Start nginx
         systemd:
           name: nginx
           state: started
           enabled: true


Synced Folders
--------------

Our boxes disable the default VirtualBox shared folder. Use ``rsync`` or ``NFS`` type
to sync files between host and guest.

Rsync (Recommended for Windows Hosts)
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   Vagrant.configure("2") do |config|
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"

     # Disable default synced folder
     config.vm.synced_folder ".", "/vagrant", disabled: true

     # Rsync a project directory into the VM
     # Files are copied on 'vagrant up' and 'vagrant rsync'
     config.vm.synced_folder "./src", "/home/vagrant/src",
       type: "rsync",
       rsync__auto: true,
       rsync__exclude: [
         ".git/",
         "node_modules/",
         "__pycache__/",
         "*.pyc"
       ]

     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end
   end

.. tip::

   Run ``vagrant rsync-auto`` in a separate terminal to automatically sync changes
   as you edit files on the host.

NFS (macOS and Linux Hosts)
^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   Vagrant.configure("2") do |config|
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"

     # Disable default synced folder
     config.vm.synced_folder ".", "/vagrant", disabled: true

     # NFS requires a private network
     config.vm.network "private_network", ip: "192.168.56.30"

     # NFS mount — faster than rsync for large projects
     config.vm.synced_folder "./project", "/home/vagrant/project",
       type: "nfs",
       nfs_version: 4,
       nfs_udp: false

     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end
   end

.. note::

   NFS is not supported on Windows hosts. Use rsync on Windows.


Docker Inside Vagrant
---------------------

Install Docker on first boot using a shell provisioner. Useful when you want an
isolated Docker environment without installing Docker directly on your host.

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   Vagrant.configure("2") do |config|
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"
     config.vm.synced_folder ".", "/vagrant", disabled: true
     config.vm.hostname = "docker-host"

     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end

     config.vm.provider "virtualbox" do |vb|
       vb.memory = 4096
       vb.cpus = 2
       vb.name = "docker-host"
     end

     # Port forwarding for common Docker services
     config.vm.network "forwarded_port", guest: 8080, host: 8080
     config.vm.network "forwarded_port", guest: 3000, host: 3000

     config.vm.provision "shell", inline: <<-SHELL
       # Install Docker CE from the official repository
       dnf config-manager --add-repo \
         https://download.docker.com/linux/centos/docker-ce.repo
       dnf install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

       # Start Docker and enable on boot
       systemctl enable --now docker

       # Add vagrant user to the docker group so they can run
       # docker commands without sudo
       usermod -aG docker vagrant

       # Verify installation
       docker --version
       docker compose version

       echo "Docker is ready. Log out and back in for group membership to take effect."
     SHELL
   end

After ``vagrant up``, SSH in and run Docker commands:

.. code-block:: bash

   vagrant ssh
   docker run --rm hello-world
   docker compose up -d


Kubernetes Lab
--------------

A multi-node Kubernetes cluster with one control plane and two worker nodes. Uses
``kubeadm`` for bootstrapping.

.. code-block:: ruby

   # -*- mode: ruby -*-
   # vi: set ft=ruby :

   # Cluster configuration
   MASTER_IP = "192.168.56.100"
   NODE_IPS = ["192.168.56.101", "192.168.56.102"]
   POD_CIDR = "10.244.0.0/16"
   TOKEN = "abcdef.0123456789abcdef"

   # Common provisioning script for all nodes
   $common_script = <<-SHELL
     # Disable swap (Kubernetes requirement)
     # Our boxes already have no swap, but be explicit
     swapoff -a

     # Load required kernel modules
     cat > /etc/modules-load.d/k8s.conf <<MODEOF
   overlay
   br_netfilter
   MODEOF
     modprobe overlay
     modprobe br_netfilter

     # Kernel parameters for Kubernetes networking
     cat > /etc/sysctl.d/k8s.conf <<SYSEOF
   net.bridge.bridge-nf-call-iptables  = 1
   net.bridge.bridge-nf-call-ip6tables = 1
   net.ipv4.ip_forward                 = 1
   SYSEOF
     sysctl --system

     # Install containerd
     dnf config-manager --add-repo \
       https://download.docker.com/linux/centos/docker-ce.repo
     dnf install -y containerd.io
     containerd config default > /etc/containerd/config.toml
     sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
     systemctl enable --now containerd

     # Add Kubernetes repository
     cat > /etc/yum.repos.d/kubernetes.repo <<REPOEOF
   [kubernetes]
   name=Kubernetes
   baseurl=https://pkgs.k8s.io/core:/stable:/v1.30/rpm/
   enabled=1
   gpgcheck=1
   gpgkey=https://pkgs.k8s.io/core:/stable:/v1.30/rpm/repodata/repomd.xml.key
   REPOEOF

     # Install Kubernetes components
     dnf install -y kubelet kubeadm kubectl
     systemctl enable kubelet
   SHELL

   # Control plane initialization script
   $master_script = <<-SHELL
     kubeadm init \
       --apiserver-advertise-address=#{MASTER_IP} \
       --pod-network-cidr=#{POD_CIDR} \
       --token=#{TOKEN}

     # Configure kubectl for the vagrant user
     mkdir -p /home/vagrant/.kube
     cp /etc/kubernetes/admin.conf /home/vagrant/.kube/config
     chown -R vagrant:vagrant /home/vagrant/.kube

     # Install Flannel CNI
     su - vagrant -c "kubectl apply -f \
       https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml"

     echo "Control plane is ready."
   SHELL

   # Worker node join script
   $worker_script = <<-SHELL
     kubeadm join #{MASTER_IP}:6443 \
       --token #{TOKEN} \
       --discovery-token-unsafe-skip-ca-verification

     echo "Worker node joined the cluster."
   SHELL

   Vagrant.configure("2") do |config|
     config.vm.box     = "virtio-vbox/rockylinux-9"
     config.vm.box_url = "https://abdelhaleemahmed.github.io/virtio-vbox/catalog/rockylinux-9.json"
     config.vm.synced_folder ".", "/vagrant", disabled: true

     if Vagrant.has_plugin?("vagrant-vbguest")
       config.vbguest.auto_update = false
     end

     # --- Control Plane ---
     config.vm.define "master" do |master|
       master.vm.hostname = "k8s-master"
       master.vm.network "private_network", ip: MASTER_IP

       master.vm.provider "virtualbox" do |vb|
         vb.memory = 4096
         vb.cpus = 2
         vb.name = "k8s-master"
       end

       master.vm.provision "shell", inline: $common_script
       master.vm.provision "shell", inline: $master_script
     end

     # --- Worker Nodes ---
     NODE_IPS.each_with_index do |ip, index|
       config.vm.define "worker#{index + 1}" do |worker|
         worker.vm.hostname = "k8s-worker#{index + 1}"
         worker.vm.network "private_network", ip: ip

         worker.vm.provider "virtualbox" do |vb|
           vb.memory = 2048
           vb.cpus = 2
           vb.name = "k8s-worker#{index + 1}"
         end

         worker.vm.provision "shell", inline: $common_script
         worker.vm.provision "shell", inline: $worker_script
       end
     end
   end

After ``vagrant up``, verify the cluster:

.. code-block:: bash

   vagrant ssh master
   kubectl get nodes
   kubectl get pods --all-namespaces

Expected output shows one master and two worker nodes in ``Ready`` state after a few
minutes for all pods to initialize.


Tips for All Examples
---------------------

- The examples use the published ``virtio-vbox/rockylinux-9`` box. To use a box you
  built yourself, replace it with the name shown by ``vagrant box list``.
- First ``vagrant up`` takes extra time for the VMDK-to-VDI conversion trigger.
- Run ``vagrant provision`` to re-run provisioners without rebuilding the VM.
- Run ``vagrant reload`` to reboot the VM and re-apply Vagrantfile network changes.
- Use ``vagrant snapshot save <name>`` before risky changes so you can roll back.
