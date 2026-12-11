# Publie le contenu de build/web sur la branche « web » du dépôt GitHub (un seul commit à chaque fois,
# remplacé de force, pour ne pas gonfler le dépôt). Vercel sert cette branche telle quelle.
# Prérequis : dev/exporter_web.ps1 déjà lancé, et un remote « origin » configuré dans le dépôt principal.
# Si GitHub demande de se connecter, une fenêtre s'ouvre : c'est à toi de t'y identifier.
. (Join-Path $PSScriptRoot "commun.ps1")
$git = Join-Path $Racine "tools/git/cmd/git.exe"
$web = Join-Path $Racine "build/web"
if (-not (Test-Path (Join-Path $web "index.html"))) { throw "build/web est vide : lancer d'abord dev/exporter_web.ps1" }
$origine = (& $git -C $Racine remote get-url origin).Trim()
if (-not $origine) { throw "Aucun remote « origin » : ajouter l'adresse du dépôt GitHub d'abord." }
$version = (Select-String -Path (Join-Path $Racine "project.godot") -Pattern 'config/version="([^"]+)"').Matches[0].Groups[1].Value

# Dépôt jetable dans build/web (ignoré par le dépôt principal, car build/ est dans .gitignore)
if (Test-Path (Join-Path $web ".git")) { Remove-Item (Join-Path $web ".git") -Recurse -Force }
& $git -C $web init -q -b web
& $git -C $web add -A
& $git -C $web -c user.name="Publication web" -c user.email="web@users.noreply.github.com" commit -q -m "Version web $version"
& $git -C $web push --force $origine web
if ($LASTEXITCODE -ne 0) { throw "Échec du push vers la branche web" }
Write-Host "Branche web mise à jour (version $version)."
