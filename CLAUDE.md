# ECOLE-BUSINESS Simulator — consignes de développement

Jeu 3D incrémental en première personne (Godot 4.7.2 standard, GDScript, Windows, français).
**Document de conception de référence : [docs/GDD.md](docs/GDD.md)** — à relire avant chaque jalon.
Plan et état d'avancement : [docs/PLAN.md](docs/PLAN.md).

## Règles impératives
- **Depuis la v0.18, le jeu ne vit que sur le web, en multijoueur** : plus d'exe ni de zip de bureau à livrer
  (décision de l'utilisateur). Livrer = tests + `dev/exporter_web.ps1` + push `main` + `dev/publier_web.ps1`.
  Le code solo et l'export Windows restent dans le dépôt mais ne sont plus maintenus ni vérifiés.
- Le jeu est aussi publié en **version web** (Vercel) et se connecte à un **serveur en ligne** (`serveur/`,
  Node.js, Render + Neon) : comptes, sauvegardes en ligne, puis multijoueur. Plan : voir la mémoire du projet.
- **Jamais de secret dans le dépôt** (mots de passe, jetons, `DATABASE_URL`, code d'invitation) : variables
  d'environnement de l'hébergeur. Le dépôt GitHub est **public** : pas de captures ni de contenu de tiers.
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
- Version : à chaque grosse mise à jour, augmenter `config/version` (project.godot et export_presets.cfg).
  (Le zip sur le Bureau n'est plus produit : voir plus haut.)
- Version web : `dev/exporter_web.ps1` → `build/web`, essai local `dev/servir_web.ps1` (http://localhost:8060/),
  publication `dev/publier_web.ps1` (branche `web` du dépôt, servie par Vercel).
- Serveur en ligne : `dev/essai_serveur.ps1` (serveur local + vrai client Godot), tests Node dans `serveur/test`
  (tout est lancé par `dev/tests.ps1`). Guide de déploiement : `serveur/LISEZMOI.md`.
- Git : `tools/git/cmd/git.exe` (MinGit portable, sans gestionnaire d'identifiants). Pour pousser sur GitHub,
  utiliser le Git du système (`C:\Program Files\Git\cmd\git.exe`) : l'utilisateur se connecte lui-même.

## Architecture
- `data/` données pures · `core/` logique pure testable (class_name) · `autoloads/` singletons
  (Parametres, StyleJeu, EtatJeu, Economie, Sauvegarde, Reseau, Compte) · `jeu/` 3D · `ui/` interfaces ·
  `tests/` (test_*.gd, base `cas_de_test.gd`) · `outils/` · `dev/` scripts.
- Scènes « minces » : un .tscn racine + script qui construit ses enfants en code.
- Format de sauvegarde : changer `MigrationsSauvegarde.VERSION_ACTUELLE` + ajouter une migration
  et un test ; ne jamais modifier une migration existante.
- En ligne : `DonneesReseau` (data/reseau.gd, `URL_PRODUCTION` vide = solo local avec 3 emplacements),
  `Protocole` (core/, messages et règles purs), `Reseau` (WebSocket), `Compte` (identification, jeton de
  session, envoi de la sauvegarde), `ui/compte/ecran_compte.gd`. Les règles de `serveur/src/validation.js`
  et de `DonneesReseau` doivent rester identiques (un test le vérifie).
- Carte partagée (en ligne) : `MondeJeu` (core/) garde ma parcelle à x = 0 et décale les autres de
  `DonneesReseau.PAS_PARCELLE` ; `MondePartage` (jeu/monde/) affiche les autres parcelles et joueurs et envoie
  ma position. Positions réseau en coordonnées « monde » (`MondeJeu.vers_monde`). Solo : `MondeJeu.regler_solo()`.
- Administrateur (v0.17) : le compte nommé `ADMIN_NOM` (variable du serveur) est admin ; le serveur vérifie chaque
  action (`admin_joueurs`, `admin_ordre`, `admin_supprimer`) et la journalise. Un ordre (argent, école) part en
  direct au joueur présent, sinon il est gardé en base (colonne `ordres`) et remis à sa connexion
  (`OrdresAdmin` l'applique via `EtatJeu.appliquer_ordre`). Panneau F2 : `PanneauAdmin` ; menu debug F1 réservé
  à l'admin en ligne. `Protocole.lire_ordre` ne fait confiance à aucun message du serveur.
- Pétanque à deux (v0.18) : `PartiePetanque` en mode `duo` (une seule classe pour Marius et les joueurs). Chacun lance
  sur son écran ; `petanque_coup` est rejoué chez l'adversaire et `petanque_etat` (positions finales) fait foi.
  Cochonnets de chaque mène tirés d'une graine commune (`Petanque.regler_graine`). `DefisPetanque` (jeu/monde) gère
  défis (Y / N), réponses et ouverture de la partie ; le serveur (`serveur/src/duels.js`) relaie, valide les coups
  et exige que les deux joueurs annoncent le même score avant de payer la mise. En ligne, tous les lieux du
  quartier sont ouverts dès Nantes (`DonneesQuartier.present`).
- Course à plusieurs (v0.19) : une seule salle sur le serveur (`serveur/src/courses.js`, classe `Salle`, jusqu'à 10 pilotes).
  Le 2e pilote lance un compte à rebours, le serveur donne le départ (feux) à tous et fait le classement (ordre d'arrivée,
  temps mesuré chez lui). Côté client, `Circuit` avec `course = true` (borne des essais, option 3, en ligne seulement) :
  grille (`CourseEnLigne.place_grille`), voitures « fantômes » des autres pilotes, prime du podium (`CourseEnLigne.prime`,
  3 pilotes arrivés minimum). Délais réglables par variables `COURSE_*_S` (essais).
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
