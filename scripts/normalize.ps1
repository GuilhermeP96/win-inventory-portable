Set-StrictMode -Version Latest

function To-Gb {
    param([Nullable[double]]$Bytes)
    if ($null -eq $Bytes) { return $null }
    return [Math]::Round(($Bytes / 1GB), 2)
}

function Invoke-NormalizeInventory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$ProjectRoot,
        [Parameter(Mandatory = $true)][string]$InputPath,
        [Parameter(Mandatory = $true)][string]$OutputPath,
        [Parameter(Mandatory = $true)][string]$Language
    )

    if (-not (Test-Path -LiteralPath $InputPath)) {
        throw "Raw input not found: $InputPath"
    }

    $rawJson = Read-PortableTextFile -Path $InputPath -PreferredEncoding "utf8"
    $raw = $rawJson | ConvertFrom-Json
    $isWinPe = $raw.mode_resolved -eq "WinPE"

    $native = $raw.native
    $wmicCpu = $null
    $wmicMemory = $null
    $wmicBaseboard = $null
    $wmicBios = $null
    $wmicDisks = $null

    if ($native -and $native.PSObject -and $native.PSObject.Properties["wmic_cpu"]) { $wmicCpu = $native.wmic_cpu }
    if ($native -and $native.PSObject -and $native.PSObject.Properties["wmic_memory"]) { $wmicMemory = $native.wmic_memory }
    if ($native -and $native.PSObject -and $native.PSObject.Properties["wmic_baseboard"]) { $wmicBaseboard = $native.wmic_baseboard }
    if ($native -and $native.PSObject -and $native.PSObject.Properties["wmic_bios"]) { $wmicBios = $native.wmic_bios }
    if ($native -and $native.PSObject -and $native.PSObject.Properties["wmic_disks"]) { $wmicDisks = $native.wmic_disks }

    $os = $native.operating_system
    $cs = $native.computer_system
    $bios = $native.bios
    $base = $native.baseboard

    $cpuList = @()
    if ($native.cpu) {
        foreach ($c in $native.cpu) {
            $cpuList += [ordered]@{
                name               = $c.Name
                cores              = $c.NumberOfCores
                logical_processors = $c.NumberOfLogicalProcessors
                max_clock_mhz      = $c.MaxClockSpeed
            }
        }
    }

    $memory = @()
    $ramTotal = 0.0
    if ($native.memory_modules) {
        foreach ($m in $native.memory_modules) {
            $gb = To-Gb -Bytes ([double]$m.Capacity)
            if ($gb) { $ramTotal += $gb }
            $memory += [ordered]@{
                capacity_gb  = $gb
                speed_mhz    = $m.Speed
                manufacturer = $m.Manufacturer
                part_number  = $m.PartNumber
                serial       = $m.SerialNumber
                bank_label   = $m.BankLabel
            }
        }
    }

    $disks = @()
    if ($native.disks) {
        foreach ($d in $native.disks) {
            $disks += [ordered]@{
                model     = $d.Model
                interface = $d.InterfaceType
                serial    = $d.SerialNumber
                size_gb   = To-Gb -Bytes ([double]$d.Size)
            }
        }
    }

    $gpus = @()
    if ($native.gpus) {
        foreach ($g in $native.gpus) {
            $gpus += [ordered]@{
                name           = $g.Name
                driver_version = $g.DriverVersion
                vram_gb        = To-Gb -Bytes ([double]$g.AdapterRAM)
            }
        }
    }

    $network = @()
    if ($native.network_adapters) {
        foreach ($n in $native.network_adapters) {
            $network += [ordered]@{
                name      = $n.Name
                mac       = $n.MACAddress
                enabled   = $n.NetEnabled
                speed_bps = $n.Speed
            }
        }
    }

    $inventory = [ordered]@{
        schema_version   = "1.0"
        generated_at_utc = [DateTime]::UtcNow.ToString("o")
        language         = $Language
        collection_mode  = $raw.mode_resolved
        environment      = [ordered]@{
            is_winpe      = $isWinPe
            computer_name = $raw.host.computer_name
            user_name     = $raw.host.user_name
            domain        = $raw.host.domain
        }
        machine          = [ordered]@{
            manufacturer = $cs.Manufacturer
            model        = $cs.Model
            system_type  = $cs.SystemType
            total_ram_gb = [Math]::Round($ramTotal, 2)
            os_caption   = $os.Caption
            os_version   = $os.Version
            os_build     = $os.BuildNumber
        }
        firmware         = [ordered]@{
            bios_vendor              = $bios.Manufacturer
            bios_version             = $bios.SMBIOSBIOSVersion
            bios_release_date        = $bios.ReleaseDate
            bios_serial              = $bios.SerialNumber
            motherboard_manufacturer = $base.Manufacturer
            motherboard_product      = $base.Product
            motherboard_serial       = $base.SerialNumber
        }
        hardware         = [ordered]@{
            cpu              = $cpuList
            memory_modules   = $memory
            disks            = $disks
            gpus             = $gpus
            network_adapters = $network
        }
        tooling          = [ordered]@{
            cpuz          = $raw.cpuz
            bginfo        = $raw.bginfo
            native_source = $native.source
        }
        raw_refs         = [ordered]@{
            systeminfo_text = $native.systeminfo_text
            wmic_cpu        = $wmicCpu
            wmic_memory     = $wmicMemory
            wmic_baseboard  = $wmicBaseboard
            wmic_bios       = $wmicBios
            wmic_disks      = $wmicDisks
        }
    }

    Write-JsonUtf8 -Object $inventory -Path $OutputPath -Depth 18 -WithBom

    $jsPath = Join-Path (Split-Path -Parent $OutputPath) "inventory.latest.js"
    $jsonNoBom = $inventory | ConvertTo-Json -Depth 18
    $js = "window.__INVENTORY__ = $jsonNoBom;"
    Write-Utf8File -Path $jsPath -Content $js -WithBom:$false

    return $inventory
}
