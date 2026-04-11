#!/bin/sh -eux

# ============================================================
# EPEL packages — bat, btop, ncdu, fzf, htop
# ============================================================
dnf -y install epel-release
dnf -y install bat btop ncdu fzf htop

# ============================================================
# GitHub binary installs — eza, termshark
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
# Colored prompt — green user@host, blue directory
# ============================================================
cat > /etc/profile.d/vagrant-prompt.sh << 'PROMPT'
if [ "$PS1" ]; then
  PS1='\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
fi
PROMPT
chmod 644 /etc/profile.d/vagrant-prompt.sh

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
echo "  OS:       $(cat /etc/redhat-release 2>/dev/null || grep PRETTY_NAME /etc/os-release | cut -d= -f2 | tr -d '"')"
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
# Disable IPv6 (already disabled in kickstart, ensure it stays off)
net.ipv6.conf.all.disable_ipv6=1
net.ipv6.conf.default.disable_ipv6=1
SYSCTL

# ============================================================
# Disable auto-updates (prevent unexpected changes in labs)
# ============================================================
systemctl disable dnf-automatic.timer 2>/dev/null || true
systemctl disable dnf-automatic-install.timer 2>/dev/null || true

# ============================================================
# Enable cachefilesd for NFS performance
# ============================================================
systemctl enable cachefilesd 2>/dev/null || true
