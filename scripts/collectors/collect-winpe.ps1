Set-StrictMode -Version Latest

function Test-IsWinPE {
    [CmdletBinding()]
    param()

    try {
        $miniNt = Get-Item -Path "HKLM:\SYSTEM\CurrentControlSet\Control\MiniNT" -ErrorAction SilentlyContinue
        if ($miniNt) {
            return $true
        }
    }
    catch {
    }

    if (Test-Path -LiteralPath "X:\Windows\System32") {
        return $true
    }

    return $false
}

function Invoke-CmdSafe {
    param([Parameter(Mandatory = $true)][string]$CommandLine)

    try {
        return (Invoke-ExternalText -FilePath "cmd.exe" -Arguments @("/d", "/c", $CommandLine) -PreferredEncoding "oem")
    }
    catch {
        return ""
    }
}

function Invoke-WinPECollector {
    [CmdletBinding()]
    param()

    $systemInfo = Invoke-CmdSafe -CommandLine "systeminfo"
    $wmicCpu = Invoke-CmdSafe -CommandLine "wmic cpu get Name,NumberOfCores,MaxClockSpeed /format:list"
    $wmicMem = Invoke-CmdSafe -CommandLine "wmic memorychip get Capacity,Speed,Manufacturer,PartNumber /format:list"
    $wmicBoard = Invoke-CmdSafe -CommandLine "wmic baseboard get Product,Manufacturer,SerialNumber /format:list"
    $wmicBios = Invoke-CmdSafe -CommandLine "wmic bios get SMBIOSBIOSVersion,Manufacturer,ReleaseDate,SerialNumber /format:list"
    $wmicDisk = Invoke-CmdSafe -CommandLine "wmic diskdrive get Model,Size,InterfaceType,SerialNumber /format:list"

    $result = [ordered]@{
        source            = "winpe"
        collected_at_utc  = [DateTime]::UtcNow.ToString("o")
        is_winpe_detected = Test-IsWinPE
        systeminfo_text   = $systemInfo
        wmic_cpu          = $wmicCpu
        wmic_memory       = $wmicMem
        wmic_baseboard    = $wmicBoard
        wmic_bios         = $wmicBios
        wmic_disks        = $wmicDisk
    }

    return $result
}
