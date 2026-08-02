param(
    [Parameter(Mandatory = $true)][ValidateSet("all", "setup", "collect", "winpe", "normalize", "sales", "diagnose", "web")][string]$Command,
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$RemainingArgs
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. "$PSScriptRoot\lib\encoding.ps1"
. "$PSScriptRoot\lib\i18n.ps1"
. "$PSScriptRoot\setup.ps1"
. "$PSScriptRoot\collect.ps1"
. "$PSScriptRoot\normalize.ps1"
. "$PSScriptRoot\generate-sales.ps1"

Set-PortableEncoding

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$OutputDir = Join-Path $ProjectRoot "output"
$RawPath = Join-Path $OutputDir "inventory.raw.json"
$LatestPath = Join-Path $OutputDir "inventory.latest.json"
$Language = Get-AutoLanguage

if (-not (Test-Path -LiteralPath $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

switch ($Command) {
    "all" {
        Write-Host (Get-Text -Key "setup.start" -Language $Language)
        Invoke-Setup -ProjectRoot $ProjectRoot -TryOnline

        Write-Host (Get-Text -Key "collect.start" -Language $Language)
        Invoke-CollectData -ProjectRoot $ProjectRoot -Mode Auto -OutputPath $RawPath -Language $Language

        Write-Host (Get-Text -Key "normalize.start" -Language $Language)
        Invoke-NormalizeInventory -ProjectRoot $ProjectRoot -InputPath $RawPath -OutputPath $LatestPath -Language $Language

        Write-Host (Get-Text -Key "sales.start" -Language $Language)
        Invoke-GenerateSales -ProjectRoot $ProjectRoot -InventoryPath $LatestPath -Language $Language
    }
    "setup" {
        Invoke-Setup -ProjectRoot $ProjectRoot -TryOnline
    }
    "collect" {
        Invoke-CollectData -ProjectRoot $ProjectRoot -Mode Auto -OutputPath $RawPath -Language $Language
    }
    "winpe" {
        Invoke-CollectData -ProjectRoot $ProjectRoot -Mode WinPE -OutputPath $RawPath -Language $Language
    }
    "normalize" {
        Invoke-NormalizeInventory -ProjectRoot $ProjectRoot -InputPath $RawPath -OutputPath $LatestPath -Language $Language
    }
    "sales" {
        Invoke-GenerateSales -ProjectRoot $ProjectRoot -InventoryPath $LatestPath -Language $Language
    }
    "diagnose" {
        $diag = [ordered]@{
            project_root = $ProjectRoot
            language = $Language
            is_winpe = Test-IsWinPE
            powershell_version = $PSVersionTable.PSVersion.ToString()
            os_version = [Environment]::OSVersion.VersionString
            console_input_encoding = [Console]::InputEncoding.WebName
            console_output_encoding = [Console]::OutputEncoding.WebName
            current_culture_oem_codepage = [System.Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage
            has_systeminfo = [bool](Get-Command systeminfo -ErrorAction SilentlyContinue)
            has_wmic = [bool](Get-Command wmic -ErrorAction SilentlyContinue)
            has_cim = [bool](Get-Command Get-CimInstance -ErrorAction SilentlyContinue)
        }
        $diag | ConvertTo-Json -Depth 5 | Write-Host
    }
    "web" {
        $web = Join-Path $ProjectRoot "web\index.html"
        if (Test-Path -LiteralPath $web) {
            Start-Process $web | Out-Null
        } else {
            throw "web/index.html not found."
        }
    }
}

Write-Host (Get-Text -Key "done" -Language $Language)
