# Capture d'écran automatique d'une scène (rendu réel, fenêtre visible quelques secondes).
# Exemple : dev/capture.ps1 -Scene res://jeu/jeu.tscn -Sortie docs/captures/j1_jeu.png
param(
    [string]$Scene = "res://jeu/jeu.tscn",
    [string]$Sortie = "docs/captures/capture.png",
    [int]$Attente = 90,
    [string]$Extra = ""
)
. (Join-Path $PSScriptRoot "commun.ps1")
$args2 = @("--path", $Racine, "--resolution", "1600x900", "res://outils/capture.tscn", "--", "--scene=$Scene", "--sortie=$Sortie", "--attente=$Attente")
if ($Extra) { $args2 += $Extra -split " " }
& $Godot @args2
