# ECOLE-BUSINESS Simulator — installe les outils de développement (sans droits admin).
#   - Godot (édition standard, portable) dans tools/godot/
#   - Export templates de la même version dans %APPDATA%\Godot\export_templates\<version>\
#   - MinGit portable dans tools/git/ (si git n'est pas déjà installé)
#   - Node.js portable dans tools/node/ (pour le serveur en ligne, dossier serveur/)
# Chaque téléchargement est vérifié avec les sommes SHA-512 officielles de Godot.
# Usage : powershell -ExecutionPolicy Bypass -File dev/installer_outils.ps1 [-Version 4.7.2]

param(
    [string]$Version = "4.7.2"
)

$ErrorActionPreference = "Stop"
$Racine = Split-Path -Parent $PSScriptRoot
$Tag = "$Version-stable"
$Base = "https://github.com/godotengine/godot/releases/download/$Tag"
$Dl = Join-Path $Racine "tools/_dl"
New-Item -ItemType Directory -Force $Dl, (Join-Path $Racine "tools/godot") | Out-Null

function Get-Fichier([string]$Url, [string]$Destination) {
    if (Test-Path $Destination) { Write-Host "Déjà présent : $Destination"; return }
    Write-Host "Téléchargement : $Url"
    curl.exe -L -s -S -o $Destination $Url
    if ($LASTEXITCODE -ne 0) { throw "Échec du téléchargement de $Url" }
}

function Test-Somme([string]$Fichier, [string]$NomOfficiel, [string[]]$Sommes) {
    $ligne = $Sommes | Where-Object { $_ -match "\s$([regex]::Escape($NomOfficiel))$" } | Select-Object -First 1
    if (-not $ligne) { throw "Somme SHA-512 introuvable pour $NomOfficiel" }
    $attendu = ($ligne -split "\s+")[0].ToLower()
    $obtenu = (Get-FileHash $Fichier -Algorithm SHA512).Hash.ToLower()
    if ($attendu -ne $obtenu) { throw "Somme SHA-512 incorrecte pour $NomOfficiel" }
    Write-Host "SHA-512 OK : $NomOfficiel"
}

$Sommes = (curl.exe -L -s "$Base/SHA512-SUMS.txt") -split "`n"

# --- 1. Éditeur Godot portable ---
$NomZip = "Godot_v$($Tag)_win64.exe.zip"
$Zip = Join-Path $Dl "godot.zip"
Get-Fichier "$Base/$NomZip" $Zip
Test-Somme $Zip $NomZip $Sommes
$Exe = Join-Path $Racine "tools/godot/Godot_v$($Tag)_win64_console.exe"
if (-not (Test-Path $Exe)) { Expand-Archive $Zip -DestinationPath (Join-Path $Racine "tools/godot") -Force }

# --- 2. Export templates ---
$NomTpz = "Godot_v$($Tag)_export_templates.tpz"
$Tpz = Join-Path $Dl "templates.tpz"
$DossierTemplates = Join-Path $env:APPDATA "Godot/export_templates/$Version.stable"
if (-not (Test-Path (Join-Path $DossierTemplates "windows_release_x86_64.exe"))) {
    Get-Fichier "$Base/$NomTpz" $Tpz
    Test-Somme $Tpz $NomTpz $Sommes
    New-Item -ItemType Directory -Force $DossierTemplates | Out-Null
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::OpenRead($Tpz)
    try {
        foreach ($entree in $archive.Entries) {
            if ($entree.FullName -notlike "templates/*" -or $entree.Name -eq "") { continue }
            $cible = Join-Path $DossierTemplates $entree.FullName.Substring("templates/".Length)
            New-Item -ItemType Directory -Force (Split-Path -Parent $cible) | Out-Null
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entree, $cible, $true)
        }
    } finally { $archive.Dispose() }
    Write-Host "Export templates installés dans $DossierTemplates"
} else {
    Write-Host "Export templates déjà installés : $DossierTemplates"
}

# --- 3. Git portable (uniquement si absent du système) ---
if (-not (Get-Command git -ErrorAction SilentlyContinue) -and -not (Test-Path (Join-Path $Racine "tools/git/cmd/git.exe"))) {
    $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/git-for-windows/git/releases/latest" -UseBasicParsing
    $asset = $rel.assets | Where-Object { $_.name -match "^MinGit-.*-64-bit\.zip$" -and $_.name -notmatch "busybox" } | Select-Object -First 1
    $ZipGit = Join-Path $Dl "mingit.zip"
    Get-Fichier $asset.browser_download_url $ZipGit
    Expand-Archive $ZipGit -DestinationPath (Join-Path $Racine "tools/git") -Force
}

# --- 4. Node.js portable (serveur en ligne), somme SHA-256 officielle vérifiée ---
$VersionNode = "v22.24.0"
$NomNode = "node-$VersionNode-win-x64"
$DossierNode = Join-Path $Racine "tools/node"
if (-not (Test-Path (Join-Path $DossierNode "node.exe"))) {
    $ZipNode = Join-Path $Dl "node.zip"
    Get-Fichier "https://nodejs.org/dist/$VersionNode/$NomNode.zip" $ZipNode
    $sommesNode = (curl.exe -L -s "https://nodejs.org/dist/$VersionNode/SHASUMS256.txt") -split "`n"
    $ligne = $sommesNode | Where-Object { $_ -match "\s$([regex]::Escape("$NomNode.zip"))$" } | Select-Object -First 1
    if (-not $ligne) { throw "Somme SHA-256 introuvable pour $NomNode.zip" }
    if ((Get-FileHash $ZipNode -Algorithm SHA256).Hash.ToLower() -ne ($ligne -split "\s+")[0].ToLower()) { throw "Somme SHA-256 incorrecte pour $NomNode.zip" }
    Write-Host "SHA-256 OK : $NomNode.zip"
    Expand-Archive $ZipNode -DestinationPath (Join-Path $Racine "tools/_node_tmp") -Force
    New-Item -ItemType Directory -Force $DossierNode | Out-Null
    Copy-Item (Join-Path $Racine "tools/_node_tmp/$NomNode/*") $DossierNode -Recurse -Force
    Remove-Item (Join-Path $Racine "tools/_node_tmp") -Recurse -Force
}
& (Join-Path $DossierNode "node.exe") --version
& $Exe --version
Write-Host "Outils prêts."
