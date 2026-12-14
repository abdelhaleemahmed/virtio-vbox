#!/bin/sh -eux

# Run apt fully non-interactively. Without this, tshark/wireshark-common's
# debconf prompt ("should non-superusers capture packets?") blocks the build
# waiting for input that never comes over Packer's non-interactive SSH.
export DEBIAN_FRONTEND=noninteractive

# ============================================================
# Modern CLI tools — bat, btop, ncdu, fzf, htop (from apt)
# ============================================================
apt-get update

# Preseed wireshark-common so its setuid question does not prompt.
echo "wireshark-common wireshark-common/install-setuid boolean false" | debconf-set-selections

# curl + ca-certificates aren't guaranteed on a minimal netinst; the GitHub
# binary installs below need them. tar is usually present but add it to be safe.
apt-get install -y curl ca-certificates tar

# Core CLI tools. Unlike Ubuntu 20.04, Debian 13 (trixie) packages btop, and
# Debian has no snap — so a plain apt install is enough.
apt-get install -y bat btop ncdu fzf htop tshark

# bat is installed as 'batcat' on Debian/Ubuntu — create symlink
ln -sf /usr/bin/batcat /usr/local/bin/bat

# ============================================================
# GitHub binary installs — eza, termshark (latest, matches the Ubuntu box)
# ============================================================

# eza — modern ls replacement
EZA_VERSION=$(curl -s https://api.github.com/repos/eza-community/eza/releases/latest | grep tag_name | cut -d '"' -f 4)
curl -Lo /tmp/eza.tar.gz "https://github.com/eza-community/eza/releases/download/${EZA_VERSION}/eza_x86_64-unknown-linux-gnu.tar.gz"
tar xzf /tmp/eza.tar.gz -C /usr/local/bin/
chmod +x /usr/local/bin/eza
rm -f /tmp/eza.tar.gz

# termshark — Wireshark TUI
TSHARK_VERSION=$(curl -s https://api.github.com/repos/gcla/termshark/releases/latest | grep tag_name | cut -d '"' -f 4)
curl -Lo /tmp/termshark.tar.gz "https://github.com/gcla/termshark/releases/download/${TSHARK_VERSION}/termshark_${TSHARK_VERSION#v}_linux_x64.tar.gz"
tar xzf /tmp/termshark.tar.gz -C /tmp/
cp /tmp/termshark_${TSHARK_VERSION#v}_linux_x64/termshark /usr/local/bin/
chmod +x /usr/local/bin/termshark
rm -rf /tmp/termshark*

# ============================================================
# Colored prompt — enable Debian's built-in color prompt
# ============================================================
sed -i 's/#force_color_prompt=yes/force_color_prompt=yes/' /home/vagrant/.bashrc

# ============================================================
# Aliases — modern tools where available
# ============================================================
cat > /etc/profile.d/vagrant-aliases.sh << 'ALIASES'
# Modern replacements
alias cat='bat --paging=never --style=plain'
alias ls='eza'
alias ll='eza -la'
alias la='eza -a'
alias tree='eza --tree'

# Colorized defaults
alias grep='grep --color=auto'
alias df='df -h'
alias free='free -h'
ALIASES
chmod 644 /etc/profile.d/vagrant-aliases.sh

# ============================================================
# History improvements — timestamps and larger history
# ============================================================
cat > /etc/profile.d/vagrant-history.sh << 'HISTORY'
export HISTTIMEFORMAT="%F %T "
export HISTSIZE=10000
export HISTFILESIZE=20000
HISTORY
chmod 644 /etc/profile.d/vagrant-history.sh

# ============================================================
# MOTD — system info on login
# ============================================================
cat > /etc/profile.d/vagrant-motd.sh << 'MOTD'
echo ""
echo "  OS:       $(grep PRETTY_NAME /etc/os-release | cut -d= -f2 | tr -d '"')"
echo "  Hostname: $(hostname)"
echo "  IP:       $(hostname -I | awk '{print $1}')"
echo "  Disk:     $(df -h / | awk 'NR==2{print $3 " / " $2 " (" $5 " used)"}')"
echo "  Uptime:   $(uptime -p)"
echo ""
MOTD
chmod 644 /etc/profile.d/vagrant-motd.sh

# ============================================================
# Journal size limit — prevent disk growth
# ============================================================
mkdir -p /etc/systemd/journald.conf.d
cat > /etc/systemd/journald.conf.d/size.conf << 'JOURNAL'
[Journal]
SystemMaxUse=50M
JOURNAL

# ============================================================
# Kernel parameters for lab VMs
# ============================================================
cat > /etc/sysctl.d/99-vagrant-lab.conf << 'SYSCTL'
# No swap — tell kernel to never try
vm.swappiness=0
# Disable IPv6 (lab simplicity)
net.ipv6.conf.all.disable_ipv6=1
net.ipv6.conf.default.disable_ipv6=1
SYSCTL

# ============================================================
# Disable auto-updates (prevent unexpected changes in labs)
# ============================================================
systemctl disable unattended-upgrades.service 2>/dev/null || true
systemctl disable apt-daily.timer 2>/dev/null || true
systemctl disable apt-daily-upgrade.timer 2>/dev/null || true

# ============================================================
# Enable cachefilesd for NFS performance
# ============================================================
apt-get install -y cachefilesd 2>/dev/null || true
systemctl enable cachefilesd 2>/dev/null || true
