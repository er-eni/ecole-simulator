# Variables communes aux scripts de développement (chargé par les autres scripts).
$ErrorActionPreference = "Stop"
$Racine = Split-Path -Parent $PSScriptRoot
$GodotConsole = Get-ChildItem (Join-Path $Racine "tools/godot") -Filter "Godot_v*_win64_console.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $GodotConsole) { throw "Godot introuvable dans tools/godot. Lancer d'abord dev/installer_outils.ps1" }
$Godot = $GodotConsole.FullName
$GodotGui = $Godot -replace "_console\.exe$", ".exe"
