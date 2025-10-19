[CmdletBinding()]
param(
    [Parameter(HelpMessage = "Use the develop branch (edge build)")]
    [switch]$Edge,

    [Parameter(HelpMessage = "Git branch or tag to install")]
    [string]$Branch,

    [Parameter(HelpMessage = "Destination directory for Chatwoot sources")]
    [string]$InstallPath = "$env:USERPROFILE\chatwoot",

    [Parameter(HelpMessage = "Optional PowerShell script to customize the installation")]
    [string]$CustomizationScript,

    [switch]$Help
)

function Show-Help {
    Write-Host @'
Chatwoot Windows setup helper
=============================

SYNTAX
    .\setup-chatwoot.ps1 [-InstallPath <path>] [-Branch <git-ref>] [-Edge]
                          [-CustomizationScript <path>] [-Help]

PARAMETERS
    -InstallPath            Destination folder where Chatwoot will be downloaded.
                            Defaults to %USERPROFILE%\chatwoot
    -Branch                 Git branch or tag to checkout. Defaults to the latest
                            stable release when -Edge is not provided.
    -Edge                   Shortcut for installing the bleeding-edge develop branch.
    -CustomizationScript    Path to a PowerShell script that will run after the
                            sources are downloaded. Use this to automate extra
                            tweaks (environment variables, configuration files, etc.).
    -Help                   Shows this message.

EXAMPLES
    # Download the latest stable release
    .\setup-chatwoot.ps1

    # Download a specific branch (e.g. v2.16.0)
    .\setup-chatwoot.ps1 -Branch v2.16.0

    # Download the edge (develop) branch
    .\setup-chatwoot.ps1 -Edge

    # Download and run a customization script afterwards
    .\setup-chatwoot.ps1 -CustomizationScript .\my-customizations.ps1
'@ -ForegroundColor Cyan
}

if ($Help) {
    Show-Help
    return
}

if (-not (Test-Path -LiteralPath (Split-Path -Path $InstallPath -Parent))) {
    throw "Parent directory for '$InstallPath' does not exist. Please create it first."
}

if ($CustomizationScript) {
    if (-not (Test-Path -LiteralPath $CustomizationScript)) {
        throw "Customization script '$CustomizationScript' was not found."
    }
    $CustomizationScript = (Resolve-Path -LiteralPath $CustomizationScript).Path
}

$refToUse = $null
if ($Edge -and [string]::IsNullOrWhiteSpace($Branch)) {
    $refToUse = 'develop'
} elseif (-not [string]::IsNullOrWhiteSpace($Branch)) {
    $refToUse = $Branch
}

$ProgressPreference = 'SilentlyContinue'

function Get-LatestReleaseZip {
    try {
        $release = Invoke-RestMethod -Uri 'https://api.github.com/repos/chatwoot/chatwoot/releases/latest' `
                                      -Headers @{ 'User-Agent' = 'chatwoot-setup-script' }
        if (-not $release.zipball_url) {
            throw "Unable to resolve the latest release URL from GitHub."
        }
        return $release.zipball_url
    } catch {
        throw "Failed to query GitHub for the latest release: $($_.Exception.Message)"
    }
}

function New-TemporaryDirectory {
    $temp = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), [System.Guid]::NewGuid().ToString())
    return New-Item -Path $temp -ItemType Directory -Force
}

function Expand-Zip {
    param(
        [string]$Archive,
        [string]$Destination
    )
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($Archive, $Destination)
}

$installDir = Resolve-Path -LiteralPath (New-Item -ItemType Directory -Path $InstallPath -Force)

Write-Host "Downloading Chatwoot sources to $installDir ..." -ForegroundColor Cyan

$tempDir = New-TemporaryDirectory
$archivePath = Join-Path $tempDir 'chatwoot.zip'

try {
    if (-not $refToUse) {
        $zipUrl = Get-LatestReleaseZip
    } elseif ($refToUse -eq 'develop') {
        $zipUrl = 'https://github.com/chatwoot/chatwoot/archive/refs/heads/develop.zip'
    } else {
        $zipUrl = "https://github.com/chatwoot/chatwoot/archive/refs/heads/$refToUse.zip"
    }

    Write-Host "Downloading $zipUrl" -ForegroundColor Gray
    Invoke-WebRequest -Uri $zipUrl -OutFile $archivePath -UseBasicParsing

    Write-Host "Extracting archive..." -ForegroundColor Gray
    Expand-Zip -Archive $archivePath -Destination $tempDir.FullName

    $extracted = Get-ChildItem -Directory -Path $tempDir.FullName | Where-Object { $_.Name -like 'chatwoot-*' } | Select-Object -First 1
    if (-not $extracted) {
        throw "Archive extraction failed; unable to find extracted folder."
    }

    Write-Host "Copying files to $installDir" -ForegroundColor Gray
    robocopy $extracted.FullName $installDir.Path /MIR | Out-Null

    if ($CustomizationScript) {
        Write-Host "Running customization script $CustomizationScript" -ForegroundColor Cyan
        & $CustomizationScript -ChatwootPath $installDir.Path
    }

    Write-Host "Chatwoot download completed at $($installDir.Path)" -ForegroundColor Green
    Write-Host "Next steps:" -ForegroundColor Yellow
    Write-Host "  1. Enable WSL (if not already) with: wsl --install" -ForegroundColor Yellow
    Write-Host "  2. From Ubuntu, run ./bin/setup to finish configuring dependencies." -ForegroundColor Yellow
}
finally {
    if (Test-Path -LiteralPath $archivePath) { Remove-Item -LiteralPath $archivePath -Force }
    if ($tempDir -and (Test-Path -LiteralPath $tempDir.FullName)) {
        Remove-Item -LiteralPath $tempDir.FullName -Recurse -Force
    }
}
