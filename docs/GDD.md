# PROJET : ECOLE-BUSINESS Simulator — jeu 3D incrémental en première personne

> Document de conception de référence (fourni au lancement du projet, tenu à jour).
> Le plan de développement détaillé et l'état d'avancement sont dans [PLAN.md](PLAN.md).

## 0. Contraintes absolues

- Machine Windows 10/11 vierge. J'ai les droits admin pour développer, mais **le jeu final doit se lancer SANS droits admin** : un seul .exe portable, sans installateur, qui fonctionne depuis n'importe quel dossier utilisateur (Bureau, Documents, clé USB).
- **Aucune licence payante.** Uniquement des outils gratuits/open source et des assets CC0 (domaine public).
- Moteur : **Godot 4 (dernière version stable, édition standard, PAS .NET)**, langage **GDScript** uniquement.
- Langue du jeu : **français uniquement**. Tous les textes centralisés dans un seul fichier (ex. `res://data/textes_fr.gd` ou un CSV) pour pouvoir les retoucher facilement.
- Clavier **AZERTY par défaut** (ZQSD) + support QWERTY (WASD) et touches réassignables.
- Audio : **ne pas y passer de temps.** Les joueurs n'auront pas d'enceintes. Pas de musique ni de bruitages à produire. Tout le « feedback » passe par le VISUEL. (Prévoir juste un bus audio vide et un curseur volume dans les options, désactivé par défaut.)

## 1. Mise en place de l'environnement (à faire toi-même)

1. Télécharge Godot 4 stable (zip Windows 64-bit) depuis le site officiel godotengine.org ou le GitHub officiel godotengine/godot, dans `tools/godot/` du projet (version portable, pas d'installation système).
2. Télécharge les **export templates** de la MÊME version et installe-les dans `%APPDATA%\Godot\export_templates\<version>\`.
3. Configure un preset d'export « Windows Desktop » : PCK embarqué dans l'exe (un seul fichier), nom `ECOLE-BUSINESS Simulator.exe`, sortie dans `build/`.
4. Initialise un dépôt git, commit à chaque jalon validé.
5. Vérifie que tu sais lancer : l'éditeur, le jeu en ligne de commande, les tests en `--headless`, et l'export en `--headless --export-release`.

## 2. Pitch

**ECOLE-BUSINESS Simulator** — Tu es le directeur d'une école d'informatique. Tu commences seul dans une petite école de quartier : tu accueilles toi-même les élèves, installes les PC, donnes les cours, répares les pannes. Puis tu embauches du personnel qui automatise chaque tâche, ton école grandit, et tu ouvres une 2e école dans une autre ville, puis une 3e… jusqu'à un réseau national. Objectif : le plus d'élèves possible pour gagner le plus d'argent.

Genre : **« Simulator » en première personne façon Supermarket Simulator / Internet Cafe Simulator, croisé avec un jeu incrémental (idle) façon hits Steam actuels.** Ton : léger, satisfaisant, arcade. Jamais pénible.

## 3. Direction artistique

- **3D low-poly stylisé**, façon Two Point Campus : formes simples, couleurs chaudes et saturées, éclairage doux, ombres propres, intérieur lumineux et lisible.
- **Bâtiments classiques et réalistes** (pas de science-fiction, pas d'espace) : salles de classe, couloirs, accueil, bureau du directeur, salle de pause avec machine à café, salle serveur, cour/parking.
- Énergie visuelle « arcade » : chiffres flottants qui jaillissent (+50 €, +1 élève), particules, petits rebonds (« squash & stretch ») sur les objets, flash/contour lumineux sur les objets interactifs, compteurs qui défilent, écrans de PC animés.
- Élèves et personnel : petits personnages low-poly animés (marche, course, assis à un PC, café, dodo sur le clavier).
- Assets : **uniquement CC0**, depuis les sites officiels de **Kenney (kenney.nl)** et **Quaternius (quaternius.com)** (mobilier, bâtiments, personnages animés). Si un asset manque, le modéliser procéduralement (primitives Godot / CSG / maillages générés). Lister chaque pack utilisé dans `CREDITS.md`.
- HUD moderne et propre (police libre type Inter / Rubik / Montserrat, licence OFL), coins arrondis, couleurs vives mais sobres.

## 4. Contrôles et interaction

- ZQSD / souris pour se déplacer et regarder, Maj = courir, **E = interagir** (viser + appuyer ou maintenir 1 à 3 s avec jauge circulaire), clic gauche = action principale, **Tab = tablette de gestion**, M = carte de France, Échap = pause.
- Réticule central qui change de forme quand on vise un objet interactif + info-bulle courte (« [E] Accueillir le prospect »).
- Porter des objets (cartons) : on les prend avec E, on les pose sur des **emplacements prédéfinis qui s'illuminent** (pas de placement libre au centimètre).

## 5. Boucle de jeu

### 5.1 Tâches manuelles → automatisées par le personnel
Chaque tâche est faite à la main au début, puis déléguée à un employé (embauche + niveaux d'amélioration : vitesse, capacité, efficacité). Toutes les actions durent 1 à 3 secondes avec un retour visuel bien satisfaisant.

| Tâche manuelle | Mécanique arcade | Employé qui automatise |
|---|---|---|
| **A. Accueillir les prospects** | Un prospect arrive à l'accueil avec une bulle « ? », tu lui parles (E) → inscription, +1 élève, il court s'asseoir | Secrétaire |
| **B. Installer le matériel** | Un camion livre des cartons (ils tombent avec un rebond devant l'entrée), tu les portes vers les emplacements lumineux dans les salles (PC, écran, chaise, table) | Technicien |
| **C. Donner les cours** | Tu vas au tableau d'une salle et lances une session (maintenir E), les élèves gagnent de l'XP jusqu'au diplôme | Formateurs (un par formation) |
| **D. Réparer les pannes** | PC qui fume, imprimante bloquée, machine à café en panne → mini-QTE de 1-2 s (appuyer au bon moment sur une jauge) | Support informatique |
| **E. Ménage & confort** | Gobelets et papiers qui traînent, clim → ramasser/régler ; influence la **satisfaction** | Agent d'entretien |
| **F. Démarcher les entreprises** | Au téléphone du bureau (à partir de la 2e ville) : mini-jeu rapide pour décrocher un contrat d'alternance/stage → gros bonus | Chargé relations entreprises |

Le premier employé doit pouvoir être embauché en **5 à 10 minutes** de jeu. Le joueur ne doit jamais rester bloqué longtemps sur des tâches manuelles répétitives.

### 5.2 Économie
- **Élèves inscrits** (limités par le nombre de places équipées) → **frais de scolarité** encaissés en continu (€/s).
- **Satisfaction** (propreté, pannes, confort) → multiplicateur de revenus et d'inscriptions.
- **XP de formation** → les élèves obtiennent leur **diplôme**, libèrent leur place et deviennent des alumni (compteur pour le prestige).
- **Réputation** de chaque école → vitesse d'arrivée des prospects.
- **Formations** à débloquer, chacune avec son équipement, son prix et son rendement croissant : Bureautique → Développement web → Réseaux & systèmes → Cybersécurité → IA & Data.
- Améliorations achetables : salles supplémentaires, matériel amélioré, personnel, pubs, partenariats, etc.
- Toutes les valeurs d'équilibrage dans **un fichier de données unique** (ex. `res://data/equilibrage.gd` ou JSON), jamais en dur dans le code.

### 5.3 Combo « Rush »
Enchaîner rapidement des actions déclenche un multiplicateur temporaire (« RUSH x2 ! », « x3 ! »…) bien visible à l'écran.

Réglage v0.7 : 4 / 9 / 16 actions enchaînées = x2 / x3 / x5.

### 5.3 bis Récompenses, pauses et casino (v0.7)
- **Cartes de promotion** (1 parmi 3 selon les diplômés), **prospect doré**, fiches « Nouveau ! » et onglet Aide.
- **Pauses** : clope (vitesse puis nausée) et café, en salle de pause.
- **Casino parodique** sur le PC du bureau : argent du jeu uniquement, avantage net à la maison.
- Prévu ensuite, une mécanique par ville : Rennes chasse aux bugs, Niort jury quitte ou double,
  Quimper crêpes de la pause, Bordeaux cave des talents, Lyon cyberattaque, Paris prestige (§6.2).

### 5.4 Événements (aléatoires et périodiques)
- **Journée portes ouvertes** : afflux massif de prospects pendant 60 s.
- **Salon étudiant**, **hackathon** (bonus d'XP), **panne réseau générale** (tout le monde au travail !), **inspection** (satisfaction élevée = gros bonus).
- Bannière animée en haut de l'écran pour chaque événement.

### 5.5 Cycle jour / nuit
- Une journée de jeu dure quelques minutes réelles (valeur réglable). Lumière dynamique qui change, éclairage intérieur qui s'allume le soir.
- Le soir, l'école se vide progressivement ; on peut débloquer des **cours du soir** (bonus de nuit).

## 6. Progression : écoles et prestige

### 6.1 Plusieurs écoles (sans réinitialisation)
- 7 écoles dans des villes françaises (par défaut : Nantes, Rennes, Niort, Quimper, Bordeaux, Lyon, Paris — liste facile à modifier dans les données).
- Bâtiments classiques de plus en plus grands : petite école de quartier → bâtiment sur 2 étages → grand bâtiment → campus.
- Chaque école se débloque en atteignant un palier (élèves + chiffre d'affaires). Toutes les écoles continuent de produire en parallèle.
- **Carte de France stylisée (touche M)** pour voir les écoles, leurs revenus, et se « téléporter » de l'une à l'autre (fondu au noir).

### 6.2 Prestige « Remise des diplômes »
- Une fois débloqué, permet de tout remettre à zéro (écoles, argent, améliorations classiques) contre des **points Alumni** calculés selon les élèves diplômés.
- Les points Alumni achètent des **améliorations permanentes** dans un arbre dédié : personnel plus rapide, frais de scolarité plus élevés, meilleur départ, etc.
- Cérémonie visuelle satisfaisante (chapeaux de diplômés lancés en l'air, confettis).

### 6.3 Rythme cible (à vérifier par simulation, voir §9)
- 1er employé : 5–10 min
- 2e école : ~45 min–1 h
- 1er prestige rentable : ~2–3 h
- Toutes les écoles + bon nombre de prestiges : **10 à 20 h au total**
- Grands nombres : affichage français (12 450 €, 1,2 k, 3,4 M, 5,6 Md, puis notation 1,2e15).

## 7. Sauvegarde

- **3 emplacements de sauvegarde** (avec aperçu : école, argent, temps de jeu, date).
- Sauvegarde automatique **toutes les 30 s** + à la fermeture + à chaque changement d'école/prestige.
- Format JSON versionné (champ `version` + migrations), écriture atomique (fichier temporaire puis renommage) + copie `.bak` de la sauvegarde précédente. Résister à une sauvegarde corrompue (charger le .bak).
- Emplacement : `user://` avec `application/config/use_custom_user_dir = true` et nom de dossier « ECOLE-BUSINESS Simulator » → `%APPDATA%\ECOLE-BUSINESS Simulator\` (aucun droit admin requis).
- **Aucun gain hors-ligne** (décision v0.6, jugé trop facile) : le jeu fermé ne rapporte rien.

## 8. Menus, extras et options

- **Écran titre** avec vue cinématique de l'école (caméra qui tourne lentement autour/à travers l'école, jour qui se lève), logo « ECOLE-BUSINESS Simulator ».
- **Tutoriel guidé** au début : un mentor (ancien directeur) explique les bases par petites bulles et objectifs (« Accueille ton premier élève »). Désactivable.
- **Tablette de gestion (Tab)** : finances, élèves, personnel, améliorations, formations, statistiques, succès.
- **Succès** (~30) avec notification animée, et **statistiques** (temps joué, élèves diplômés, argent total gagné, nombre de prestiges…).
- **Options graphiques** : préréglages Bas/Moyen/Haut/Ultra, résolution, plein écran/fenêtré, V-Sync, limite d'IPS, ombres, anti-aliasing, échelle de rendu, distance d'affichage, **FOV**, sensibilité souris, inversion axe Y, réassignation des touches.
- Option **« Mode compatibilité »** (redémarre le jeu avec le renderer OpenGL `gl_compatibility` via `override.cfg`) pour les vieux PC de bureau à GPU intégré.
- Objectif perf : **60 IPS en préréglage Bas sur un PC de bureau avec GPU Intel intégré**.

## 9. Méthode de travail et vérification

Travaille par jalons, chacun **jouable et vérifié** avant de passer au suivant :

1. **Socle** : projet Godot, contrôleur FPS (ZQSD), interaction E, une salle grise, HUD minimal, sauvegarde/chargement. Export .exe fonctionnel.
2. **Tranche verticale** : école 1 complète avec les 6 tâches manuelles, économie de base, 1er employé, feedback arcade. Doit déjà être amusant pendant 15 min.
3. **Personnel & formations** : tous les employés, toutes les formations, satisfaction, événements, combo Rush.
4. **Multi-écoles** : 7 écoles, carte de France, production parallèle.
5. **Prestige** : Remise des diplômes + arbre Alumni.
6. **Finitions** : écran titre, tutoriel, succès/stats, cycle jour/nuit, options graphiques, mode compatibilité.
7. **Polish & équilibrage** : effets visuels, performances, équilibrage final.

Vérifications obligatoires :
- **Tests automatisés** en `--headless` pour : économie, sauvegarde/chargement/migration/corruption, formatage des grands nombres.
- **Script de simulation d'équilibrage** (headless) qui simule un joueur « moyen » en accéléré et affiche les temps pour atteindre chaque palier (1er employé, chaque école, 1er prestige, fin). Ajuste `equilibrage` jusqu'à respecter le rythme du §6.3.
- **Menu debug** (F1, uniquement en build debug) : ajouter de l'argent, accélérer le temps x10/x100, débloquer une école, déclencher un événement.
- **Captures d'écran automatiques** de chaque jalon (via un script qui lance une scène et sauvegarde une image) pour vérifier visuellement le rendu.
- Après chaque jalon : exporter `build/ECOLE-BUSINESS Simulator.exe` et vérifier qu'il se lance, sauvegarde dans `%APPDATA%\ECOLE-BUSINESS Simulator\`, et ne demande aucun droit admin.

Code : GDScript typé, propre et commenté en français, architecture claire (autoloads pour état du jeu / sauvegarde / économie / événements, scènes séparées par école, données séparées du code). Pas de dépendance externe payante.

## 10. Livrables finaux

- `build/ECOLE-BUSINESS Simulator.exe` — un seul fichier, portable, sans admin.
- `README.md` (en français) : comment jouer, contrôles, où sont les sauvegardes, comment recompiler.
- `CREDITS.md` : packs d'assets CC0 et polices utilisés.
- `docs/GDD.md` : ce document de conception, tenu à jour.
- Dépôt git propre avec un commit par jalon.

## Le quartier (v0.8)
De l'autre côté de la route, à partir de Quimper (`data/quartier.gd`) : des lieux où aller soi-même quand
l'école tourne seule. Un lieu ouvert reste dans les villes suivantes. Boulangerie (bonus temporaires,
fournées, crise de foie), pétanque contre Marius, Kévin (gouffre à argent : en moyenne il rend moins qu'il
ne prend, chaque faillite laisse un monument).

## Rue et quartier (v0.10)
- **Technicien de maintenance niveau 3** : va chercher les cartons livrés et installe les postes.
- **Passants** : étrangers à l'école, renversables en voiture ; corps et flaque disparaissent après 1 min 30.
  Les élèves et le personnel ne sont jamais touchés.
- **Burger Bazar (Bordeaux)** : recopier un burger modèle avec quatre garnitures ; la règle s'affiche avant le chrono.
  Bonus « Menu complet » (revenus x1,5), cacahuètes en déchets dans l'école. Marque réelle : à rebaptiser en cas
  de diffusion.
- **Basket (Bordeaux)** : 45 s ; le ballon part là où est le cercle de visée, qui tremble (vert = panier).
- **Salon de l'auto (Lyon)** : neuf voitures sur plateaux, +2 % de revenus par voiture possédée.
- **Borne des essais** : petit circuit chronométré ou rond-point d'Armor (sans enjeu).
- **Bords de carte** : haie et mur invisible, retour devant l'école en cas de chute.
