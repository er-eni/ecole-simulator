# Reconstruit le jeu sans assistant : zip jouable de la version courante + exe debug (menu F1) sur le Bureau.
$ErrorActionPreference = "Stop"
$racine = Split-Path -Parent $PSScriptRoot
& (Join-Path $PSScriptRoot "exporter.ps1")
& (Join-Path $PSScriptRoot "empaqueter.ps1")
& (Join-Path $PSScriptRoot "exporter.ps1") -Debug
$ligne = Select-String -Path (Join-Path $racine "project.godot") -Pattern '^config/version="(\d+\.\d+(\.\d+)?)"'
$debug = Join-Path ([Environment]::GetFolderPath("Desktop")) ("ECOLE-BUSINESS Simulator v{0} (debug).exe" -f ($ligne.Matches[0].Groups[1].Value -replace '^(\d+\.\d+)\.0$', '$1'))
Copy-Item (Join-Path $racine "build\ECOLE-BUSINESS Simulator (debug).exe") $debug -Force
Write-Host "Créé : $debug"
