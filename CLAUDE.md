# ECOLE-BUSINESS Simulator — consignes de développement

Jeu 3D incrémental en première personne (Godot 4.7.2 standard, GDScript, Windows, français).
**Document de conception de référence : [docs/GDD.md](docs/GDD.md)** — à relire avant chaque jalon.
Plan et état d'avancement : [docs/PLAN.md](docs/PLAN.md).

## Règles impératives
- **Depuis la v0.18, le jeu ne vit que sur le web, en multijoueur** : plus d'exe ni de zip de bureau à livrer
  (décision de l'utilisateur). Livrer = tests + `dev/exporter_web.ps1` + `dev/publier_web.ps1` + push `main` (dans cet ordre, voir « Nouvelle version »).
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
- Carte partagée (en ligne, v0.20) : **carte ronde**. Le quartier commun (commerces, activités, concession) est au
  centre, identique pour tous ; une route circulaire l'entoure (`DonneesReseau.RAYON_ROUTE`) ; les 10 parcelles
  d'école sont à l'extérieur, sur un cercle de `RAYON_PARCELLES`. `MondeJeu` (core/) garde MA parcelle à
  l'origine, tournée vers +z (rien de l'école ne bouge) et fait tourner le reste autour du centre du monde :
  `vers_monde` / `vers_local` (+ `cap_vers_*`) convertissent les positions échangées avec le serveur (repère « monde »,
  centre en (0, 0)). `MondeRond` (jeu/monde/) dessine sol, route et mur ; `Quartier.poser` place le quartier ;
  `MondePartage` affiche les autres parcelles (`ParcelleDistante`) et joueurs et envoie ma position. Les minijeux 3D
  du quartier reçoivent le `lacet` du quartier. Solo : `MondeJeu.regler_solo()` (ancienne rue droite).
- Nouvelle version (v0.20) : `identification` (inscription/connexion/reprise) porte `v` = `config/version` ; le serveur
  (`config.versionJeu` = `serveur/package.json`, un test vérifie l'égalité) déconnecte tout autre client
  (`deconnecte` raison `version`) ; le jeu affiche `MiseAJour` (rechargement de la page). **À chaque version, publier
  la branche `web` AVANT de pousser `main`** (le redémarrage de Render déconnecte les joueurs, qui rechargent).
- LinkedIn (v0.20) : messagerie partagée dans l'ordinateur du bureau (`OrdinateurBureau`). Un fil sur le serveur
  (`serveur/src/linkedin.js`, 50 derniers messages, 200 caractères), `Compte.linkedin_fil` / `linkedin_message`.
  Le temps de recharge d'un post (`modele.recharge_linkedin`) reste dans le jeu ; le serveur impose 2 s entre deux messages.
- Armurerie (v0.20) : `Arsenal` / `Balistique` (core/), `PorteArmes`, `Armurerie` ; seuls les passants sont des cibles.
  Armes interdites dans les parcelles d'école (en ligne : au-delà de la route circulaire ; solo : `TIR_Z_ECOLE`).
- Monde partagé (v0.21) : **passants** : 40 passants identiques pour tous (Passants en ligne, ParcoursPnj dans core/ : position = f(numéro, heure du
  serveur), Compte.heure_serveur_s() ; le serveur pnj.js ne retient que les morts : pnj_ecrase -> pnj_mort, pnj_etat à la connexion). **PVP** :
  MondePartage signale pvp_touche (voiture) et PorteArmes (balle) ; serveur/src/pvp.js valide (portée, hors écoles, cadence, pas déjà assommé) et
  envoie pvp_assomme à la victime (EcranAssomme, 5 s, contrôles coupés). **Circuits** : DonneesCircuits (data/, piste et grand, ce dernier en
  ligne seulement), Circuit.id_circuit, une salle de course par circuit côté serveur (course_rejoindre porte circuit), tableau des 4 meilleurs temps
  (
ecord_envoi -> 
ecords, table 
ecords, TableauRecords). Les ids et temps minimaux de serveur/src/circuits.js doivent rester ceux de DonneesCircuits.
  **Détail** : Personnage baisse le niveau de détail selon la distance à la caméra (Equilibrage.PNJ_LOD_*).- Centre en ligne (v0.22) : **deux routes qui se croisent** au centre du monde (`DecorCentre`, `DonneesCentre` : position + lacet de chaque lieu,
  façades vers la route). Chaque lieu est un nœud posé par `Quartier._poser_lieu(id, pos, lacet)` (tout y est en coordonnées du lieu, personnages
  créés avec ce nœud comme repère) ; `Quartier.terrain_de(id)` donne position et lacet (pétanque, basket). Le solo garde les positions historiques.
  **Casino** (`CasinoVille`, quartier sud-ouest) : cinq tables, chacune ouvre `FenetreCasino` (`CasinoSite.jeu_unique`) ; la roulette se dessine dans
  `RouletteVue`. Le casino du PC n'existe plus (`EtatJeu.casino` et la clé « casino » de la sauvegarde restent). Assommé : drapeaux de présence
  (`joueurs` : 8e colonne, 1 assommé / 2 protégé) lus par `VisuelJoueur` ; **protection de 10 s** à l'arrivée et au réveil (`pvp.js`, `PROTECTION_MS`,
  message `pvp_protege`), elle s'arrête quand le joueur attaque.
- Maisons (v0.23) : 10 parcelles de maison (`DonneesMaisons`, 300 000 € chacune, une par joueur) le long des 4 bras des routes du centre, 10 modèles
  de maison (`ModelesMaisons`) de 400 k€ à 5 Md€ construits en 10 min à 2 h (`Equilibrage.MAISONS_PRIX`/`MAISONS_DUREE_S`, mêmes durées et
  identifiants que `serveur/src/maisons.js` : un test le vérifie). Le serveur est seul juge (table `maisons`, messages `maison_parcelle`,
  `maison_construire`, `maisons_etat` diffusé à tous, `maison_ok` à l'acheteur) ; le jeu ne débite qu'à `maison_ok` (`Compte._sur_maison_ok`).
  `ReglesMaisons` (core/) : règles pures ; `MaisonsVille` pose les parcelles (rafraîchies chaque seconde), `ChantierMaison` montre le chantier par
  paliers, `ConstructeurMaisons` est le magasin, `FenetreConstructeur` son écran. Changer de maison démolit l'ancienne, sans remboursement.
- Attentes (v0.24) : EcranChargement (ui/) : tout changement de scène lourd passe par EcranChargement.changer_scene (ou `afficher` puis `masquer_apres_frames`, appelé en fin de jeu.gd). Sur le web il double l'écran en HTML/CSS (animé par le navigateur même quand le jeu est bloqué). `afficher_bandeau` : reconnexion au serveur (Compte._sur_etat_reseau). jeu.gd._ready reste synchrone (outils et scénario l'instancient directement). Catalogue du constructeur : ApercuMaison (SubViewport 3D).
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

- Écoles en U : `PlanNantes` donne toutes les coordonnées. Salles 1 et 2 au fond, les suivantes dans deux ailes (ouest puis est),
  chacune dans son repère (`dans_salle`, `angle_salle`) ; `HZ` est le recul de l'accueil, à ajouter à tout ce qui s'y trouve.
  `FacadeEcole` dessine l'extérieur (mon école et les parcelles des autres). Rien ne doit dépasser `Equilibrage.TIR_Z_ECOLE`.
  Les décors fixes faits de nombreuses pièces (façades, parcelles des autres) passent par `FusionDecor.fusionner` (un maillage par matériau).

## Pièges connus
- **Personnage ou nœud supprimé (queue_free) gardé dans une liste** : dans la version web, le convertir (`as`) ou l'affecter à une
  variable typée plante le moteur (« memory access out of bounds », jeu figé), même avec un `is_instance_valid` juste après.
  Le retirer de la liste dès qu'il meurt ou part ; tester la validité sur la valeur brute, avant toute conversion.
- Inférence `:=` interdite sur une valeur Variant (accès Dictionary, `pick_random()`) : typer explicitement.
- `const X := UneClasse` (alias de classe) est refusé : écrire le nom de la classe en entier.
- Les lambdas capturent les variables locales PAR VALEUR : passer un Dictionary pour un état mutable.
- En headless, `DisplayServer.keyboard_get_keycode_from_physical` n'existe pas : passer par
  `Parametres.nom_touche_physique()`.
- Les scripts .ps1 doivent rester en UTF-8 **avec BOM** (PowerShell 5.1).
- Le dossier `user://` est partagé entre l'éditeur et l'exe : les tests n'écrivent que dans
  `user://tests_sauvegarde` (jamais dans les vrais emplacements).

- v0.29 : les maisons sont praticables sur la parcelle (`jeu/maisons/interieur_maison.gd` + `modeles_maisons.gd`), plus aucune téléportation ;
- v0.30 : aéroport en ligne (`jeu/aeroport/`, `data/aeroport.gd`, `core/aviation.gd`), parachute (`jeu/joueur/chute.gd`), sauvegarde v15 ; l'aéroport est à l'est, hors zone PvP (`RAYON_MONDE` 640) ;
- v0.31 : téléphone [A] et contrats entre joueurs (`ui/telephone/`, `core/telephone.gd`, `jeu/evenements/`, `serveur/src/telephone.js`) ; aucune marque ni parti réel : le « Collectif de blocage » et la « brigade anti-émeute » sont fictifs, drapeaux inventés ; les scènes tournent chez la cible, le serveur ne fait que relayer et limiter ; pas de changement de sauvegarde ;
  le tir y reste permis comme dehors. Le jour/nuit vient de `Ambiance.etat(heure)` (horloge réelle, identique pour tous).
- Fenêtres transparentes (v0.26) : `Construction.vitre` (verre `jeu/verre.gdshader` ; `plein = true` sur un mur plein :
  `verre_plein.gdshader` simule une pièce), `Construction.mur_perce` + `fenetre` pour percer un mur (la collision reste pleine).
  Les reflets suivent l'heure (`CycleJour` -> `Construction.eclairer_verres`). Ne plus poser de vitre opaque.
- Visites (v0.27) : `VisitesEcoles` (jeu/monde) remplace à l'approche la façade d'une parcelle (`ParcelleDistante`, nœud
  « Silhouette ») par `EcoleVisitee`, qui hérite de `ecole_nantes.gd`. **`PlanNantes` est global** : après avoir construit une
  autre école, rétablir le sien. Dans `ecole_nantes.gd`, placer en repère local (`Personnage.creer(..., self)`, `position`) :
  la même école doit pouvoir être tournée. Une donnée visible de plus : l'ajouter à `etatVisible` (serveur/src/service.js).
- Renaissance (v0.27) : `cartes` est gardé ; les conditions de `Deblocages` comptent depuis la dernière renaissance ;
  niveaux de boosts bornés par `des` / `par` (data/renaissance.gd). Tout nouveau bonus permanent doit apparaître dans
  `BilanBoosts` (onglet « Mes boosts »).
- Objets en main (v0.28) : `ObjetsEnMain` (jeu/joueur) est le seul endroit qui lit les touches 1 à 5 et C ; une seule chose à
  la fois. `en_main()` part avec la position (`o`), `VisuelJoueur.objet` le dessine chez les autres : tout nouvel objet
  tenu doit passer par les deux.
- Lac (v0.28) : `LacEcole` (jeu/monde) est construit derrière l'école (`centre_local` selon le nombre de salles), chez
  moi (cabane et zones, groupe `mon_lac`) et sur les parcelles des voisins qui ont `lac` (décor). Règles : `Peche` (core/),
  poissons dans `data/poissons.gd`. Rien d'autre ne doit être placé derrière les écoles.
- Tablette (v0.30) : accueil à tuiles (`Tablette.PAGES`, pictogrammes dessinés par `IconeTuile`). Une nouvelle rubrique va dans une
  page existante ; toute ligne créée par `_ligne` compte dans « n achats possibles », sauf si son bouton porte la méta `hors_compte`.
- v0.31 : véhicules : `Flotte` (jeu/vehicules) sort un exemplaire de chaque véhicule possédé (menu [G]) ; leur liste à l'arrêt part
  au serveur (`vehicules`) et les autres les voient (solides depuis la v0.34, voir plus bas). L'aéroport
  n'expose que des maquettes à vendre. Vol : réglages `VOL_*` / `HELICO_*`, instruments dans `ui/hud/instruments_vol.gd`.
- `FusionDecor` ne touche pas aux nœuds « mobile » / « tourne » ; un nouveau maillage fait à la main est indexé avant fusion
  (sinon il disparaît). Pêche : la prise est tirée quand l'ombre apparaît (`Peche.tirer`), notée seulement si on la remonte.
- v0.32 : `Aeronef._piloter_en_l_air` garde l'assiette dans `transform.basis` (jamais d'angles bornés) ; `_tang` et `_roul` ne sont que des valeurs d'Euler relues par `_noter_assiette()` pour les instruments, le décrochage et les règles d'atterrissage. `Cockpit` (jeu/aeroport) est construit à la première vue cockpit, à l'échelle d'un vrai poste, origine = œil ; `Aeronef.vue_cockpit` le montre. [V] en voiture : `Voiture.vue_premiere`, habitacle construit à la demande, `OEIL` = position du conducteur.
- v0.32 (suite) : **véhicules** : 4 dehors au maximum (`Flotte.a_de_la_place` ; même valeur dans serveur/src/presence.js). **Tour du casino** (`TourHotel`, règles dans `ReglesTour`) : appartement (`EtatJeu.appartement`, sauvegarde v16) et effondrement quand un `Aeronef` la percute vite (les aéronefs ne percutent aucun autre bâtiment) ; le serveur date le choc (`tour.js`) et la durée est la même des deux côtés. **Préchauffage** (`Prechauffage`) : tout décor caché à distance doit l'être par `visibility_range_end` pour être préparé au chargement.
- v0.33 : un toit où l'on peut atterrir se fait avec `Construction.toit_posable` (couche physique `COUCHE_TOIT` + groupe « toit_posable ») ; `Aeronef._sol` est la surface sous l'appareil (sol ou toit), jamais `SOL_Y` directement en vol. Les intérieurs nobles sont dans `InterieurNoble` (cloisons dans `Cloisons`, jamais masquées de loin ; meubles masqués au-delà de `VUE_MEUBLES`). La soute de `avion_gros` (`Soute`) est creuse : collisions faites à la main, rampe qui finit au ras du sol (`RAMPE_BAS`), `Aeronef._auto` = largage automatique, passager emporté par `_emporter_passager` tant qu'il est dans `Soute.dedans`.
- v0.33 (pilotage, façon Arma 3) : le manche (souris, avancer = piquer, reculer = cabrer, gauche/droite = incliner) et l'assiette reste ; `vol_monter`/`vol_descendre` = gaz ou collectif ; `palonnier_*` (la touche du téléphone, désactivé aux commandes) ; [R] `vol_sortir` (E est un palonnier). Hélicoptère : le rotor porte dans son axe (`_vel_h` garde l'élan), `_stationnaire` [X], mise en route `_demarrage`. Regard libre [Alt] (`_tete`).
- v0.33 (étages de la tour) : 10 étages tenus par le serveur (`serveur/src/etages.js`, table `etages`, messages `etage_acheter` / `etages_etat` / `etage_ok`) ; libre = `TOUR_ETAGE_PRIX`, occupé = 1,2 fois ce qui a été payé, l'ancien propriétaire ne touche rien (décision de l'utilisateur). On peut en avoir plusieurs. `Compte.etages`, `FenetreEtages`, `TourHotel` creuse mes étages ; jardin et entrée dans `CasinoVille._jardin`. Sauvegarde v17 : l'ancien appartement à 500 000 € est remboursé.
- v0.34 (collisions) : les véhicules des autres sont **solides** (`CollisionsVehicules`, jeu/monde ; décision de l'utilisateur), sauf ceux d'un joueur protégé, et jamais s'ils apparaissent sur moi (H reste l'issue). Un choc à `CHOC_VITESSE` ou plus fait exploser les deux (écoles et aéroport compris) : chaque jeu ne détruit que ses propres véhicules, le serveur (`chocs.js`, message `choc` -> `explosion`) prévient l'autre. Boîtes de choc : `ChocsVehicules` (core/). La soute d'un autre est ouverte à tous ; le passager envoie sa place dans le repère de l'avion (champ `a` de la position). Effets d'explosion : `Explosion` (jeu/monde).
- v0.34 : second hélicoptère `helico_voltige` (25 M€, clé `voltige`, `Aeronef._vol_voltige`) : assiette libre (boucles, vol dos) ; l'ancien n'a pas changé (décision de l'utilisateur). Tour : chaque appartement a son plancher solide ; 3 au maximum par joueur (`TOUR_ETAGES_MAX` / `ETAGES_MAX`).
- v0.35 (patch « optimisation, ciel, météo, intérieurs ») : la qualité s'ajuste seule (`QualiteAuto`, autoload `Qualite`, inactif en headless) ; `DistanceDecor.limiter` cache les petites pièces au loin ; `FusionDecor.Chantier` fusionne par morceaux et `BatimentNantes.phases` découpe la construction : `EcoleVisitee` se bâtit par étapes (`tout_construire()` pour les tests et captures, `pret`/`prete`). Les aéronefs testent leurs points de choc (`Aeronef._verifier_collisions`, `Aviation.choc`). Météo déterministe sur l'heure UTC (`Meteo`, blocs de 10 min) appliquée par `MeteoCiel` et `CycleJour` ; pour une capture, `--meteo=pluie` fixe le ciel. Cibles de parachute = groupe « cible_largage » ; fret = `FretAerien` + `Fret` ; course = `CourseCiel` + `CourseAerienne`, classement « ciel » (aérien : jamais de salle de course côté serveur). Les maisons non nobles sont meublées par `InterieurStandard` (même logique que `InterieurNoble`, dont les utilitaires `cloison`, `meuble`, `bloc` sont publics). Pas de carburant ni de réparation : le format de sauvegarde n'a pas changé.
