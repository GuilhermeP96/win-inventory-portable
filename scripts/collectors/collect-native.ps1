Set-StrictMode -Version Latest

function Get-CimSafe {
    param(
        [Parameter(Mandatory = $true)][string]$ClassName,
        [string[]]$Properties
    )

    try {
        if ($Properties -and $Properties.Count -gt 0) {
            return Get-CimInstance -ClassName $ClassName -Property $Properties -ErrorAction Stop
        }
        return Get-CimInstance -ClassName $ClassName -ErrorAction Stop
    }
    catch {
        return $null
    }
}

function Invoke-NativeCollector {
    [CmdletBinding()]
    param()

    $os = Get-CimSafe -ClassName Win32_OperatingSystem
    $cs = Get-CimSafe -ClassName Win32_ComputerSystem
    $bios = Get-CimSafe -ClassName Win32_BIOS
    $base = Get-CimSafe -ClassName Win32_BaseBoard
    $cpu = Get-CimSafe -ClassName Win32_Processor
    $mem = Get-CimSafe -ClassName Win32_PhysicalMemory
    $disk = Get-CimSafe -ClassName Win32_DiskDrive
    $gpu = Get-CimSafe -ClassName Win32_VideoController
    $net = Get-CimSafe -ClassName Win32_NetworkAdapter -Properties Name, MACAddress, NetEnabled, Speed, PhysicalAdapter

    $systemInfoText = ""
    try {
        $systemInfoText = Invoke-ExternalText -FilePath "systeminfo" -PreferredEncoding "oem"
    }
    catch {
    }

    $result = [ordered]@{
        source           = "native"
        collected_at_utc = [DateTime]::UtcNow.ToString("o")
        computer_system  = if ($cs) {
            [ordered]@{
                Manufacturer        = $cs.Manufacturer
                Model               = $cs.Model
                SystemType          = $cs.SystemType
                TotalPhysicalMemory = $cs.TotalPhysicalMemory
                Name                = $cs.Name
                UserName            = $cs.UserName
            }
        }
        else { $null }
        operating_system = if ($os) {
            [ordered]@{
                Caption        = $os.Caption
                Version        = $os.Version
                BuildNumber    = $os.BuildNumber
                OSArchitecture = $os.OSArchitecture
                LastBootUpTime = $os.LastBootUpTime
            }
        }
        else { $null }
        bios             = if ($bios) {
            [ordered]@{
                Manufacturer      = $bios.Manufacturer
                SMBIOSBIOSVersion = $bios.SMBIOSBIOSVersion
                ReleaseDate       = $bios.ReleaseDate
                SerialNumber      = $bios.SerialNumber
            }
        }
        else { $null }
        baseboard        = if ($base) {
            [ordered]@{
                Manufacturer = $base.Manufacturer
                Product      = $base.Product
                SerialNumber = $base.SerialNumber
            }
        }
        else { $null }
        cpu              = if ($cpu) {
            @($cpu | ForEach-Object {
                    [ordered]@{
                        Name                      = $_.Name
                        NumberOfCores             = $_.NumberOfCores
                        NumberOfLogicalProcessors = $_.NumberOfLogicalProcessors
                        MaxClockSpeed             = $_.MaxClockSpeed
                        Manufacturer              = $_.Manufacturer
                    }
                })
        }
        else { @() }
        memory_modules   = if ($mem) {
            @($mem | ForEach-Object {
                    [ordered]@{
                        Capacity     = $_.Capacity
                        Speed        = $_.Speed
                        Manufacturer = $_.Manufacturer
                        PartNumber   = $_.PartNumber
                        SerialNumber = $_.SerialNumber
                        BankLabel    = $_.BankLabel
                    }
                })
        }
        else { @() }
        disks            = if ($disk) {
            @($disk | ForEach-Object {
                    [ordered]@{
                        Model         = $_.Model
                        InterfaceType = $_.InterfaceType
                        SerialNumber  = $_.SerialNumber
                        Size          = $_.Size
                    }
                })
        }
        else { @() }
        gpus             = if ($gpu) {
            @($gpu | ForEach-Object {
                    [ordered]@{
                        Name          = $_.Name
                        DriverVersion = $_.DriverVersion
                        AdapterRAM    = $_.AdapterRAM
                    }
                })
        }
        else { @() }
        network_adapters = if ($net) {
            @($net | Where-Object { $_.PhysicalAdapter -eq $true } | ForEach-Object {
                    [ordered]@{
                        Name            = $_.Name
                        MACAddress      = $_.MACAddress
                        NetEnabled      = $_.NetEnabled
                        Speed           = $_.Speed
                        PhysicalAdapter = $_.PhysicalAdapter
                    }
                })
        }
        else { @() }
        systeminfo_text  = $systemInfoText
    }

    return $result
}
