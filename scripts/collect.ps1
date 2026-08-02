Set-StrictMode -Version Latest

. "$PSScriptRoot\collectors\collect-native.ps1"
. "$PSScriptRoot\collectors\collect-winpe.ps1"
. "$PSScriptRoot\collectors\collect-cpuz.ps1"
. "$PSScriptRoot\collectors\collect-bginfo.ps1"

function Invoke-CollectData {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$ProjectRoot,
        [Parameter(Mandatory = $true)][ValidateSet("Auto", "Normal", "WinPE")][string]$Mode,
        [Parameter(Mandatory = $true)][string]$OutputPath,
        [Parameter(Mandatory = $true)][string]$Language
    )

    Write-Host "[collect] starting"

    $outputDir = Split-Path -Parent $OutputPath
    if (-not (Test-Path -LiteralPath $outputDir)) {
        New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
    }

    $resolvedMode = $Mode
    if ($Mode -eq "Auto") {
        $resolvedMode = if (Test-IsWinPE) { "WinPE" } else { "Normal" }
    }

    Write-Host "[collect] mode=$resolvedMode"

    $raw = [ordered]@{
        schema           = "inventory.raw.v1"
        language         = $Language
        collected_at_utc = [DateTime]::UtcNow.ToString("o")
        mode_requested   = $Mode
        mode_resolved    = $resolvedMode
        host             = [ordered]@{
            computer_name = $env:COMPUTERNAME
            user_name     = $env:USERNAME
            domain        = $env:USERDOMAIN
        }
    }

    if ($resolvedMode -eq "WinPE") {
        Write-Host "[collect] running WinPE native collector"
        $raw.native = Invoke-WinPECollector
        $raw.cpuz = [ordered]@{ available = $false; skipped_in_winpe = $true }
    }
    else {
        Write-Host "[collect] running normal native collector"
        $raw.native = Invoke-NativeCollector
        Write-Host "[collect] running CPU-Z optional collector"
        $raw.cpuz = Invoke-CpuZCollector -ProjectRoot $ProjectRoot -OutputDir $outputDir
    }

    Write-Host "[collect] running BGInfo optional collector"
    $raw.bginfo = Invoke-BgInfoCollector -ProjectRoot $ProjectRoot

    Write-JsonUtf8 -Object $raw -Path $OutputPath -Depth 14 -WithBom
    Write-Host "[collect] raw output written"
    return $raw
}
