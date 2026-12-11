# Lance les tests automatisés en mode headless. Code de sortie 0 = tout passe.
# 1) tests unitaires (tests/test_*.gd)  2) scénario de jeu dans la vraie scène 3D (outils/scenario.gd)
# 3) tests du serveur en ligne (serveur/test) et essai de bout en bout avec un vrai serveur local
. (Join-Path $PSScriptRoot "commun.ps1")
& $Godot --headless --path $Racine --import | Out-Null
& $Godot --headless --path $Racine "res://tests/lanceur_tests.tscn"
$codeTests = $LASTEXITCODE
Write-Host "=== Scénario de jeu ==="
$sortie = & $Godot --headless --path $Racine "res://outils/scenario.tscn" 2>&1 | Out-String
$codeScenario = $LASTEXITCODE
$sortie -split "`n" | Where-Object { $_ -match "ÉCHEC|SCENARIO|SCRIPT ERROR|^ERROR" } | ForEach-Object { Write-Host $_.TrimEnd() }
if ($sortie -match "SCRIPT ERROR") { $codeScenario = 1 }
$codeServeur = 0
if (Test-Path (Join-Path $Racine "tools/node/node.exe")) {
    Write-Host "=== Serveur en ligne ==="
    $env:PATH = (Join-Path $Racine "tools/node") + ";" + $env:PATH
    Push-Location (Join-Path $Racine "serveur")
    if (-not (Test-Path "node_modules")) { npm install --no-audit --no-fund | Out-Null }
    $sortieNode = npm test 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { $codeServeur = 1 }
    $sortieNode -split "`n" | Where-Object { $_ -match "^# (tests|pass|fail)|^not ok" } | ForEach-Object { Write-Host $_.TrimEnd() }
    Pop-Location
    & (Join-Path $PSScriptRoot "essai_serveur.ps1")
    if ($LASTEXITCODE -ne 0) { $codeServeur = 1 }
}
if ($codeTests -ne 0 -or $codeScenario -ne 0 -or $codeServeur -ne 0) { exit 1 }
exit 0
