# ECOLE-BUSINESS Simulator

Tu es le directeur d'une école d'informatique. Accueille les élèves, donne les cours, embauche
du personnel et transforme ta petite école de quartier en réseau national.

> **État : jalon 2 (tranche verticale) terminé.** L'école de Nantes est jouable : accueil des
> prospects, livraison et installation des postes, cours, pannes, ménage, démarchage
> téléphonique, tablette de gestion et première embauche. Voir [docs/PLAN.md](docs/PLAN.md).

### Les tâches de l'école

| Tâche | Où | Comment |
|---|---|---|
| Accueillir les prospects (« ? ») | Comptoir du hall | Maintenir E |
| Commander des postes | Tablette (Tab) | Le camion livre un carton devant l'entrée |
| Installer un poste | Salle de classe | Prendre le carton (E), le poser sur un emplacement lumineux (maintenir E) |
| Donner un cours | Tableau de la salle | Maintenir E : les élèves gagnent de l'XP jusqu'au diplôme |
| Réparer une panne (fumée) | PC, machine à café, imprimante | E puis appuyer au bon moment (zone verte) |
| Faire le ménage | Déchets au sol | E (la propreté fait monter la satisfaction) |
| Démarcher une entreprise (« ! ») | Téléphone du bureau (à partir de Rennes) | E puis taper la séquence de touches |

### Améliorations (v0.2)

- **Tablette → Améliorations** : cours plus longs (10 s au départ, 45 s au maximum) et confort
  (plantes, fontaine, chauffage, coin détente, climatisation). La satisfaction démarre à 30 % :
  sans confort, peu de prospects se présentent.
- **Téléphone** : contrat direct, puis paliers OPCO débloqués par la satisfaction (55, 75, 90 %),
  mieux payés mais avec des séquences plus longues (jusqu'à 8 touches). Deux erreurs : contrat perdu.
- **Tablette → Personnel** : un professeur par salle donne les cours à ta place. Si la machine à
  café reste en panne, les profs manifestent devant l'école et les cours sont bloqués.

### Nouveautés v0.3

- **Agent d'entretien** (Tablette → Personnel, après la secrétaire), 3 niveaux : il ramasse et
  répare. Il lui arrive de s'endormir en salle de pause : aller le réveiller.
- **Manifestation étudiante** sous 5 % de satisfaction (plus de cours ni de revenus) ; elle cesse
  à 20 %.
- **Voiture** (après la 2e salle et l'agent) : permis puis véhicule chez le concessionnaire, en
  face de l'école de Nantes. Conduite avec Z Q S D, E pour descendre à l'arrêt.
- **Villes** : rouler au bout de la route (est = ville suivante, ouest = précédente). Sept écoles,
  de plus en plus grandes et mieux payées.
- **Fluidité** : graphismes « performance » par défaut ; Options → graphismes élevés / afficher les
  images par seconde.

### Nouveautés v0.4

- **Prix par ville** : tout coûte moins cher à Nantes et de plus en plus cher en avançant sur la route.
- **Salles** : 6, 9 ou 12 places ; chaque salle suivante rapporte 40 % de plus que la première
  par rang.
- **Personnage** (Tablette → Améliorations) : porter jusqu'à 4 cartons, et maintenir E de moins en
  moins longtemps (lent au début).

### Nouveautés v0.7

- **Combo RUSH** : 4, 9 puis 16 actions enchaînées donnent des revenus x2, x3, x5.
- **Cartes de promotion** : 1 parmi 3 à 4, 10, 18, 28… diplômés, permanentes et cumulables.
- **Prospect doré** : à attraper en quelques secondes (jackpot, pluie d'élèves ou revenus x7).
- **Salle de pause** : clope (vitesse x2 10 s puis nausée 5 s, toutes les minutes) et café
  (vitesse x1,3 20 s, toutes les 2 minutes).
- **BétonBet**, le casino parodique du PC du bureau (à partir de Rennes) : Crash, Mines, Plinko,
  machine à sous, roulette. Argent du jeu seulement ; la maison garde environ 15 %.
- **Fiches « Nouveau ! »** à chaque découverte, relisibles dans la tablette (onglet Aide).

### Nouveautés v0.6

- Plus aucun gain pendant que le jeu est fermé.
- Rond-point d'Armor : voitures plus rapides, qui zigzaguent (plus de couloir sûr entre les voies).
- Post LinkedIn : toutes les 2 min 30.
- Nantes n'a plus de téléphone ; les prix y sont un peu plus bas pour garder le même rythme.

### Nouveautés v0.5

- **Progression plus rapide** : à partir de Rennes les élèves rapportent beaucoup plus (x4, puis
  x10, x22…), et chaque nouvelle salle ajoute +100 %.
- **Bureau du directeur** à partir de Rennes seulement, avec un ordinateur : un post LinkedIn amène
  6 prospects (toutes les 2 min 30).
- **Examen du permis** : 10 questions de code (8 minimum), puis le rond-point d'Armor à traverser
  sans choc ni sortie de route. Le permis n'est payé qu'en cas de réussite.

### Armurerie

- **Au Mille**, en face de l'école dans les sept villes : pistolet, fusil d'assaut et fusil de précision
  (maintenir E au comptoir). Stand de tir derrière la boutique.
- **1** : sortir l'arme (appuyer encore pour la suivante). **2** : les mains. Clic : tirer.
  Clic droit : lunette du fusil de précision.
- Les balles touchent les passants et les cibles. L'arme est rangée dans l'enceinte de l'école.

## Jouer

Lancer `ECOLE-BUSINESS Simulator.exe` (un seul fichier, aucune installation, aucun droit administrateur).
Il fonctionne depuis n'importe quel dossier : Bureau, Documents, clé USB.

### Contrôles

| Action | AZERTY | QWERTY |
|---|---|---|
| Se déplacer | Z Q S D | W A S D |
| Regarder | Souris, ou flèches du clavier, ou clic droit maintenu + glisser | idem |
| Courir | Maj | Shift |
| Sauter | Espace | Space |
| Interagir (appuyer ou maintenir) | E / clic gauche | E / left click |
| Tablette de gestion | Tab | Tab |
| Pause, options | Échap | Esc |
| Menu debug (builds debug uniquement) | F1 | F1 |

Les déplacements suivent la **position** des touches : ZQSD sur un clavier français, WASD sur un
clavier anglais, sans aucun réglage. (La réassignation des touches arrive au jalon 6.)

**Bureau à distance (RustDesk, TeamViewer, RDP…)** : la souris « capturée » des jeux à la première
personne n'y transmet généralement pas de mouvement. Cocher **Options → Souris : mode bureau à
distance** : la vue suit alors le curseur, et continue de tourner tant qu'il touche un bord de la
fenêtre. Les **flèches** fonctionnent toujours en secours.

## Sauvegardes

- 3 emplacements, sauvegarde automatique toutes les 30 secondes et à la fermeture.
- Dossier : `%APPDATA%\ECOLE-BUSINESS Simulator\sauvegardes\` (taper ce chemin dans l'explorateur).
- Chaque emplacement garde une copie de secours (`.bak`) chargée automatiquement si le fichier
  principal est endommagé.
- Options : `%APPDATA%\ECOLE-BUSINESS Simulator\parametres.cfg`.
- Jeu fermé : rien n'est gagné.

## Recompiler

Prérequis : Windows 10/11, PowerShell, connexion Internet (première fois).

```powershell
powershell -ExecutionPolicy Bypass -File dev/installer_outils.ps1   # Godot + templates + Git portables
powershell -ExecutionPolicy Bypass -File dev/tests.ps1              # tests + scénario de jeu (headless)
powershell -ExecutionPolicy Bypass -File dev/exporter.ps1           # -> build/ECOLE-BUSINESS Simulator.exe
```

- Ouvrir l'éditeur : `powershell -ExecutionPolicy Bypass -File dev/lancer.ps1 -Editeur`
- Vérifier un exe exporté : `& "build/ECOLE-BUSINESS Simulator.exe" --headless -- --verification`, puis lire
  `%APPDATA%\ECOLE-BUSINESS Simulator\verification\resultat.txt` (doit contenir `resultat=OK`).
- Simulation d'équilibrage : `& tools/godot/<godot console>.exe --headless --path . -s res://outils/simulation.gd`
  (temps moyen pour atteindre chaque palier : 1er diplômé, secrétaire, salle 2…).

## Modifier le jeu

- **Textes** : `data/textes_fr.gd` (tous les textes du jeu, en un seul endroit).
- **Équilibrage** : `data/equilibrage.gd` (toutes les valeurs chiffrées).
- Consignes de développement : [CLAUDE.md](CLAUDE.md). Conception : [docs/GDD.md](docs/GDD.md).

## Crédits

Voir [CREDITS.md](CREDITS.md).

## Mode en ligne (v0.14)
Le jeu peut se connecter à un serveur (comptes, sauvegarde en ligne) : voir `serveur/LISEZMOI.md`.
Tant qu'aucune adresse de serveur n'est renseignée dans `data/reseau.gd`, le jeu fonctionne en solo avec ses
3 emplacements de sauvegarde. Pour essayer en local : `--serveur=ws://localhost:8787`.
