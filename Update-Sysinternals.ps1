<#
.SYNOPSIS
    Downloads and installs or updates the Microsoft Sysinternals Suite on Windows.

.DESCRIPTION
    Update-Sysinternals.ps1 automates downloading and maintaining a local copy of
    the Microsoft Sysinternals Suite. When executed, the script:
      1. Creates the target installation directory (default: C:\SysInt) if it does not exist.
      2. Adds the installation directory to both the current session and Machine-level PATH.
      3. Removes any previous SysinternalsSuite.zip archive.
      4. Downloads the latest SysinternalsSuite.zip via BITS (Start-BitsTransfer) and unblocks it.
      5. Removes previously extracted Sysinternals tools from the target directory.
      6. Extracts the newly downloaded archive into the target directory.

.PARAMETER SysIntPath
    The local directory where the Sysinternals Suite will be stored and added to PATH.
    Defaults to 'C:\SysInt'.

.PARAMETER Url
    The download URL for the Sysinternals Suite ZIP archive.
    Defaults to 'https://download.sysinternals.com/files/SysinternalsSuite.zip'.

.EXAMPLE
    .\Update-Sysinternals.ps1
    Downloads and extracts the latest Sysinternals Suite into C:\SysInt and adds
    C:\SysInt to the Machine PATH environment variable.

.EXAMPLE
    .\Update-Sysinternals.ps1 -SysIntPath 'C:\Tools\Sysinternals'
    Downloads and extracts the latest Sysinternals Suite into C:\Tools\Sysinternals
    and registers that directory on the Machine PATH.

.NOTES
    File Name : Update-Sysinternals.ps1
    Version   : 1.0
    Author    : Neil Clinch
    Requires  : Run as Administrator to update the Machine-level PATH environment variable.
                Requires the BitsTransfer module (built into Windows PowerShell).

.LINK
    https://github.com/nclinch/UpdateSysInternalsSuite

.LINK
    https://learn.microsoft.com/en-us/sysinternals/downloads/sysinternals-suite
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [string]$SysIntPath = 'C:\SysInt',

    [Parameter(Mandatory = $false)]
    [string]$Url = 'https://download.sysinternals.com/files/SysinternalsSuite.zip'
)

function Set-PathVariable {
    <#
    .SYNOPSIS
        Adds and/or removes entries from the Machine-level PATH environment variable.

    .DESCRIPTION
        Splits the current PATH environment variable, removes any existing matching
        entries for -AddPath (to avoid duplicates) and -RemovePath, appends -AddPath
        if provided, updates the current process $env:Path, and persists the updated
        value to the Machine-level PATH environment variable.

    .PARAMETER AddPath
        Directory path to add to the PATH environment variable (deduplicated).

    .PARAMETER RemovePath
        Directory path to remove from the PATH environment variable.

    .EXAMPLE
        Set-PathVariable -AddPath 'C:\SysInt'
        Adds C:\SysInt to the current session and Machine PATH without duplicating it.

    .EXAMPLE
        Set-PathVariable -RemovePath 'C:\OldTools'
        Removes C:\OldTools from the current session and Machine PATH.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [string]$AddPath,

        [Parameter(Mandatory = $false)]
        [string]$RemovePath
    )

    # Build escaped regex patterns for any paths being added (dedup) or removed.
    $regexPaths = @()
    if ($PSBoundParameters.Keys -contains 'AddPath') {
        $regexPaths += [regex]::Escape($AddPath)
    }

    if ($PSBoundParameters.Keys -contains 'RemovePath') {
        $regexPaths += [regex]::Escape($RemovePath)
    }

    # Filter out matching existing entries from the current PATH list.
    $arrPath = $env:Path -split ';'
    foreach ($path in $regexPaths) {
        $arrPath = $arrPath | Where-Object { $_ -notmatch "^$path\\?" }
    }

    # Reconstruct PATH (appending AddPath when specified) and persist at Machine scope.
    if ($AddPath) {
        $env:Path = ($arrPath + $AddPath) -join ';'
    }
    else {
        $env:Path = $arrPath -join ';'
    }

    [System.Environment]::SetEnvironmentVariable('Path', $env:Path, [System.EnvironmentVariableTarget]::Machine)
}

# Resolve archive filename and full destination path.
$File = Split-Path -Path $Url -Leaf
if ([string]::IsNullOrWhiteSpace($File)) {
    $File = 'SysinternalsSuite.zip'
}
$FilePath = Join-Path -Path $SysIntPath -ChildPath $File

# 1. Create the Sysinternals installation directory if it does not already exist.
if (-not (Test-Path -Path $SysIntPath)) {
    New-Item -Path $SysIntPath -ItemType Directory | Out-Null
}

# 2. Ensure the installation directory is registered on the Machine PATH.
Set-PathVariable -AddPath $SysIntPath

# 3. Remove any previous SysinternalsSuite.zip archive before downloading.
if (Test-Path -Path $FilePath) {
    Remove-Item -Path $FilePath -Force
}

# 4. Download the latest SysinternalsSuite.zip using BITS, unblock it, and clear old tools.
try {
    Start-BitsTransfer -Source $Url -Destination $FilePath

    # Remove the Zone.Identifier alternate data stream so tools run without SmartScreen/security prompts.
    Unblock-File -Path $FilePath

    # Remove previously extracted tools while keeping the newly downloaded ZIP file intact.
    Get-ChildItem -Path $SysIntPath |
        Where-Object { $_.Name -notmatch [regex]::Escape($File) } |
        Remove-Item -Force
}
catch {
    Write-Output "Unable to download $Url"
}

# 5. Extract all Sysinternals utilities from the downloaded ZIP archive.
try {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($FilePath, $SysIntPath)
}
catch {
    # Known upstream issue where SysinternalsSuite.zip occasionally contains duplicate entries (e.g. Dbgview).
    Write-Host "Duplicate file in SysinternalsSuite.zip.`nhttps://social.technet.microsoft.com/Forums/office/en-US/b11309ab-6e10-43f0-bc82-38ca230bfac7/two-dbgview-executables-why?forum=miscutils"
}
