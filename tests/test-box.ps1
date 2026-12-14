#Requires -Version 5.1
<#
.SYNOPSIS
    Automated verification for custom Vagrant boxes.

.DESCRIPTION
    Runs 30 checks (26 guest-side, 4 host-side) against a Vagrant box
    and reports pass/fail for each.

.PARAMETER BoxName
    The name of the Vagrant box to test (e.g., rockylinux-9-custom).

.EXAMPLE
    .\tests\test-box.ps1 -BoxName rockylinux-9-custom
#>

param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$BoxName
)

$ErrorActionPreference = "Stop"

$script:Pass = 0
$script:Fail = 0
$script:Total = 0

function Test-Check {
    param(
        [string]$Description,
        [string]$Result
    )
    $script:Total++
    if ($Result -eq "PASS") {
        $script:Pass++
        Write-Host "[PASS] $Description" -ForegroundColor Green
    }
    else {
        $script:Fail++
        Write-Host "[FAIL] $Description — $Result" -ForegroundColor Red
    }
}

function Invoke-GuestCmd {
    param([string]$Command)
    try {
        $output = vagrant ssh -c $Command 2>$null
        return ($output -join "`n").Trim()
    }
    catch {
        return ""
    }
}

Write-Host ""
Write-Host "Testing box: $BoxName"
Write-Host "============================================"

# Create temp directory
$TmpDir = Join-Path $env:TEMP ("test-box-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null

try {
    Push-Location $TmpDir

    # Init and start
    vagrant init $BoxName --minimal 2>&1 | Out-Null
    vagrant up 2>&1 | Out-Null

    # Wait for VDI conversion trigger to complete
    Start-Sleep -Seconds 10

    # --- Guest-side checks (1-26) ---

    # 1. Filesystem is ext4
    $output = Invoke-GuestCmd "df -T / | grep ext4"
    if ($output) {
        Test-Check "Filesystem is ext4" "PASS"
    }
    else {
        Test-Check "Filesystem is ext4" "expected ext4, not found"
    }

    # 2. Disk size ~64GB
    $output = Invoke-GuestCmd "lsblk -b -d -o NAME,SIZE | grep sda | awk '{print `$2}'"
    if ($output) {
        $sizeGb = [math]::Round([long]$output / 1073741824)
        if ($sizeGb -ge 60 -and $sizeGb -le 68) {
            Test-Check "Disk size ~64GB" "PASS"
        }
        else {
            Test-Check "Disk size ~64GB" "expected ~64GB, got ${sizeGb}GB"
        }
    }
    else {
        Test-Check "Disk size ~64GB" "could not read disk size"
    }

    # 3. Single partition
    $partCount = (Invoke-GuestCmd "lsblk | grep -c part").Trim()
    if ($partCount -eq "1") {
        Test-Check "Single partition" "PASS"
    }
    else {
        Test-Check "Single partition" "expected 1, got $partCount"
    }

    # 4. SELinux permissive
    $output = Invoke-GuestCmd "getenforce"
    if ($output -match "Permissive") {
        Test-Check "SELinux permissive" "PASS"
    }
    else {
        Test-Check "SELinux permissive" "expected Permissive, got $output"
    }

    # 5. Firewall inactive
    $output = Invoke-GuestCmd "systemctl is-active firewalld"
    if ($output -match "inactive") {
        Test-Check "Firewall inactive" "PASS"
    }
    else {
        Test-Check "Firewall inactive" "expected inactive, got $output"
    }

    # 6. fstrim.timer enabled
    $output = Invoke-GuestCmd "systemctl is-enabled fstrim.timer"
    if ($output -match "enabled") {
        Test-Check "fstrim.timer enabled" "PASS"
    }
    else {
        Test-Check "fstrim.timer enabled" "expected enabled, got $output"
    }

    # 7. No swap
    $swapLines = (Invoke-GuestCmd "swapon --show | wc -l").Trim()
    if ($swapLines -eq "0") {
        Test-Check "No swap" "PASS"
    }
    else {
        Test-Check "No swap" "expected 0 lines, got $swapLines"
    }

    # 8. vm.swappiness=0
    $output = Invoke-GuestCmd "sysctl vm.swappiness"
    if ($output -match "= 0") {
        Test-Check "vm.swappiness=0" "PASS"
    }
    else {
        Test-Check "vm.swappiness=0" "got $output"
    }

    # 9. Journal under 50MB
    $output = Invoke-GuestCmd "journalctl --disk-usage 2>/dev/null"
    if ($output -match "(\d+\.\d+)M") {
        $journalMb = [double]$Matches[1]
        if ($journalMb -le 50) {
            Test-Check "Journal under 50MB" "PASS"
        }
        else {
            Test-Check "Journal under 50MB" "expected <=50MB, got ${journalMb}MB"
        }
    }
    else {
        Test-Check "Journal under 50MB" "could not parse journal size"
    }

    # 10. Man pages work
    $output = Invoke-GuestCmd "man --version"
    if ($output) {
        Test-Check "Man pages work" "PASS"
    }
    else {
        Test-Check "Man pages work" "man not found"
    }

    # 11. History timestamps
    $output = Invoke-GuestCmd "source /etc/profile.d/vagrant-history.sh 2>/dev/null && echo `$HISTTIMEFORMAT"
    if ($output -match "%F") {
        Test-Check "History timestamps" "PASS"
    }
    else {
        Test-Check "History timestamps" "HISTTIMEFORMAT not set with %F"
    }

    # 12. Colored prompt
    $output = Invoke-GuestCmd "test -f /etc/profile.d/vagrant-prompt.sh && echo exists"
    if ($output -match "exists") {
        Test-Check "Colored prompt" "PASS"
    }
    else {
        Test-Check "Colored prompt" "vagrant-prompt.sh not found"
    }

    # 13. Aliases
    $output = Invoke-GuestCmd "test -f /etc/profile.d/vagrant-aliases.sh && echo exists"
    if ($output -match "exists") {
        Test-Check "Aliases" "PASS"
    }
    else {
        Test-Check "Aliases" "vagrant-aliases.sh not found"
    }

    # 14. MOTD
    $output = Invoke-GuestCmd "test -f /etc/profile.d/vagrant-motd.sh && echo exists"
    if ($output -match "exists") {
        Test-Check "MOTD" "PASS"
    }
    else {
        Test-Check "MOTD" "vagrant-motd.sh not found"
    }

    # 15-26. Tool checks
    $tools = @("htop", "jq", "tcpdump", "tmux", "vim", "btop", "ncdu", "fzf", "eza", "termshark", "git", "python3")
    foreach ($tool in $tools) {
        $output = Invoke-GuestCmd "which $tool"
        if ($output -and $output -notmatch "no $tool") {
            Test-Check "$tool installed" "PASS"
        }
        else {
            Test-Check "$tool installed" "$tool not found in PATH"
        }
    }

    # --- Host-side checks (27-30) ---

    # Get VM ID
    $vmId = ""
    $idFile = Join-Path $TmpDir ".vagrant\machines\default\virtualbox\id"
    if (Test-Path $idFile) {
        $vmId = (Get-Content $idFile).Trim()
    }

    if ($vmId) {
        $vmInfo = & VBoxManage showvminfo $vmId --machinereadable 2>$null | Out-String

        # 27. Disk is VDI
        if ($vmInfo -match "\.vdi") {
            Test-Check "Disk is VDI" "PASS"
        }
        else {
            Test-Check "Disk is VDI" "no .vdi found in VM info"
        }

        # 28. Discard on
        if ($vmInfo -match "discard.*on") {
            Test-Check "Discard enabled" "PASS"
        }
        else {
            Test-Check "Discard enabled" "discard not set to on"
        }

        # 29. Nonrotational on
        if ($vmInfo -match "nonrotational.*on") {
            Test-Check "Nonrotational enabled" "PASS"
        }
        else {
            Test-Check "Nonrotational enabled" "nonrotational not set to on"
        }
    }
    else {
        Test-Check "Disk is VDI" "could not determine VM ID"
        Test-Check "Discard enabled" "could not determine VM ID"
        Test-Check "Nonrotational enabled" "could not determine VM ID"
    }

    # 30. Guest Additions modules
    $output = Invoke-GuestCmd "modinfo vboxsf 2>&1"
    if ($output -match "version") {
        Test-Check "Guest Additions modules" "PASS"
    }
    else {
        Test-Check "Guest Additions modules" "vboxsf module not found"
    }

    # --- Summary ---
    Write-Host "============================================"
    Write-Host "Results: $($script:Pass)/$($script:Total) passed, $($script:Fail) failed"
    Write-Host ""

    if ($script:Fail -gt 0) {
        exit 1
    }
    else {
        exit 0
    }
}
finally {
    # Cleanup
    try {
        vagrant destroy -f 2>$null | Out-Null
    }
    catch { }
    Pop-Location
    Remove-Item -Recurse -Force $TmpDir -ErrorAction SilentlyContinue
}
