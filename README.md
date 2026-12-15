# UpdateSysInternalsSuite

A PowerShell script ([Update-Sysinternals.ps1](Update-Sysinternals.ps1)) that automatically downloads, updates, and configures the [Microsoft Sysinternals Suite](https://learn.microsoft.com/en-us/sysinternals/downloads/sysinternals-suite) on Windows.

## What It Does

1. Creates the installation directory (`C:\SysInt` by default) if it does not exist.
2. Registers the installation directory on the **Machine-level `PATH`** environment variable (deduplicated via `Set-PathVariable`) so all Sysinternals tools can be run from any terminal.
3. Removes any previous `SysinternalsSuite.zip` archive.
4. Downloads the latest `SysinternalsSuite.zip` using **BITS** (`Start-BitsTransfer`) and unblocks the file (`Unblock-File`).
5. Removes old extracted Sysinternals files and extracts the fresh suite into the installation directory.

## Prerequisites

- **Windows** with PowerShell (built-in `BitsTransfer` module).
- **Administrator privileges** (required to update the Machine-level `PATH` environment variable).

## Usage

Run from an **elevated (Administrator)** PowerShell prompt:

```powershell
# Default installation to C:\SysInt
.\Update-Sysinternals.ps1

# Custom installation directory
.\Update-Sysinternals.ps1 -SysIntPath 'C:\Tools\Sysinternals'

# View built-in PowerShell documentation
Get-Help .\Update-Sysinternals.ps1 -Full
```

## Parameters

| Parameter | Default | Description |
|---|---|---|
| `-SysIntPath` | `C:\SysInt` | Target directory where Sysinternals tools are extracted and added to Machine `PATH`. |
| `-Url` | `https://download.sysinternals.com/files/SysinternalsSuite.zip` | Download URL for the Sysinternals Suite ZIP archive. |

## Functions

### `Set-PathVariable`
Helper function included in `Update-Sysinternals.ps1` that safely adds (`-AddPath`) and/or removes (`-RemovePath`) entries from both the active session `$env:Path` and the persistent Machine-level `PATH` environment variable without creating duplicates.

## Notes

- Occasionally Microsoft's upstream `SysinternalsSuite.zip` archive has contained duplicate filenames (such as `Dbgview`), which `ZipFile::ExtractToDirectory` flags; the script catches and reports this known issue cleanly.
- Open a new terminal window after first-time installation for the updated Machine `PATH` to take effect across other shells.
