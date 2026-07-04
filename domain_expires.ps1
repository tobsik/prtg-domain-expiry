# PRTG Domain Expiry Monitor
# Copyright (c) 2026 esit24.ru, S.Elagin
param(
    [string]$Domain
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'
$PSDefaultParameterValues['Get-Content:Encoding'] = 'utf8'

$WARN_DAYS  = 45
$ERROR_DAYS = 30
$WHOIS_TIMEOUT_MS = 30000

function ConvertTo-Punycode {
    param([Parameter(Mandatory)][string]$Domain)
    $idn = New-Object System.Globalization.IdnMapping
    $idn.GetAscii($Domain)
}

function Write-PrtgResult {
    param([string]$Domain, [int]$Days)
    Write-Host "<?xml version='1.0' encoding='UTF-8' ?>"
    Write-Host "<prtg>"
    Write-Host "<result>"
    Write-Host "    <channel>DaysToExpire domain</channel>"
    Write-Host "    <unit>Days</unit>"
    Write-Host "    <LimitMinWarning>$WARN_DAYS</LimitMinWarning>"
    Write-Host "    <LimitMinError>$ERROR_DAYS</LimitMinError>"
    Write-Host "    <LimitMode>1</LimitMode>"
    Write-Host "    <float>0</float>"
    Write-Host "    <value>$Days</value>"
    Write-Host "</result>"
    Write-Host "<text>Domain: $Domain</text>"
    Write-Host "</prtg>"
}

function Write-PrtgError {
    param([string]$Message)
    Write-Host "<?xml version='1.0' encoding='UTF-8' ?>"
    Write-Host "<prtg>"
    Write-Host "<error>1</error>"
    Write-Host "<text>$Message</text>"
    Write-Host "</prtg>"
}

function Get-DaysUntil {
    param([string]$DateString)
    $parsed = [DateTime]::Parse($DateString.Trim())
    return [int](New-TimeSpan -Start (Get-Date).Date -End $parsed).TotalDays
}

function Invoke-Whois {
    param([string]$ExePath, [string]$Domain)
    $psi = [System.Diagnostics.ProcessStartInfo]::new($ExePath, $Domain)
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError  = $true
    $psi.UseShellExecute        = $false
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8

    $proc = [System.Diagnostics.Process]::new()
    $proc.StartInfo = $psi
    $proc.Start() | Out-Null

    if ($proc.WaitForExit($WHOIS_TIMEOUT_MS)) {
        return $proc.StandardOutput.ReadToEnd()
    }
    $proc.Kill()
    return $null
}

# --- Main ---

if (-not $Domain) {
    Write-PrtgError -Message "Domain not specified"
    exit
}

$domainOrig = $Domain

try {
    $domainAce = ConvertTo-Punycode -Domain $Domain
} catch {
    Write-PrtgError -Message "Invalid domain name: $domainOrig"
    exit
}

$parts = $domainAce.Split('.')
$rootDomain = if ($parts.Count -gt 2) { "$($parts[-2]).$($parts[-1])" } else { $domainAce }

$whoisExe = "$PSScriptRoot\WhoisCL.exe"
$rawOutput = Invoke-Whois -ExePath $whoisExe -Domain $rootDomain

if (-not $rawOutput) {
    Write-PrtgError -Message "Whois timeout or no response for: $domainOrig"
    exit
}

$lines = $rawOutput -split '\r?\n'

if ($lines.Count -le 2) {
    Write-PrtgError -Message "Empty whois response for: $domainOrig"
    exit
}

# Date field names across different registrars
$dateFields = @(
    'Registry Expiry Date',
    'Registrar Registration Expiration Date',
    'Expiration Date',
    'expiry date',
    'paid-till',
    'free-date'
)

$expiryDate = $null

foreach ($line in $lines) {
    if ($line -eq 'NOT FOUND' -or $line -eq 'No entries found for the selected source(s).') {
        Write-PrtgError -Message "Domain not found: $domainOrig"
        exit
    }

    foreach ($field in $dateFields) {
        if ($line -match ('^\s*' + [regex]::Escape($field) + '\s*:')) {
            $value = ($line -split '\s*:\s*', 2)[1]
            if ($value) {
                # Strip time portion (e.g. "2025-03-01T00:00:00Z" → "2025-03-01")
                $expiryDate = ($value -split 'T')[0].Trim()
                break
            }
        }
    }

    if ($expiryDate) { break }
}

if (-not $expiryDate) {
    Write-PrtgError -Message "Expiry date not found in whois for: $domainOrig"
    exit
}

try {
    $days = Get-DaysUntil -DateString $expiryDate
    Write-PrtgResult -Domain $domainOrig -Days $days
} catch {
    Write-PrtgError -Message "Failed to parse expiry date '$expiryDate' for: $domainOrig"
}
