Set-StrictMode -Version Latest

$script:I18N = @{
    "pt-BR" = @{
        "setup.start"     = "Preparando ambiente..."
        "collect.start"   = "Coletando dados da maquina..."
        "normalize.start" = "Normalizando inventario..."
        "sales.start"     = "Gerando textos de anuncio..."
        "done"            = "Concluido"
    }
    "en-US" = @{
        "setup.start"     = "Preparing environment..."
        "collect.start"   = "Collecting machine data..."
        "normalize.start" = "Normalizing inventory..."
        "sales.start"     = "Generating sale descriptions..."
        "done"            = "Done"
    }
}

function Get-AutoLanguage {
    [CmdletBinding()]
    param()

    try {
        $name = [System.Globalization.CultureInfo]::CurrentUICulture.Name
        if ($name -like "pt-*") {
            return "pt-BR"
        }
    }
    catch {
    }

    return "en-US"
}

function Get-Text {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Key,
        [string]$Language = "en-US"
    )

    if ($script:I18N.ContainsKey($Language) -and $script:I18N[$Language].ContainsKey($Key)) {
        return $script:I18N[$Language][$Key]
    }

    if ($script:I18N["en-US"].ContainsKey($Key)) {
        return $script:I18N["en-US"][$Key]
    }

    return $Key
}
