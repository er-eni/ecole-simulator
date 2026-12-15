# Plan de développement — ECOLE-BUSINESS Simulator

Référence de conception : [GDD.md](GDD.md). Chaque jalon se termine par : tests headless verts,
captures d'écran dans `docs/captures/`, export `build/ECOLE-BUSINESS Simulator.exe` vérifié, commit git.

## Environnement (fait)

| Élément | Version / emplacement |
|---|---|
| Godot (standard, portable) | 4.7.2-stable, `tools/godot/` (SHA-512 vérifié) |
| Export templates | 4.7.2, `%APPDATA%\Godot\export_templates\4.7.2.stable\` |
| Git | MinGit 2.56 portable, `tools/git/` |
| Police | Rubik (OFL), `ui/polices/` |
| Réinstallation | `dev/installer_outils.ps1` (idempotent) |

## Architecture

```
project.godot / export_presets.cfg / icon.svg / icon.ico
data/            Données SANS logique : textes_fr.gd (tous les textes), equilibrage.gd (toutes les valeurs),
                 ecoles.gd (salles, postes, équipements par école), objectifs.gd (objectifs guidés)
core/            Classes pures, testables : modele_ecole (toute la logique d'une école, signaux),
                 portefeuille, format_nombres, calculs_economie, fichier_sauvegarde, migrations_sauvegarde,
                 effets (arcade), construction (géométrie procédurale), palette, debug_ecole
autoloads/       Singletons : Parametres, StyleJeu, EtatJeu, Economie, Sauvegarde
                 (+ à venir : Evenements, Personnel, Prestige, Succes, Temps)
assets/kenney/   Packs CC0 (furniture_kit, mini_characters, car_kit) — voir CREDITS.md
jeu/             jeu.tscn, joueur/, interaction/, modeles.gd (chargement GLB recentré),
                 personnages/ (PNJ animés : chemins, bulles, barre d'XP),
                 ecoles/nantes/ (plan_nantes = coordonnées, batiment_nantes = décor, ecole_nantes = vue du modèle)
ui/              hud/, tablette/, mini_jeux/ (réparation, téléphone), menu_principal/, menu_pause/, debug/
tests/           Tests headless (test_*.gd) + lanceur
outils/          scenario (partie automatisée dans la vraie scène 3D), simulation d'équilibrage,
                 capture d'écran, génération d'icône, inspection de GLB
dev/             Scripts PowerShell : installer_outils, lancer, tests, exporter, capture
docs/            GDD, plan, captures
```

Principes : état pur dans `EtatJeu` (sérialisable), formules pures dans `core/` (testées),
tout texte dans `Textes.t()`, toute valeur dans `Equilibrage`, scènes minces construites en code.
Chaque école est un `ModeleEcole` (logique pure, simulable en headless) ; la scène 3D se contente
d'observer ses signaux et de lui transmettre les actions du joueur.

## Jalons

### J1 — Socle ✅
- Contrôleur FPS (touches physiques : ZQSD en AZERTY = WASD en QWERTY), course, saut, balancement.
- Interaction E instantanée ou maintenue (jauge circulaire), réticule dynamique, info-bulle,
  surbrillance pulsée, refus visible (réticule rouge + secousse).
- Salle de test procédurale, 3 interactions prototypes, élèves assis qui apparaissent.
- HUD (argent qui défile, €/s, élèves), chiffres flottants, éclats, rebonds.
- Sauvegarde 3 emplacements, auto 30 s + fermeture, JSON versionné + migration v1→v2,
  écriture atomique + .bak, gains hors-ligne 25 % / 8 h avec écran animé.
- Menu principal, pause, options rapides, menu debug F1 (debug uniquement).
- 31 tests headless, outil de capture, export exe unique + auto-vérification `--verification`.

### J2 — Tranche verticale (école de Nantes) ✅
- Packs CC0 Kenney : Furniture Kit, Mini Characters (personnages animés), Car Kit. (Quaternius
  non utilisé : téléchargements derrière une page dynamique, les packs Kenney suffisent.)
- École de quartier : hall/accueil, 2 salles (Turing ouverte, Lovelace à 1 200 €), couloir, bureau,
  salle de pause, parking et route de livraison.
- Les 6 tâches : prospects « ? » qui font la queue puis rejoignent leur poste (A) ; commande sur
  tablette, camion, carton porté vers un emplacement lumineux (B) ; cours au tableau, écrans verts,
  barres d'XP, diplôme avec toque et confettis (C) ; pannes avec fumée + mini-QTE indulgent (D) ;
  déchets et satisfaction (E) ; téléphone qui sonne + séquence de touches (F).
- Économie : frais/s par élève × satisfaction, XP passive + cours, primes de diplôme, réputation
  qui accélère les arrivées, contrats d'entreprises.
- Tablette (Tab) : achats, personnel (secrétaire qui accueille seule), statistiques. HUD : objectif
  guidé, satisfaction, réputation, alertes (file, pannes, déchets, carton porté).
- Sauvegarde v3 (migration v2 → v3). 50 tests + scénario de jeu automatisé dans la vraie scène.
- Simulation (8 parties) : 1er diplômé ≈ 2 min 20, secrétaire ≈ 5 min 15 (cible 5–10 min),
  salle 2 ≈ 8 min 40, 5 000 € gagnés ≈ 14 min.

### J3 — Personnel & formations
- Les 6 types d'employés (IA de déplacement + animation), niveaux vitesse/capacité/efficacité.
- 5 formations (Bureautique → IA & Data) avec équipement, prix, rendement.
- Satisfaction (multiplicateur), événements (portes ouvertes, salon, hackathon, panne, inspection)
  avec bannière, combo Rush x2/x3.

### J4 — Multi-écoles
- 7 écoles (Nantes, Rennes, Niort, Quimper, Bordeaux, Lyon, Paris — liste dans les données),
  bâtiments de taille croissante, paliers de déblocage, production parallèle (simulation
  abstraite des écoles non visitées), carte de France (M) + téléportation en fondu.

### J5 — Prestige
- Remise des diplômes : calcul des points Alumni, réinitialisation, arbre d'améliorations
  permanentes (sans gains hors-ligne), cérémonie (chapeaux, confettis).

### J6 — Finitions
- Écran titre cinématique, tutoriel du mentor (désactivable), ~30 succès + statistiques,
  cycle jour/nuit + cours du soir, options graphiques complètes (préréglages, résolution,
  V-Sync, IPS, ombres, AA, échelle, distance, FOV), réassignation des touches,
  mode compatibilité (`override.cfg` → `gl_compatibility`).

### J7 — Polish & équilibrage
- Effets visuels, optimisation (objectif 60 IPS en Bas sur iGPU Intel), équilibrage final
  validé par simulation (rythme du GDD §6.3 : 10–20 h au total).

## v0.2 (hors jalons, à la demande)
Améliorations payantes (durée des cours, confort), paliers de contrats OPCO, professeurs (un par salle) et grève quand la machine à café est en panne. La partie « formateurs » du jalon 3 est donc en partie faite.

## v0.3 (hors jalons, à la demande)
Agent d'entretien (3 niveaux, siestes), manifestation étudiante, plafond de pannes relevé, permis, voitures et conduite, voyage entre les 7 villes par la route (une grande partie du jalon 4 ; reste la carte de France), déblocage progressif, optimisation du rendu, sauvegarde v5. Le jalon 3 (employés restants, formations, événements) est reporté après essai de cette version.

## v0.4 (hors jalons, à la demande)
Prix selon la ville, salles plus grandes (6/9/12) et plus rentables, améliorations du personnage (cartons, vitesse d'action), sauvegarde v6.

## v0.5 (hors jalons, à la demande)
Revenus des villes relevés, bureau à partir de Rennes avec ordinateur et post LinkedIn, examen du permis (code puis rond-point d'Armor), sauvegarde v7.

## v0.6 (hors jalons, à la demande)
Gains hors-ligne supprimés, rond-point plus dur, LinkedIn toutes les 2 min 30, plus de téléphone à Nantes (prix de Nantes abaissés).

## v0.7 (hors jalons, à la demande)
Combo Rush, cartes de promotion, prospect doré, clope et café, casino parodique, fiches d'aide, sauvegarde v8.
Ensuite : v0.8 Rennes (chasse aux bugs) et Niort (jury quitte ou double), v0.9 Quimper (crêpes) et Bordeaux (cave des talents), v0.10 Lyon (cyberattaque) et Paris (prestige).

- v0.7.1 : pendant un cours, le tableau projette des fiches de cours (`data/cours.gd`).

## v0.8 (hors jalons, à la demande) : le quartier, à partir de Quimper
- Fait : mines du casino plus dures (rendu 70 %, 3 mines minimum, gain plafonné à x20) ; Maison Beurre-Salé ;
  pétanque contre Marius ; start-up de Kévin et monuments de la honte ; sauvegarde v9.
- v0.10 (v0.9 incluse) : technicien niveau 3 qui installe les postes livrés ; passants renversables (flaque,
  disparition après 1 min 30, jamais les élèves ni le personnel) ; armurerie et stand de tir à Niort (cibles
  uniquement, les armes ne sortent pas du stand) ; Burger Bazar et basket à Bordeaux ; salon de l'auto et piste
  d'essai à Lyon ; sauvegarde v10.
- v0.11 (retours d'essai) : le flan donne la nausée ; Burger Bazar et basket refaits ; bords de carte ; borne des
  essais (petit circuit chronométré ou rond-point d'Armor sans enjeu).
- v0.12 : armurerie et stand de tir retirés (achats remboursés, sauvegarde v11).
- v0.12.1 : avertissement -18 retiré de l'accueil (plus d'armes).
- v0.13 : prêt à publier (ECOLE-BUSINESS, fiches de cours inventées, export web, dépôt GitHub).
- v0.14 : comptes en ligne. Serveur Node (`serveur/` : inscription par code d'invitation, connexion, sauvegarde en ligne, purge à 14 jours, 10 comptes max), client (`Reseau`, `Compte`, écran de connexion). Sans `URL_PRODUCTION` dans `data/reseau.gd`, le jeu reste en solo local. Pas de changement du format de sauvegarde.
- Proposition (revient sur le retrait de la v0.12) : armurerie « Au Mille » dans les 7 villes (pistolet, fusil d'assaut,
  fusil de précision), stand de tir derrière, touches 1 (arme) / 2 (mains), passants touchés comme par la voiture ;
  élèves, personnel et commerçants jamais touchés, arme rangée dans l'enceinte de l'école ; sauvegarde v12.
- v0.15 : carte partagée. Une parcelle d'école par joueur le long de la route (10 au maximum, 100 m d'écart), panneau « Parcelle de … » devant chaque école, les autres joueurs visibles en direct (à pied ou en voiture, nom au-dessus), touche H pour revenir à sa parcelle. Ma parcelle reste au centre de ma scène (MondeJeu) : rien de l'école n'est déplacé. Serveur : parcelle attribuée à l'inscription (colonnes parcelle et ecole), messages position, joueurs et parcelles. Plus de voyage entre les villes en ligne (les villes deviennent des niveaux d'école, v0.16). Pas de changement du format de sauvegarde.
- v0.16 : montée de niveau d'école (en ligne). Quand toutes les salles de l'école sont ouvertes, une conseillère apparaît devant l'école (PnjNiveau) et propose l'école suivante pour 2 x le prix de sa 2e salle (Equilibrage.MONTEE_PRIX_FACTEUR, règle dans MonteeNiveau, achat par EtatJeu.monter_de_niveau) ; accepter sauvegarde puis recharge la scène avec la nouvelle école, que les voisins voient sur le panneau. Le voyage par la route reste réservé au solo. Pas de changement du format de sauvegarde.
- v0.17 : administrateur. Le compte nommé ADMIN_NOM (variable du serveur Render) est admin : panneau F2 (liste des joueurs, argent donné ou retiré, passage à une autre école, suppression d'un compte avec double clic) et menu debug F1 réservé à lui en ligne. Tout est vérifié par le serveur et journalisé ; un ordre destiné à un absent est gardé et livré à sa connexion. Le compte admin n'est jamais purgé. Pas de changement du format de sauvegarde.
- v0.18 : pétanque à deux. Au boulodrome, on peut défier un joueur en ligne (avec ou sans mise) ; il reçoit « X te défie » (Y accepte, N refuse). Chacun lance à son tour sur son écran : le coup est relayé par le serveur et rejoué chez l'adversaire, dont les positions finales font foi ; les cochonnets viennent d'une graine commune. Le serveur valide les coups, exige le même score des deux joueurs avant de payer (le gagnant empoche le double de la mise), annule la partie si quelqu'un part avant le premier coup, et donne la victoire à celui qui reste sinon. En ligne, tous les lieux du quartier sont ouverts dès Nantes. Décision : plus de version de bureau, tout se joue sur le web. Pas de changement du format de sauvegarde.
- v0.19 : course à plusieurs. À la borne des essais, en ligne, une 3e destination : la course sur le circuit (jusqu'à 10 pilotes, 3 tours). Les pilotes s'échauffent en attendant ; dès que deux sont là, 20 s de compte à rebours, puis tout le monde est placé sur la grille, feux de départ, et c'est parti. On voit les voitures des autres (positions envoyées 10 fois par seconde et lissées). Le serveur classe les pilotes dans l'ordre d'arrivée, avec le temps mesuré de son côté ; au moins 3 arrivés : prime pour le podium (x3, x2, x1). Rentrer en ville en cours de course = abandon. Pas de changement du format de sauvegarde.
- v0.20 : retours d'essai. (1) Armurerie « Au Mille » remise (patch : pistolet, fusil d'assaut, fusil de précision, cibles ; seuls les passants sont touchés ; sauvegarde v12) ; armes interdites dans les parcelles d'école. (2) Carte ronde : le quartier commun (commerces, activités, concession) au centre, identique pour tous, une route circulaire autour, les 10 parcelles d'école à l'extérieur. Ma parcelle reste à l'origine de ma scène, c'est le reste qui tourne (MondeJeu.vers_monde / vers_local). La concession reste à toutes les étapes. (3) Lumière corrigée pour le rendu web (Compatibilité) : moins d'éclairage ambiant et de soleil. (4) Connexion : un seul bouton « Rejoindre la partie en ligne » (plus de création de partie). (5) Nouvelle version : le serveur refuse les pages d'une autre version, qui affichent « nouvelle version » et se rechargent. (6) LinkedIn devient un vrai chat partagé : fil des messages de tous les directeurs, barre d'écriture en bas, même temps de recharge qu'avant (150 s), 2 s minimum entre deux messages côté serveur. Pas de modération automatique : seul l'administrateur peut couper un compte.
- Ambiance visuelle : fin d'après-midi (data/ambiance.gd), moins de zones brûlées, soleil atténué en version web.
- **v0.21** : (1) Joueur contre joueur : écraser un joueur à pied avec sa voiture, ou lui tirer dessus, l'assomme 5 s (écran taché de sang « Vous êtes assommé(e) ! X vous a écrasé / tiré dessus ») ; le jeu de l'attaquant signale le coup, le serveur le vérifie (serveur/src/pvp.js : portée, pas dans une école, pas déjà assommé, cadence). (2) Grand circuit (750 m, en ligne seulement) avec sa course à plusieurs (une salle par circuit) et tableau des 4 meilleurs temps de chaque circuit (table 
ecords, serveur/src/circuits.js). (3) PNJ du centre à leur place (Personnage.creer(..., repere)), traits de la route circulaire dans le bon sens. (4) Optimisation : niveaux de détail des personnages (ombres, animation, masquage selon la distance à la caméra). (5) Touches ZQSD affichées pour les aides et l'OPCO sur clavier AZERTY (web). (6) Passants partagés : 40 passants identiques pour tous, marchant sur la route circulaire d'après l'heure du serveur (ParcoursPnj) ; le serveur retient ceux qui sont à terre 90 s (serveur/src/pnj.js).
- **v0.22** : (1) Le centre est refait autour de **deux routes qui se croisent** (est-ouest « Avenue du Commerce », nord-sud « Boulevard du Casino », 8 m de chaussée, trottoirs, passages piétons, lampadaires) ; les commerces les bordent, façade vers la route (`data/centre.gd`, `DecorCentre`, chaque lieu est posé avec une position et un lacet par `Quartier._poser_lieu` ; le solo garde l'ancienne rue). (2) **Casino mini-ville** dans l'angle sud-ouest (`CasinoVille` : grande salle avec roulette 3D et croupière, machines à sous, crash, mines, plinko, tour de l'hôtel, bar, fontaine, palmiers) ; le casino en ligne de l'ordinateur du directeur est retiré. Les cinq mêmes jeux, chacun à sa table (`FenetreCasino` + `CasinoSite.jeu_unique`), avec une belle roulette (`RouletteVue` : roue de 42 cases, bille qui ralentit et rebondit, derniers numéros). (3) Joueur assommé : les autres le voient couché avec des étoiles (`VisuelJoueur`, drapeaux de présence) ; **protection de 10 s** à l'arrivée et au réveil (serveur `pvp.js`, bulle bleue visible), qui s'arrête dès qu'on attaque. (4) Optimisation à 30+ élèves : animations des personnages avancées à la main, coupées hors champ de la caméra et espacées selon la distance.- **v0.23** : les maisons du centre. (1) **10 parcelles de maison** (300 000 €, une par joueur) le long des quatre bras des routes, avec panneau « À VENDRE » / chantier / « Chez … » (data/maisons.gd, MaisonsVille). (2) **Constructeur de maisons** (bureau vitré, maquettes, grue et pelleteuse) au bord de la route est-ouest, avec sa fenêtre (FenetreConstructeur : plan des parcelles cliquable, liste des dix maisons). (3) **Dix maisons** modélisées de 400 k€ (maisonnette) à 5 Md€ (palace moderne : fontaine, jardin, héliport) (ModelesMaisons), chantiers de 10 minutes à 2 heures montrés comme un vrai chantier avec murs qui montent, échafaudage, grue, pelleteuse, camions (ChantierMaison). On peut changer de maison (démolition, nouveau chantier, pas de remboursement). Le serveur garde les parcelles et la fin des chantiers (serveur/src/maisons.js, table maisons) et diffuse l'état à tous ; le jeu ne débite qu'à sa confirmation. Pas de changement du format de sauvegarde.
- **v0.24** : retouches des maisons et attentes. (1) Le dessous des toits à deux pentes est fermé (_mesh_prisme avait un fond ouvert : on voyait à travers le débord). (2) **Écrans d'attente** (EcranChargement, ui/) : rouet + barre qui glisse. Plein écran pendant le chargement de la scène de jeu (entrée en ligne, changement d'école, montée de niveau, ordre admin) ; sur le web il est aussi dessiné en HTML/CSS dans la page, car le navigateur continue de l'animer quand le jeu est bloqué à construire l'école. Bandeau en haut de l'écran quand la connexion au serveur est coupée (redémarrage du serveur) jusqu'à la reprise de session ; rouet sur l'écran de connexion et sur « Nouvelle version ». (3) Changer de maison ouvre une fenêtre « Es-tu sûr ? » (détruit l'ancienne, sans remboursement) au lieu du double clic. (4) **Catalogue** dans le constructeur : photo 3D de la maison survolée qui tourne lentement (ApercuMaison, SubViewport à monde 3D propre), avec nom, prix, durée et description.
- **v0.25** : écoles en U (patch fourni par l'utilisateur). Accueil au fond d'une cour, salles 1 et 2 aux angles, les suivantes dans deux ailes avec une porte au bout, allée de livraison jusqu'à la palette, nouvelles façades (atrium vitré, étages en décor, auvent, enseigne ; `FacadeEcole`) aussi sur les parcelles des autres ; Nantes garde son plan au sol. Tests `test_plan.gd`. En plus du patch : `FusionDecor` fusionne les volumes fixes par matériau (au pire cas, dix écoles de Paris : appels de rendu de 2 128 à 1 127).
- **v0.26** : économie, mobilité, événements, intérieurs. (1) **Progression linéaire** : prix de montée par table (`Equilibrage.MONTEE_PRIX`). (2) **Secrétaire formable** (5 niveaux, `EMPLOYES_VITESSES`). (3) **Renaissances** (`Renaissance`, `DonneesRenaissance`, `EtatJeu.renaitre` ; maisons, garage, armurerie conservés). (4) **Trottinette puis chariot** (`Mobilite`, boutique « Roule-Malin », touche C ; le chariot porte +3 cartons). (5) **Mini-carte 3D** (`MiniCarte` : caméra oblique ronde qui suit le joueur, M pour agrandir, pastilles des joueurs et parcelles) et **jour/nuit** (`Ambiance.etat`, 20 min de cycle partagé, `CycleJour`). (6) **Décoration et personnalisation** (`DonneesDecor`, `Personnalisation`, `DecorSalles`, thèmes achetables dans l'onglet École). (7) **Événements d'école** (`EvenementsEcole`) : portes ouvertes (élèves guides, formation suspendue), **salon étudiant** (hangar au centre du monde, stand payant, arrivées x3), inspecteur (conforme ou amende). (8) **Intérieurs de maison** avec étages et escaliers, style propre à chaque modèle et détail croissant avec le prix (`InterieurMaison.STYLES`, niveaux 0 à 5 : tableaux, rideaux, moulures, cheminée, colonnes, lustres, dorures ; `EntreeMaison`) et maisons agrandies (`ModelesMaisons.ECHELLES`). (9) **Visiter l'école d'un autre joueur** (message serveur `visite`, préchargé à l'approche donc entrée immédiate, `VisiteEcole` : salles, places et élèves lus dans sa dernière sauvegarde, visite hors carte donc sans tir). Sauvegarde v13. Tests `test_v26.gd`, `test_v26_complet.gd`, `service.test.js`.
  (10) **Fenêtres transparentes** (hors patch) : verre avec reflets du ciel ; murs de mon école, des intérieurs de maison, du bureau du constructeur et des visites réellement percés, étages et atrium creux ; pelouse et arbres autour des intérieurs ; sur les murs pleins (maisons vues de dehors, rez-de-chaussée des voisins) une vitre qui simule une pièce. Corrections du patch : événements d'école qui n'étaient jamais libérés, touche H depuis une maison ou une visite, tableaux devant les fenêtres. Test `test_verre.gd`.
- **v0.27** : retours d'essai. (1) **Visite des écoles** refaite : la vraie école du voisin, à sa place, construite avec le même code que la sienne (`EcoleVisitee`, `VisitesEcoles`) ; on entre et on sort à pied, rien n'y est actionnable. Le serveur envoie l'état visible de la sauvegarde. Plus de salle de visite à part. (2) **Renaissance** : les cartes de promotion sont gardées ; les menus se redécouvrent (`Deblocages.PAR_VIE`) ; il faut gagner plus à chaque fois, points en racine cubique plafonnés à 6 ; les niveaux de boosts s'ouvrent au fil des renaissances ; 4 nouveaux boosts. (3) Onglet **Mes boosts** (`BilanBoosts`). (4) **Amazon Prime** (amélioration du personnage : livraisons deux fois plus rapides). (5) **Salon étudiant** refait, avec explication animée à la première entrée (`ExplicationSalon`, `SalonVivant`). (6) Mini-carte en voiture. Pas de changement du format de sauvegarde. Tests `test_v27.gd`.
- **v0.28** : (1) **Le lac** : boost de renaissance (1 point) qui fait apparaître un lac derrière l'école, avec ponton, chemin et cabane de pêche (`LacEcole`), visible aussi par les voisins (`lac` dans la liste des parcelles). Canne à 4 M€, 5 améliorations (chances de légendaire de 1 % à près de 7 %), 15 poissons en 4 raretés, carnet de pêche (`Peche`, `DonneesPoissons`, `PorteCanne`). La canne et le carnet survivent aux renaissances. Sauvegarde v15. (2) **Barre d'objets** : 1 arme, 2 mains, 3 trottinette, 4 chariot, 5 canne (`ObjetsEnMain`), monture visible devant soi. (3) Les autres joueurs voient l'arme, la canne ou la monture (colonne `o` de la présence). (4) Salon étudiant au bord du boulevard nord. Tests `test_v28.gd`.
- **v0.29** : maisons praticables. Les dix maisons du centre sont de vrais bâtiments : porte ouverte, on entre à pied (plus de clic ni de téléportation), pièces meublées, étages et escaliers au même endroit que l'extérieur (`ModelesMaisons.construire` s'appuie sur `InterieurMaison`, qui ajoute façade de la couleur du modèle, toit, perron, jardin, tours du château, portique du palace, bassin). Les gabarits suivent les plans intérieurs (`GABARITS` = `PLANS`, palace ramené à 23 m pour tenir sur la parcelle) ; fenêtres en verre transparent de la v0.26. `EntreeMaison` disparaît. Maquettes et aperçu du constructeur : coque seule (`interieur = false`). Capture `--devant=p:distance`.
- **v0.30** : aéroport. À l'est (hors des écoles, carte agrandie à 640 m de rayon), avenue, parking, terminal vitré avec tarifs et comptoir de parachute, tour de contrôle, aire de stationnement et piste 18/36. Neuf aéronefs à acheter (ULM, avion à hélice, hélicoptère, chasseur, trois jets, gros avion à hélice, gros-porteur ; prix dans `AERONEFS`) puis à piloter en vol arcade (`jeu/aeroport/aeronef.gd`), vus par les autres joueurs via `air_<id>`. Parachute (touche Espace en chute) ; chute violente sans parachute = assommé 5 s. Sauvegarde v15 (`aviation`), limites serveur élargies.
- **v0.30, correctifs** : (1) Décors d'école : le tapis du thème était sous le revêtement du hall, le canapé et la bibliothèque dans la façade ; un tapis de thème est ajouté dans chaque salle. (2) Cendrier et tasse suivent le recul de l'accueil (à partir de Rennes). (3) Après une première renaissance, les onglets et tout le personnel restent ouverts. Tests `test_v30_correctifs.gd`.
- **v0.30, tablette** : les onglets sont remplacés par un accueil à six tuiles (Acheter, Équipe, Améliorer, Décor, Renaissance, Infos et aide) avec pictogramme et résumé ; chaque tuile ouvre sa page avec « Retour » (Échap revient à l'accueil). Une rubrique pas encore découverte reste visible et dit comment l'ouvrir.
- **v0.31** : téléphone [A] (touche physique Q, donc « A » sur un clavier AZERTY). Messages entre joueurs en ligne avec notification, et six appels payants qui jouent une scène chez la cible : **Collectif de blocage** fictif (poubelles en feu, palettes, drapeaux et banderoles inventés, bloqueurs sur la route devant l'école ; arrivées d'élèves réduites tant qu'un bloqueur est debout ; on le lève en appelant la **brigade anti-émeute** depuis son téléphone ou en tirant dessus), **tueur à gages** (2 voitures, 4 tireurs ; on se défend, une balle assomme comme une voiture, jamais dans une école ni pendant la protection), **livraison de pizzas**, **faux contrôleur** (question absurde, pot-de-vin, amende), **hélicoptère de paparazzi** (modèle de l'aéroport, abattable) et **dépanneur** (la voiture part en fourrière, même en roulant). Le serveur ne simule rien : `serveur/src/telephone.js` relaie et limite (1 message/s, 1 contrat/25 s par appelant, 1 par 15 s sur une même cible, 1 de chaque type à la fois ; remboursement si refusé). Scènes dans `jeu/evenements/`, tirs via `ActeursTirables`. Aucun changement de sauvegarde (la messagerie de la session n'est pas sauvegardée). Capture : `--contrat=…`, `--brigade=`, `--temps=`, `--telephone=`.

## v0.31 (suite) : pilotage, véhicules, maisons nobles, pêche, images par seconde
- Vol façon simulateur (`Aeronef`, `InstrumentsVol`) : manette des gaz qui reste en place, manche souris/flèches, virage par
  inclinaison, décrochage, volets [F], vue cockpit [V], note d'atterrissage ; hélicoptère : montée et descente à inertie.
- `Flotte` + `MenuVehicules` [G] : un exemplaire de chaque véhicule possédé, qui reste où on le laisse et que les autres
  voient (`vehicules`, gardé en mémoire par le serveur). L'aéroport ne montre plus que des modèles d'exposition.
- Château et palace redessinés (`FacadesNobles`).
- Pêche : ombres des poissons (`OmbrePoisson`), coups dans le bouchon puis vraie touche, petite phrase à la prise.
- Décors fixes fusionnés (`FusionDecor`, les maillages sans index sont indexés avant fusion) ; Échap dans le navigateur.

## v0.31.1

- Correctif : la version web se figeait après la mort d'un tueur à gages ou au départ de l'équipe (personnage supprimé resté
  en liste). Même code corrigé dans le blocus.
## v0.32

- **v0.32** : vol entièrement libre (l'assiette est une base orthonormée, sans butée : boucles, tonneaux, vol dos ; le poids ramène toujours le nez vers le sol, le virage vient de l'inclinaison) ; touche [V] aussi en voiture : première personne avec tableau de bord, volant qui tourne, pavillon, tête orientable à la souris, carrosserie masquée (`Voiture.vue_premiere`) ; aéronefs au repos sans travail par image ; vrai cockpit 3D (`Cockpit` : verrière, montants, planche de bord, manche ou volant en V, manette des gaz, collectif d'hélicoptère qui suivent les commandes) et habitacle de voiture avec compteur. Aucun changement de sauvegarde.
- **v0.32 (suite, hors patch)** : (1) 4 véhicules dehors au maximum par joueur (voiture de l'école comprise ; `VEHICULES_SORTIS_MAX`, imposé aussi par le serveur). (2) Fin des à-coups en regardant la ville de loin sur le web : préparation des matières derrière l'écran de chargement (`Prechauffage`). (3) **Appartements** dans la tour derrière le casino : 500 000 €, un par joueur, à l'étage de sa parcelle, ascenseur, baies et balcon ; gardé à la renaissance ; sauvegarde v16. (4) **Effondrement** : un aéronef lancé à plus de 15 m/s casse la tour en deux (explosion, le haut bascule et s'écrase, gravats), reconstruction après 3 minutes, vue par tous (`serveur/src/tour.js`). Tests `test_v32_tour.gd`, `serveur/test/tour.test.js`. Captures : `--appart`, `--chute_tour=`, `--vue_tour=`.

## v0.33

- **v0.33** : se poser sur les bâtiments (rayon vers le bas sur la couche `COUCHE_TOIT`, `Construction.toit_posable` : toits plats des maisons modernes, toit des écoles, terminal de l'aéroport, terrasse du palace ; l'appareil suit la hauteur de la surface sous lui, glisse du bord et retombe) ; héliport doré sur la terrasse du palace, escalier depuis le 3e étage (`InterieurMaison.acces_toit`, `trou_toit`) ; intérieurs du manoir, du château et du palace refaits (`InterieurNoble` : hall, galeries, trois pièces par étage séparées par de vraies cloisons à portes, couloirs d'escalier de chaque côté) ; soute de l'avion de transport (`Soute`) : fuselage creux, rampe arrière, on y entre à pied, le poste de largage lance un vol automatique (montée à 160 m puis palier, demi-tour vers le centre de la carte) pendant que le joueur circule dans la soute (emporté avec l'appareil) et saute par la rampe. Aucun changement de sauvegarde.
- **v0.33 (suite, hors patch)** : (1) **Pilotage façon Arma 3** : gaz/collectif (Maj et W), palonniers (A et E), [R] pour sortir, stationnaire automatique (X), regard libre (Alt), zoom (clic droit) ; l'assiette reste, l'hélicoptère a de l'élan et se met en route avant de décoller. (2) **Étages de la tour** : achat à 10 000 000 €, rachat entre joueurs à 1,2 fois le prix payé, sans remboursement de l'ancien ; fenêtre des 10 étages à la porte ; serveur etages.js ; sauvegarde v17 (ancien appartement remboursé). (3) **Jardin et entrée** devant la tour. Tests 	est_v32_tour.gd, serveur/test/etages.test.js. Capture : --etages.

## v0.34

- **v0.34** : (1) **Hélicoptère de voltige** (25 000 000 €), second appareil à côté de l'ancien : assiette entièrement libre (boucles, tonneaux, vol sur le dos), poussée et vitesse plus fortes. (2) **Véhicules des autres solides** ; un choc violent (8 m/s d'écart ou plus) fait **exploser** les deux ; un contact doux bloque. (3) **Soute d'un autre joueur** : on y entre, il nous emporte, on saute en parachute. (4) Tour : plancher solide pour chaque appartement, **3 appartements au plus** par joueur. Tests `test_v34.gd`, `serveur/test/chocs.test.js`. Aucun changement de sauvegarde.

## v0.35

- **v0.35** : optimisation et nouveautés du ciel. Qualité automatique (`QualiteAuto` / autoload `Qualite` : échelle 3D, portée des ombres et détail des personnages baissent vite si les images/s tombent, remontent lentement ; option « Qualité automatique »), `DistanceDecor` (petits décors masqués au loin), écoles visitées construites en petites étapes (`EcoleVisitee`, `BatimentNantes.phases`, `FusionDecor.Chantier`), collisions des aéronefs avec les bâtiments (`Aviation.choc` : arrêt doux ou écrasement), météo commune à tous (`Meteo` / `MeteoCiel` : clair, nuageux, pluie, brouillard, orage ; vent qui pousse les aéronefs et dévie le parachute), cible de largage et prime de précision (`PrecisionParachute`, `CibleLargage`), fret aérien avec bureau et balises (`Fret`, `FretAerien`), course aérienne chronométrée à 7 portes avec classement en ligne (`CourseAerienne`, `CourseCiel`, circuit « ciel » côté serveur), largage visible des autres joueurs, intérieurs des autres maisons refaits avec cloisons, portes et mobilier au thème du modèle (`InterieurStandard`), héliport au sol du château.
