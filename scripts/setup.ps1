Set-StrictMode -Version Latest

function Copy-BgInfoIfAvailable {
    param([string]$ProjectRoot)

    $dst = Join-Path $ProjectRoot "tools\bginfo"
    $src = "C:\BGInfo"
    $copied = @()

    if (Test-Path -LiteralPath $src) {
        $files = Get-ChildItem -LiteralPath $src -File -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -match "(?i)^bginfo.*\.exe$" -or $_.Extension -eq ".bgi"
        }
        foreach ($f in $files) {
            $target = Join-Path $dst $f.Name
            Copy-Item -LiteralPath $f.FullName -Destination $target -Force
            $copied += $target
        }
    }

    return $copied
}

function Get-DownloadFile {
    param(
        [Parameter(Mandatory = $true)][string]$Url,
        [Parameter(Mandatory = $true)][string]$OutFile
    )

    try {
        Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing -TimeoutSec 25
        return $true
    }
    catch {
        return $false
    }
}

function Invoke-Setup {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$ProjectRoot,
        [switch]$TryOnline
    )

    $toolsCpuz = Join-Path $ProjectRoot "tools\cpuz"
    $toolsBg = Join-Path $ProjectRoot "tools\bginfo"
    $logs = Join-Path $ProjectRoot "logs"
    $out = Join-Path $ProjectRoot "output"

    foreach ($dir in @($toolsCpuz, $toolsBg, $logs, $out)) {
        if (-not (Test-Path -LiteralPath $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
    }

    $bgCopied = Copy-BgInfoIfAvailable -ProjectRoot $ProjectRoot

    $cpuzExe = Get-ChildItem -LiteralPath $toolsCpuz -File -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -match "(?i)^cpuz(64)?\.exe$"
    } | Select-Object -First 1

    $cpuzDownloadAttempted = $false
    $cpuzDownloaded = $false

    if (-not $cpuzExe -and $TryOnline) {
        $cpuzDownloadAttempted = $true
        $zipPath = Join-Path $toolsCpuz "cpuz_latest.zip"
        $urlCandidates = @(
            "https://download.cpuid.com/cpu-z/cpu-z_2.15-en.zip",
            "https://download.cpuid.com/cpu-z/cpu-z_2.14-en.zip"
        )

        foreach ($url in $urlCandidates) {
            if (Get-DownloadFile -Url $url -OutFile $zipPath) {
                try {
                    Expand-Archive -LiteralPath $zipPath -DestinationPath $toolsCpuz -Force
                    $cpuzExe = Get-ChildItem -LiteralPath $toolsCpuz -Recurse -File -ErrorAction SilentlyContinue | Where-Object {
                        $_.Name -match "(?i)^cpuz(64)?\.exe$"
                    } | Select-Object -First 1
                    if ($cpuzExe) {
                        $cpuzDownloaded = $true
                        break
                    }
                }
                catch {
                }
            }
        }
    }

    $result = [ordered]@{
        timestamp_utc           = [DateTime]::UtcNow.ToString("o")
        bginfo_copied           = $bgCopied
        cpuz_found              = [bool]$cpuzExe
        cpuz_path               = if ($cpuzExe) { $cpuzExe.FullName } else { $null }
        cpuz_download_attempted = $cpuzDownloadAttempted
        cpuz_downloaded         = $cpuzDownloaded
    }

    $setupLog = Join-Path $logs "setup.latest.json"
    Write-JsonUtf8 -Object $result -Path $setupLog -Depth 8 -WithBom
    return $result
}
