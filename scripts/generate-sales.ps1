Set-StrictMode -Version Latest

function Get-Template {
    param(
        [Parameter(Mandatory = $true)][string]$Path
    )
    return Get-Content -LiteralPath $Path -Raw -Encoding UTF8
}

function Apply-Template {
    param(
        [Parameter(Mandatory = $true)][string]$Template,
        [Parameter(Mandatory = $true)][hashtable]$Map
    )

    $result = $Template
    foreach ($k in $Map.Keys) {
        $token = "{{" + $k + "}}"
        $value = [string]$Map[$k]
        $result = $result.Replace($token, $value)
    }
    return $result
}

function Invoke-GenerateSales {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$ProjectRoot,
        [Parameter(Mandatory = $true)][string]$InventoryPath,
        [Parameter(Mandatory = $true)][string]$Language
    )

    if (-not (Test-Path -LiteralPath $InventoryPath)) {
        throw "Inventory file not found: $InventoryPath"
    }

    $invJson = Read-PortableTextFile -Path $InventoryPath -PreferredEncoding "utf8"
    $inv = $invJson | ConvertFrom-Json

    $cpu = if ($inv.hardware.cpu.Count -gt 0) { $inv.hardware.cpu[0].name } else { "Unknown CPU" }
    $gpu = if ($inv.hardware.gpus.Count -gt 0) { $inv.hardware.gpus[0].name } else { "Unknown GPU" }
    $ram = if ($inv.machine.total_ram_gb) { "$($inv.machine.total_ram_gb) GB" } else { "Unknown" }
    $disk = if ($inv.hardware.disks.Count -gt 0) { "$($inv.hardware.disks[0].model) ($($inv.hardware.disks[0].size_gb) GB)" } else { "Unknown storage" }

    $map = @{
        "COMPUTER_NAME"   = [string]$inv.environment.computer_name
        "MANUFACTURER"    = [string]$inv.machine.manufacturer
        "MODEL"           = [string]$inv.machine.model
        "CPU"             = [string]$cpu
        "RAM"             = [string]$ram
        "GPU"             = [string]$gpu
        "DISK"            = [string]$disk
        "OS"              = [string]$inv.machine.os_caption
        "BIOS"            = [string]$inv.firmware.bios_version
        "COLLECTION_MODE" = [string]$inv.collection_mode
        "GENERATED_AT"    = [string]$inv.generated_at_utc
    }

    $tplDir = Join-Path $ProjectRoot "templates"
    $outDir = Join-Path $ProjectRoot "output"

    $pt = Apply-Template -Template (Get-Template -Path (Join-Path $tplDir "sales.pt-BR.txt.tpl")) -Map $map
    $en = Apply-Template -Template (Get-Template -Path (Join-Path $tplDir "sales.en.txt.tpl")) -Map $map
    $md = Apply-Template -Template (Get-Template -Path (Join-Path $tplDir "spec-sheet.md.tpl")) -Map $map

    Write-Utf8File -Path (Join-Path $outDir "sale_description.pt-BR.txt") -Content $pt -WithBom
    Write-Utf8File -Path (Join-Path $outDir "sale_description.en.txt") -Content $en -WithBom
    Write-Utf8File -Path (Join-Path $outDir "spec_sheet.md") -Content $md -WithBom

    return [ordered]@{
        pt_br    = (Join-Path $outDir "sale_description.pt-BR.txt")
        en_us    = (Join-Path $outDir "sale_description.en.txt")
        markdown = (Join-Path $outDir "spec_sheet.md")
    }
}
