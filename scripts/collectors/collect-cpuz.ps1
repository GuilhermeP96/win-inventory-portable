Set-StrictMode -Version Latest

function Get-CpuZExe {
    param([Parameter(Mandatory = $true)][string]$ProjectRoot)

    $cpuzDir = Join-Path $ProjectRoot "tools\cpuz"
    if (-not (Test-Path -LiteralPath $cpuzDir)) {
        return $null
    }

    return Get-ChildItem -LiteralPath $cpuzDir -Recurse -File -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -match "(?i)^cpuz64\.exe$" -or $_.Name -match "(?i)^cpuz\.exe$"
    } | Select-Object -First 1
}

function Parse-CpuZText {
    param([Parameter(Mandatory = $true)][string]$Path)

    $raw = Read-PortableTextFile -Path $Path -PreferredEncoding "cp1252"
    $model = [regex]::Match($raw, "(?im)^\s*Name\s*[:=]\s*(.+)$").Groups[1].Value.Trim()
    $code = [regex]::Match($raw, "(?im)^\s*Code Name\s*[:=]\s*(.+)$").Groups[1].Value.Trim()
    $package = [regex]::Match($raw, "(?im)^\s*Package\s*[:=]\s*(.+)$").Groups[1].Value.Trim()

    return [ordered]@{
        parsed   = [ordered]@{
            cpu_name  = if ($model) { $model } else { $null }
            code_name = if ($code) { $code } else { $null }
            package   = if ($package) { $package } else { $null }
        }
        raw_text = $raw
    }
}

function Invoke-CpuZCollector {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$ProjectRoot,
        [Parameter(Mandatory = $true)][string]$OutputDir
    )

    $exe = Get-CpuZExe -ProjectRoot $ProjectRoot
    if (-not $exe) {
        return [ordered]@{ available = $false; reason = "cpuz_not_found" }
    }

    $txt = Join-Path $OutputDir "cpuz_report.txt"
    $ok = $false

    foreach ($args in @(
            @("/txt=$txt", "/exit"),
            @("-txt=$txt", "-exit"),
            @("/txt=$txt")
        )) {
        try {
            $p = Start-Process -FilePath $exe.FullName -ArgumentList $args -PassThru -WindowStyle Hidden -ErrorAction Stop
            $done = $p.WaitForExit(45000)
            if (-not $done) {
                try { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue } catch {}
            }
            if (Test-Path -LiteralPath $txt) {
                $ok = $true
                break
            }
        }
        catch {
        }
    }

    if (-not $ok) {
        return [ordered]@{
            available = $true
            path      = $exe.FullName
            collected = $false
            reason    = "execution_failed_or_txt_not_generated"
        }
    }

    $parsed = Parse-CpuZText -Path $txt
    return [ordered]@{
        available   = $true
        path        = $exe.FullName
        collected   = $true
        report_file = $txt
        data        = $parsed
    }
}
