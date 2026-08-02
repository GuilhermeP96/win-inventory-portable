Set-StrictMode -Version Latest

function Get-BgInfoExe {
    param([Parameter(Mandatory = $true)][string]$ProjectRoot)

    $candidates = @(
        "C:\BGInfo\Bginfo64.exe",
        "C:\BGInfo\Bginfo.exe",
        (Join-Path $ProjectRoot "tools\bginfo\Bginfo64.exe"),
        (Join-Path $ProjectRoot "tools\bginfo\Bginfo.exe")
    )

    foreach ($c in $candidates) {
        if (Test-Path -LiteralPath $c) {
            return $c
        }
    }

    return $null
}

function Get-BgInfoConfig {
    param([Parameter(Mandatory = $true)][string]$ProjectRoot)

    $dirs = @("C:\BGInfo", (Join-Path $ProjectRoot "tools\bginfo"))
    foreach ($d in $dirs) {
        if (Test-Path -LiteralPath $d) {
            $bgi = Get-ChildItem -LiteralPath $d -Filter *.bgi -File -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($bgi) {
                return $bgi.FullName
            }
        }
    }
    return $null
}

function Invoke-BgInfoCollector {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$ProjectRoot
    )

    $exe = Get-BgInfoExe -ProjectRoot $ProjectRoot
    if (-not $exe) {
        return [ordered]@{ available = $false; reason = "bginfo_not_found" }
    }

    $cfg = Get-BgInfoConfig -ProjectRoot $ProjectRoot
    $ran = $false
    $exitCode = $null

    if ($cfg) {
        try {
            $proc = Start-Process -FilePath $exe -ArgumentList @("$cfg", "/silent", "/nolicprompt", "/timer:0") -PassThru -WindowStyle Hidden
            $done = $proc.WaitForExit(30000)
            if (-not $done) {
                try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch {}
            }
            $ran = $true
            $exitCode = if ($done) { $proc.ExitCode } else { -1 }
        }
        catch {
        }
    }

    return [ordered]@{
        available       = $true
        exe_path        = $exe
        config_path     = $cfg
        executed_silent = $ran
        exit_code       = $exitCode
    }
}
