# Crée « ECOLE-BUSINESS Simulator vX.Y.zip » sur le Bureau à partir de l'exe déjà exporté.
# La version vient de project.godot (config/version) ; une version déjà publiée n'est jamais écrasée.
$ErrorActionPreference = "Stop"
$racine = Split-Path -Parent $PSScriptRoot
Set-Location $racine

# « 0.11.0 » donne v0.11, « 0.11.1 » donne v0.11.1.
$ligne = Select-String -Path "project.godot" -Pattern '^config/version="(\d+\.\d+(\.\d+)?)"'
$version = "v" + ($ligne.Matches[0].Groups[1].Value -replace '^(\d+\.\d+)\.0$', '$1')
$bureau = [Environment]::GetFolderPath("Desktop")
$zip = Join-Path $bureau "ECOLE-BUSINESS Simulator $version.zip"
$n = 2
while (Test-Path $zip) { $zip = Join-Path $bureau "ECOLE-BUSINESS Simulator $version ($n).zip"; $n++ }

$dossier = "build\ECOLE-BUSINESS Simulator"
if (Test-Path $dossier) { Remove-Item -Recurse -Force $dossier }
New-Item -ItemType Directory $dossier | Out-Null
Copy-Item "build\ECOLE-BUSINESS Simulator.exe" $dossier
Copy-Item "dev\LISEZMOI.txt" $dossier
Copy-Item "CREDITS.md" "$dossier\CREDITS.txt"
Compress-Archive -Path $dossier -DestinationPath $zip
Write-Host "Créé : $zip"
