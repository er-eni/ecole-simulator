# Exporte la version web dans build/web (sans threads, rendu Compatibilité) et y copie vercel.json.
# Essai local : dev/servir_web.ps1 puis http://localhost:8060/
. (Join-Path $PSScriptRoot "commun.ps1")
$sortie = Join-Path $Racine "build/web"
New-Item -ItemType Directory -Force $sortie | Out-Null
& $Godot --headless --path $Racine --import | Out-Null
& $Godot --headless --path $Racine --export-release "Web" (Join-Path $sortie "index.html")
if ($LASTEXITCODE -ne 0) { throw "Échec de l'export web" }
Copy-Item (Join-Path $PSScriptRoot "vercel.json") $sortie -Force
Get-ChildItem $sortie -File | Select-Object Name, @{n = "Taille (Mo)"; e = { [math]::Round($_.Length / 1MB, 1) } }
