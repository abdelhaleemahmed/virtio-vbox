#!/usr/bin/env bash
#
# test-box.sh — Automated verification for custom Vagrant boxes
#
# Usage: ./tests/test-box.sh <box-name>
# Example: ./tests/test-box.sh rockylinux-9-custom
#
# Runs 30 checks (26 guest-side, 4 host-side) and reports pass/fail.
# Exit code: 0 if all pass, 1 if any fail.

set -euo pipefail

BOX_NAME="${1:-}"

if [[ -z "$BOX_NAME" ]]; then
    echo "Usage: $0 <box-name>"
    echo "Example: $0 rockylinux-9-custom"
    exit 1
fi

PASS=0
FAIL=0
TOTAL=0

check() {
    local description="$1"
    local result="$2"
    TOTAL=$((TOTAL + 1))
    if [[ "$result" == "PASS" ]]; then
        PASS=$((PASS + 1))
        echo "[PASS] $description"
    else
        FAIL=$((FAIL + 1))
        echo "[FAIL] $description — $result"
    fi
}

guest_cmd() {
    vagrant ssh -c "$1" 2>/dev/null
}

echo ""
echo "Testing box: $BOX_NAME"
echo "============================================"

# Create temp directory
TMPDIR=$(mktemp -d)
trap 'cd /; vagrant destroy -f 2>/dev/null; rm -rf "$TMPDIR"' EXIT
cd "$TMPDIR"

# Init and start
vagrant init "$BOX_NAME" --minimal > /dev/null 2>&1
vagrant up > /dev/null 2>&1

# Wait for VDI conversion trigger to complete (if applicable)
# The trigger runs on first vagrant up; give it time to finish
sleep 10

# --- Guest-side checks (1-26) ---

# 1. Filesystem is ext4
output=$(guest_cmd "df -T / | grep ext4" || true)
if [[ -n "$output" ]]; then
    check "Filesystem is ext4" "PASS"
else
    check "Filesystem is ext4" "expected ext4, not found"
fi

# 2. Disk size ~64GB
output=$(guest_cmd "lsblk -b -d -o NAME,SIZE | grep sda | awk '{print \$2}'" || true)
if [[ -n "$output" ]]; then
    size_gb=$(echo "$output" | awk '{printf "%.0f", $1/1073741824}')
    if [[ "$size_gb" -ge 60 && "$size_gb" -le 68 ]]; then
        check "Disk size ~64GB" "PASS"
    else
        check "Disk size ~64GB" "expected ~64GB, got ${size_gb}GB"
    fi
else
    check "Disk size ~64GB" "could not read disk size"
fi

# 3. Single partition
part_count=$(guest_cmd "lsblk | grep -c part" || echo "0")
part_count=$(echo "$part_count" | tr -d '[:space:]')
if [[ "$part_count" == "1" ]]; then
    check "Single partition" "PASS"
else
    check "Single partition" "expected 1, got $part_count"
fi

# 4. SELinux permissive
output=$(guest_cmd "getenforce" || true)
if echo "$output" | grep -qi "Permissive"; then
    check "SELinux permissive" "PASS"
else
    check "SELinux permissive" "expected Permissive, got $(echo $output | tr -d '[:space:]')"
fi

# 5. Firewall inactive
output=$(guest_cmd "systemctl is-active firewalld" || true)
if echo "$output" | grep -q "inactive"; then
    check "Firewall inactive" "PASS"
else
    check "Firewall inactive" "expected inactive, got $(echo $output | tr -d '[:space:]')"
fi

# 6. fstrim.timer enabled
output=$(guest_cmd "systemctl is-enabled fstrim.timer" || true)
if echo "$output" | grep -q "enabled"; then
    check "fstrim.timer enabled" "PASS"
else
    check "fstrim.timer enabled" "expected enabled, got $(echo $output | tr -d '[:space:]')"
fi

# 7. No swap
swap_lines=$(guest_cmd "swapon --show | wc -l" || echo "999")
swap_lines=$(echo "$swap_lines" | tr -d '[:space:]')
if [[ "$swap_lines" == "0" ]]; then
    check "No swap" "PASS"
else
    check "No swap" "expected 0 lines, got $swap_lines"
fi

# 8. vm.swappiness=0
output=$(guest_cmd "sysctl vm.swappiness" || true)
if echo "$output" | grep -q "= 0"; then
    check "vm.swappiness=0" "PASS"
else
    check "vm.swappiness=0" "got $(echo $output | tr -d '[:space:]')"
fi

# 9. Journal under 50MB
output=$(guest_cmd "journalctl --disk-usage 2>/dev/null" || true)
journal_mb=$(echo "$output" | grep -oP '\d+\.\d+M' | head -1 | tr -d 'M')
if [[ -n "$journal_mb" ]]; then
    journal_int=${journal_mb%.*}
    if [[ "$journal_int" -le 50 ]]; then
        check "Journal under 50MB" "PASS"
    else
        check "Journal under 50MB" "expected <=50MB, got ${journal_mb}MB"
    fi
else
    check "Journal under 50MB" "could not parse journal size"
fi

# 10. Man pages work
output=$(guest_cmd "man --version" || true)
if [[ -n "$output" ]]; then
    check "Man pages work" "PASS"
else
    check "Man pages work" "man not found"
fi

# 11. History timestamps
output=$(guest_cmd "source /etc/profile.d/vagrant-history.sh 2>/dev/null && echo \$HISTTIMEFORMAT" || true)
if echo "$output" | grep -q "%F"; then
    check "History timestamps" "PASS"
else
    check "History timestamps" "HISTTIMEFORMAT not set with %F"
fi

# 12. Colored prompt
output=$(guest_cmd "test -f /etc/profile.d/vagrant-prompt.sh && echo exists" || true)
if echo "$output" | grep -q "exists"; then
    check "Colored prompt" "PASS"
else
    check "Colored prompt" "vagrant-prompt.sh not found"
fi

# 13. Aliases
output=$(guest_cmd "test -f /etc/profile.d/vagrant-aliases.sh && echo exists" || true)
if echo "$output" | grep -q "exists"; then
    check "Aliases" "PASS"
else
    check "Aliases" "vagrant-aliases.sh not found"
fi

# 14. MOTD
output=$(guest_cmd "test -f /etc/profile.d/vagrant-motd.sh && echo exists" || true)
if echo "$output" | grep -q "exists"; then
    check "MOTD" "PASS"
else
    check "MOTD" "vagrant-motd.sh not found"
fi

# 15-26. Tool checks
tools=("htop" "jq" "tcpdump" "tmux" "vim" "btop" "ncdu" "fzf" "eza" "termshark" "git" "python3")
for tool in "${tools[@]}"; do
    output=$(guest_cmd "which $tool" || true)
    if [[ -n "$output" ]] && ! echo "$output" | grep -qi "no $tool"; then
        check "$tool installed" "PASS"
    else
        check "$tool installed" "$tool not found in PATH"
    fi
done

# --- Host-side checks (27-30) ---

# Get VM ID
VM_ID=$(vagrant id 2>/dev/null || true)
if [[ -z "$VM_ID" ]]; then
    # Fallback: parse from .vagrant directory
    VM_ID=$(cat .vagrant/machines/default/virtualbox/id 2>/dev/null || true)
fi

if [[ -n "$VM_ID" ]]; then
    vminfo=$(VBoxManage showvminfo "$VM_ID" --machinereadable 2>/dev/null || true)

    # 27. Disk is VDI
    if echo "$vminfo" | grep -qi '\.vdi'; then
        check "Disk is VDI" "PASS"
    else
        check "Disk is VDI" "no .vdi found in VM info"
    fi

    # 28. Discard on
    if echo "$vminfo" | grep -qi 'discard.*on'; then
        check "Discard enabled" "PASS"
    else
        check "Discard enabled" "discard not set to on"
    fi

    # 29. Nonrotational on
    if echo "$vminfo" | grep -qi 'nonrotational.*on'; then
        check "Nonrotational enabled" "PASS"
    else
        check "Nonrotational enabled" "nonrotational not set to on"
    fi
else
    check "Disk is VDI" "could not determine VM ID"
    check "Discard enabled" "could not determine VM ID"
    check "Nonrotational enabled" "could not determine VM ID"
fi

# 30. Guest Additions modules
output=$(guest_cmd "modinfo vboxsf 2>&1" || true)
if echo "$output" | grep -qi "version"; then
    check "Guest Additions modules" "PASS"
else
    check "Guest Additions modules" "vboxsf module not found"
fi

# --- Summary ---
echo "============================================"
echo "Results: $PASS/$TOTAL passed, $FAIL failed"
echo ""

if [[ "$FAIL" -gt 0 ]]; then
    exit 1
else
    exit 0
fi
