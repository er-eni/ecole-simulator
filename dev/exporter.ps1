# Exporte le jeu : build/ECOLE-BUSINESS Simulator.exe (un seul fichier, PCK embarqué).
param([switch]$Debug)
. (Join-Path $PSScriptRoot "commun.ps1")
New-Item -ItemType Directory -Force (Join-Path $Racine "build") | Out-Null
& $Godot --headless --path $Racine --import | Out-Null
$mode = if ($Debug) { "--export-debug" } else { "--export-release" }
$sortie = if ($Debug) { "build/ECOLE-BUSINESS Simulator (debug).exe" } else { "build/ECOLE-BUSINESS Simulator.exe" }
& $Godot --headless --path $Racine $mode "Windows Desktop" (Join-Path $Racine $sortie)
if ($LASTEXITCODE -ne 0) { throw "Échec de l'export" }
Get-Item (Join-Path $Racine $sortie) | Select-Object Name, @{n = "Taille (Mo)"; e = { [math]::Round($_.Length / 1MB, 1) } }
