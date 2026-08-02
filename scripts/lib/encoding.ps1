Set-StrictMode -Version Latest

function Set-PortableEncoding {
    [CmdletBinding()]
    param()

    try {
        [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
        [Console]::InputEncoding = New-Object System.Text.UTF8Encoding($false)
        $script:PortableOutputEncoding = [Console]::OutputEncoding
        $script:PortableInputEncoding = [Console]::InputEncoding
    }
    catch {
    }

    try {
        [System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
    }
    catch {
    }

    $OutputEncoding = New-Object System.Text.UTF8Encoding($false)
    $PSDefaultParameterValues["Out-File:Encoding"] = "utf8"
}

function Get-EncodingByName {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Name
    )

    switch ($Name.ToLowerInvariant()) {
        "utf8" { return New-Object System.Text.UTF8Encoding($false, $true) }
        "utf8bom" { return New-Object System.Text.UTF8Encoding($true, $true) }
        "cp1252" { return [System.Text.Encoding]::GetEncoding(1252) }
        "oem" {
            try {
                return [System.Text.Encoding]::GetEncoding([System.Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
            }
            catch {
                return [System.Text.Encoding]::GetEncoding(437)
            }
        }
        default { return [System.Text.Encoding]::GetEncoding($Name) }
    }
}

function Convert-BytesToText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][byte[]]$Bytes,
        [string]$PreferredEncoding = "utf8"
    )

    $text = $null

    if ($Bytes.Length -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) {
        $text = (New-Object System.Text.UTF8Encoding($true)).GetString($Bytes)
    }

    if (-not $text -and $Bytes.Length -ge 2 -and $Bytes[0] -eq 0xFF -and $Bytes[1] -eq 0xFE) {
        $text = [System.Text.Encoding]::Unicode.GetString($Bytes)
    }

    if (-not $text -and $Bytes.Length -ge 2 -and $Bytes[0] -eq 0xFE -and $Bytes[1] -eq 0xFF) {
        $text = [System.Text.Encoding]::BigEndianUnicode.GetString($Bytes)
    }

    if (-not $text) {
        $attempts = @($PreferredEncoding, "utf8", "oem", "cp1252") | Where-Object { $_ }
        foreach ($encName in $attempts) {
            try {
                $enc = Get-EncodingByName -Name $encName
                $text = $enc.GetString($Bytes)
                break
            }
            catch {
            }
        }
    }

    if (-not $text) {
        $text = [System.Text.Encoding]::ASCII.GetString($Bytes)
    }

    if ($text.Length -gt 0 -and [int][char]$text[0] -eq 0xFEFF) {
        $text = $text.Substring(1)
    }

    $text = $text -replace "`0", ""
    return $text
}

function Read-PortableTextFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [string]$PreferredEncoding = "utf8"
    )

    $bytes = [System.IO.File]::ReadAllBytes($Path)
    return Convert-BytesToText -Bytes $bytes -PreferredEncoding $PreferredEncoding
}

function Invoke-ExternalText {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [string[]]$Arguments = @(),
        [string]$PreferredEncoding = "utf8"
    )

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $FilePath
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $false
    if ($Arguments -and $Arguments.Count -gt 0) {
        $psi.Arguments = [string]::Join(" ", ($Arguments | ForEach-Object {
                    if ($_ -match "\s") { '"' + $_.Replace('"', '\"') + '"' } else { $_ }
                }))
    }

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    [void]$proc.Start()

    $ms = New-Object System.IO.MemoryStream
    $proc.StandardOutput.BaseStream.CopyTo($ms)
    $proc.WaitForExit()

    $bytes = $ms.ToArray()
    return (Convert-BytesToText -Bytes $bytes -PreferredEncoding $PreferredEncoding).Trim()
}

function Write-Utf8File {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Content,
        [switch]$WithBom
    )

    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    $encoding = if ($WithBom) {
        New-Object System.Text.UTF8Encoding($true)
    }
    else {
        New-Object System.Text.UTF8Encoding($false)
    }

    [System.IO.File]::WriteAllText($Path, $Content, $encoding)
}

function Write-JsonUtf8 {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]$Object,
        [Parameter(Mandatory = $true)][string]$Path,
        [int]$Depth = 12,
        [switch]$WithBom
    )

    $json = $Object | ConvertTo-Json -Depth $Depth
    Write-Utf8File -Path $Path -Content $json -WithBom:$WithBom
}
