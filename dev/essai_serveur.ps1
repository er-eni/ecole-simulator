# Essai de bout en bout du mode en ligne : démarre un serveur local (stockage en mémoire, port 8799,
# code d'invitation « essai »), lance outils/essai_serveur.tscn dans Godot, puis arrête le serveur.
# Code de sortie 0 = tout passe. Nécessite tools/node (dev/installer_outils.ps1).
. (Join-Path $PSScriptRoot "commun.ps1")
$node = Join-Path $Racine "tools/node/node.exe"
if (-not (Test-Path $node)) { throw "Node introuvable : lancer d'abord dev/installer_outils.ps1" }
$serveur = Join-Path $Racine "serveur"
if (-not (Test-Path (Join-Path $serveur "node_modules"))) {
    $env:PATH = (Join-Path $Racine "tools/node") + ";" + $env:PATH
    Push-Location $serveur; npm install --no-audit --no-fund | Out-Null; Pop-Location
}
$env:PORT = "8799"; $env:CODE_INVITATION = "essai"; $env:DATABASE_URL = ""; $env:ADMIN_NOM = "Testeur"
# Course à plusieurs : délais raccourcis pour l'essai
$env:PVP_PROTECTION_MS = "0"; $env:COURSE_ATTENTE_S = "2"; $env:COURSE_FEUX_S = "2"; $env:COURSE_TOUR_MIN_S = "0"; $env:COURSE_FIN_S = "8"
$processus = Start-Process -FilePath $node -ArgumentList "src/index.js" -WorkingDirectory $serveur -PassThru -WindowStyle Hidden
try {
    for ($i = 0; $i -lt 50; $i++) {
        try { $c = New-Object Net.Sockets.TcpClient("127.0.0.1", 8799); $c.Close(); break } catch { Start-Sleep -Milliseconds 100 }
    }
    $sortie = & $Godot --headless --path $Racine "res://outils/essai_serveur.tscn" -- --serveur=ws://127.0.0.1:8799 2>&1 | Out-String
    $code = $LASTEXITCODE
    $sortie -split "`n" | Where-Object { $_ -match "CHEC|ESSAI|SCRIPT ERROR|^ERROR" } | ForEach-Object { Write-Host $_.TrimEnd() }
    if ($sortie -match "SCRIPT ERROR") { $code = 1 }
    exit $code
} finally {
    Stop-Process -Id $processus.Id -Force -ErrorAction SilentlyContinue
}