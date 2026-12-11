# Lance le jeu depuis les sources (ou l'éditeur avec -Editeur).
param([switch]$Editeur, [string]$Scene = "")
. (Join-Path $PSScriptRoot "commun.ps1")
if ($Editeur) { Start-Process $GodotGui -ArgumentList @("-e", "--path", "`"$Racine`"") ; exit 0 }
$arguments = @("--path", $Racine)
if ($Scene) { $arguments += $Scene }
& $Godot @arguments
