# New-AnswerIso.ps1
# Build a small ISO9660+Joliet CD image from a file or folder using Windows'
# built-in IMAPI2 (Image Mastering API) -- NO external tool (oscdimg / xorriso /
# mkisofs) and NO download required. Purpose-built for delivering a Windows
# Setup answer file (Autounattend.xml) on a CD when the bento/Packer `cd_files`
# step has no CD-ISO creation tool available on the host.
#
# Windows Setup auto-detects `Autounattend.xml` at the ROOT of removable media,
# so put the answer file at the ISO root (this script does that) and attach the
# resulting ISO to the VM as a DVD (e.g. via VBoxManage storageattach).
#
# A floppy is NOT a substitute: Packer's FAT12 writer stores the file under an
# 8.3 short name (AUTOUN~1.XML) and Setup, which looks for "autounattend.xml",
# ignores it. A CD (ISO9660+Joliet) keeps the long name, so Setup finds it.
#
# Usage:
#   # single file -> placed at the ISO root as-is
#   pwsh -File New-AnswerIso.ps1 -SourcePath C:\path\Autounattend.xml -OutputIso C:\win10-iso\autounattend.iso
#
#   # a whole folder -> its CONTENTS go to the ISO root
#   pwsh -File New-AnswerIso.ps1 -SourcePath C:\win10-iso\unattend-stage -OutputIso C:\win10-iso\autounattend.iso -VolumeName UNATTEND
#
# Then attach it (VirtualBox example, free SATA port):
#   VBoxManage storageattach <vm> --storagectl "SATA Controller" --port 10 --device 0 --type dvddrive --medium C:\win10-iso\autounattend.iso

[CmdletBinding()]
param(
  [Parameter(Mandatory)] [string]$SourcePath,                  # file OR directory to burn at the ISO root
  [Parameter(Mandatory)] [string]$OutputIso,                   # path of the .iso to create
  [string]$VolumeName = 'UNATTEND'                             # ISO volume label (<= 32 chars)
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $SourcePath)) { throw "SourcePath not found: $SourcePath" }

# If a single file was given, stage it alone in a temp dir so AddTree adds just
# that file to the ISO root. If a directory was given, burn its contents.
$item = Get-Item -LiteralPath $SourcePath
if ($item.PSIsContainer) {
  $stageDir = $item.FullName
  $tempStage = $null
} else {
  $tempStage = Join-Path ([System.IO.Path]::GetTempPath()) ("answeriso_" + [System.IO.Path]::GetRandomFileName())
  New-Item -ItemType Directory -Path $tempStage | Out-Null
  Copy-Item -LiteralPath $item.FullName -Destination (Join-Path $tempStage $item.Name)
  $stageDir = $tempStage
}

# .NET helper that copies the COM IStream returned by IMAPI2 to a file. Requires
# /unsafe because the IStream.Read signature takes a byte-count pointer.
if (-not ('IsoStreamWriter' -as [type])) {
  Add-Type -CompilerOptions '/unsafe' -TypeDefinition @'
using System;
public static class IsoStreamWriter {
  public unsafe static void Write(string path, object comStream, int blockSize, int totalBlocks) {
    int bytes = 0;
    byte[] buf = new byte[blockSize];
    var pBytes = (IntPtr)(&bytes);
    var output = System.IO.File.Create(path);          // create/truncate
    var stream = comStream as System.Runtime.InteropServices.ComTypes.IStream;
    if (stream == null) throw new ArgumentException("comStream is not an IStream");
    while (totalBlocks-- > 0) {
      stream.Read(buf, blockSize, pBytes);
      output.Write(buf, 0, bytes);
    }
    output.Flush();
    output.Close();
  }
}
'@
}

try {
  $fsi = New-Object -ComObject IMAPI2FS.MsftFileSystemImage
  $fsi.FileSystemsToCreate = 3            # 1=ISO9660, 2=Joliet -> 3 = both (keeps long filenames)
  $fsi.VolumeName = $VolumeName
  $fsi.Root.AddTree($stageDir, $false)    # $false => add the CONTENTS of $stageDir to the ISO root
  $result = $fsi.CreateResultImage()

  $outDir = Split-Path -Parent $OutputIso
  if ($outDir -and -not (Test-Path -LiteralPath $outDir)) { New-Item -ItemType Directory -Path $outDir | Out-Null }

  [IsoStreamWriter]::Write($OutputIso, $result.ImageStream, $result.BlockSize, $result.TotalBlocks)
}
finally {
  if ($tempStage -and (Test-Path -LiteralPath $tempStage)) { Remove-Item -LiteralPath $tempStage -Recurse -Force }
}

$sizeKB = [math]::Round((Get-Item -LiteralPath $OutputIso).Length / 1KB, 1)
Write-Host "Created $OutputIso ($sizeKB KB, volume '$VolumeName')."

# Optional self-check: mount, list the root, unmount.
try {
  $img = Mount-DiskImage -ImagePath $OutputIso -PassThru
  $drive = ($img | Get-Volume).DriveLetter
  Write-Host "Root of the ISO:"
  Get-ChildItem "${drive}:\" | Select-Object Name, Length | Format-Table -AutoSize | Out-String | Write-Host
  Dismount-DiskImage -ImagePath $OutputIso | Out-Null
} catch {
  Write-Host "(skipped mount self-check: $_)"
}
