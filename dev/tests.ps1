# Lance les tests automatisés en mode headless. Code de sortie 0 = tout passe.
# 1) tests unitaires (tests/test_*.gd)  2) scénario de jeu dans la vraie scène 3D (outils/scenario.gd)
. (Join-Path $PSScriptRoot "commun.ps1")
& $Godot --headless --path $Racine --import | Out-Null
& $Godot --headless --path $Racine "res://tests/lanceur_tests.tscn"
$codeTests = $LASTEXITCODE
Write-Host "=== Scénario de jeu ==="
$sortie = & $Godot --headless --path $Racine "res://outils/scenario.tscn" 2>&1 | Out-String
$codeScenario = $LASTEXITCODE
$sortie -split "`n" | Where-Object { $_ -match "ÉCHEC|SCENARIO|SCRIPT ERROR|^ERROR" } | ForEach-Object { Write-Host $_.TrimEnd() }
if ($sortie -match "SCRIPT ERROR") { $codeScenario = 1 }
if ($codeTests -ne 0 -or $codeScenario -ne 0) { exit 1 }
exit 0