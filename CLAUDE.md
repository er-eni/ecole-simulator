# ECOLE-BUSINESS Simulator — consignes de développement

Jeu 3D incrémental en première personne (Godot 4.7.2 standard, GDScript, Windows, français).
**Document de conception de référence : [docs/GDD.md](docs/GDD.md)** — à relire avant chaque jalon.
Plan et état d'avancement : [docs/PLAN.md](docs/PLAN.md).

## Règles impératives
- Exe final unique, portable, **sans droits admin** ; sauvegardes dans `%APPDATA%\ECOLE-BUSINESS Simulator\`.
- Aucune licence payante ; assets **CC0 uniquement** (Kenney, Quaternius), tout pack listé dans `CREDITS.md`.
- **Tous les textes** dans `data/textes_fr.gd` (`Textes.t("cle")`) — jamais de texte en dur.
- **Toutes les valeurs d'équilibrage** dans `data/equilibrage.gd` — jamais de valeur en dur.
- Pas d'audio : tout le retour passe par le visuel (`core/effets.gd`).
- GDScript typé, commentaires en français, un commit par jalon validé.

## Commandes (PowerShell, depuis la racine)
- Installer/réinstaller les outils : `powershell -ExecutionPolicy Bypass -File dev/installer_outils.ps1`
- Tests headless : `powershell -ExecutionPolicy Bypass -File dev/tests.ps1` (code 0 = OK ;
  inclut `outils/scenario.gd`, une partie automatisée dans la vraie scène 3D)
- Simulation d'équilibrage : `godot --headless --path . -s res://outils/simulation.gd`
- Lancer le jeu : `dev/lancer.ps1` · éditeur : `dev/lancer.ps1 -Editeur`
- Capture : `dev/capture.ps1 -Scene res://jeu/jeu.tscn -Sortie docs/captures/x.png -Extra "--eleves=3"`
- Export : `dev/exporter.ps1` → `build/ECOLE-BUSINESS Simulator.exe`
- Vérifier l'exe : `"build/ECOLE-BUSINESS Simulator.exe" --headless -- --verification` puis lire
  `%APPDATA%\ECOLE-BUSINESS Simulator\verification\resultat.txt`
- Zip de version : à chaque grosse mise à jour, augmenter `config/version` (project.godot et
  export_presets.cfg), exporter, puis `dev/empaqueter.ps1` → « ECOLE-BUSINESS Simulator vX.Y.zip » sur le Bureau.
- Git : `tools/git/cmd/git.exe` (MinGit portable, pas de git système)

## Architecture
- `data/` données pures · `core/` logique pure testable (class_name) · `autoloads/` singletons
  (Parametres, StyleJeu, EtatJeu, Economie, Sauvegarde) · `jeu/` 3D · `ui/` interfaces ·
  `tests/` (test_*.gd, base `cas_de_test.gd`) · `outils/` · `dev/` scripts.
- Scènes « minces » : un .tscn racine + script qui construit ses enfants en code.
- Format de sauvegarde : changer `MigrationsSauvegarde.VERSION_ACTUELLE` + ajouter une migration
  et un test ; ne jamais modifier une migration existante.
- Interaction : `Interactif` (Area3D, couche 3) + `verificateur` (Callable → raison du refus).
- Couches physiques : 1 monde, 2 joueur, 3 interaction, 4 personnages.
- Une école = un `ModeleEcole` (core/, logique pure + signaux) observé par sa scène 3D
  (`jeu/ecoles/<ville>/`). Toute règle de jeu va dans le modèle, jamais dans la scène.
- Modèles CC0 : `Modeles.meuble()` / `Modeles.vehicule()` recentrent l'origine au centre du bas.
  Personnages Kenney : regardent vers +Z, animation « sit » = hanches à l'origine (surélever).

## Pièges connus
- Inférence `:=` interdite sur une valeur Variant (accès Dictionary, `pick_random()`) : typer explicitement.
- `const X := UneClasse` (alias de classe) est refusé : écrire le nom de la classe en entier.
- Les lambdas capturent les variables locales PAR VALEUR : passer un Dictionary pour un état mutable.
- En headless, `DisplayServer.keyboard_get_keycode_from_physical` n'existe pas : passer par
  `Parametres.nom_touche_physique()`.
- Les scripts .ps1 doivent rester en UTF-8 **avec BOM** (PowerShell 5.1).
- Le dossier `user://` est partagé entre l'éditeur et l'exe : les tests n'écrivent que dans
  `user://tests_sauvegarde` (jamais dans les vrais emplacements).
