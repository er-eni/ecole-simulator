class_name Equilibrage
extends RefCounted
## Toutes les valeurs d'équilibrage du jeu. Ne JAMAIS écrire ces valeurs en dur dans le code :
## les ajouter ici et y faire référence (Equilibrage.NOM).
## Ajuster avec la simulation : godot --headless --path . -s res://outils/simulation.gd

# --- Économie de base ---
const ARGENT_DEPART: float = 0.0
## Frais de scolarité encaissés en continu, par élève inscrit et par seconde.
const FRAIS_SCOLARITE_PAR_ELEVE_S: float = 0.4

# --- Prospects (tâche A) ---
const PROSPECT_INTERVALLE_S: float = 11.0
const PROSPECT_FILE_MAX: int = 4
## Un prospect qui attend trop longtemps repart.
const PROSPECT_PATIENCE_S: float = 75.0
## Chaque point de réputation accélère les arrivées de ce pourcentage.
const REPUTATION_EFFET_ARRIVEE: float = 0.02
const ACCUEIL_DUREE_S: float = 1.0

# --- Matériel (tâche B) ---
const POSTE_PRIX_BASE: float = 35.0
const POSTE_PRIX_CROISSANCE: float = 1.08
const LIVRAISON_DELAI_S: float = 8.0
const INSTALLATION_DUREE_S: float = 1.0
const DEBLOCAGE_SALLE_DUREE_S: float = 1.0

# --- Cours et diplômes (tâche C) ---
const XP_DIPLOME: float = 500.0
const XP_PASSIF_S: float = 0.5
const XP_SESSION_S: float = 6.0
## Durée d'un cours selon le niveau d'amélioration (niveau 0 = départ).
const SESSION_DUREES_S: Array[float] = [10.0, 14.0, 18.0, 24.0, 32.0, 45.0]
## Prix pour passer au niveau suivant (index 0 : du niveau 0 au niveau 1).
const SESSION_AMELIORATIONS_PRIX: Array[float] = [60.0, 160.0, 400.0, 900.0, 2000.0]
const SESSION_LANCEMENT_S: float = 2.0
## Temps d'affichage de chaque diapo au tableau pendant un cours.
const DIAPO_DUREE_S: float = 5.0
const PRIME_DIPLOME: float = 40.0
const REPUTATION_PAR_DIPLOME: float = 0.5

# --- Pannes (tâche D) ---
const PANNE_INTERVALLE_S: float = 40.0
const PANNE_MAX: int = 8
## Chaque panne en cours retarde la suivante de cette fraction de l'intervalle.
const PANNE_RALENTISSEMENT: float = 0.5
## Mini-QTE : traversées de la barre par le curseur par seconde et largeur de la zone verte (0..1).
const QTE_VITESSE: float = 1.3
const QTE_LARGEUR_ZONE: float = 0.22
## Après chaque échec, la zone s'élargit (jamais pénible).
const QTE_BONUS_ECHEC: float = 0.08

# --- Ménage et satisfaction (tâche E) ---
const DECHET_INTERVALLE_S: float = 16.0
const DECHET_MAX: int = 8
## Satisfaction d'une école sans aucun équipement de confort (aussi la valeur de départ).
const SATISFACTION_BASE: float = 30.0
## Équipements de confort achetables (dans l'ordre d'affichage). Total des bonus : 70 points.
const CONFORT: Dictionary = {
	"plantes": {"prix": 40.0, "bonus": 6.0},
	"fontaine": {"prix": 120.0, "bonus": 9.0},
	"chauffage": {"prix": 300.0, "bonus": 20.0},
	"canapes": {"prix": 700.0, "bonus": 12.0},
	"clim": {"prix": 2200.0, "bonus": 23.0},
}
## Arrivée des prospects : multiplicateur de MIN (satisfaction 0 %) à MAX (100 %).
const ARRIVEE_MULT_MIN: float = 0.15
const ARRIVEE_MULT_MAX: float = 1.5
const SATISFACTION_PENALITE_DECHET: float = 5.0
const SATISFACTION_PENALITE_PANNE: float = 8.0
const SATISFACTION_BONUS_MENAGE: float = 2.0
## Vitesse à laquelle la satisfaction rejoint sa cible (points par seconde).
const SATISFACTION_VITESSE_S: float = 3.0
## Multiplicateur de revenus : de MIN (0 %) à MAX (100 %).
const SATISFACTION_MULT_MIN: float = 0.6
const SATISFACTION_MULT_MAX: float = 1.25

# --- Démarchage téléphonique (tâche F) ---
const TELEPHONE_RECHARGE_S: float = 45.0
const TELEPHONE_RECHARGE_ECHEC_S: float = 10.0
const TELEPHONE_PRIME_BASE: float = 50.0
const TELEPHONE_PRIME_PAR_DIPLOME: float = 2.0
const TELEPHONE_REPUTATION: float = 2.0
## Paliers de contrats : le premier est ouvert d'office, les OPCO se débloquent (définitivement)
## quand la satisfaction atteint le seuil. « touches » : 8 au maximum.
const CONTRATS: Array[Dictionary] = [
	{"touches": 4, "delai_s": 6.0, "multiplicateur": 1.0, "satisfaction": 0.0},
	{"touches": 5, "delai_s": 7.0, "multiplicateur": 2.0, "satisfaction": 55.0},
	{"touches": 6, "delai_s": 8.0, "multiplicateur": 3.5, "satisfaction": 75.0},
	{"touches": 8, "delai_s": 10.0, "multiplicateur": 6.0, "satisfaction": 90.0},
]
## Nombre d'erreurs tolérées pendant un appel : une de plus et le contrat est perdu.
const TELEPHONE_ERREURS_TOLEREES: int = 1

# --- Personnel ---
## Coût d'embauche et rythme de travail (une action toutes les « intervalle_s » secondes).
const EMPLOYES: Dictionary = {
	"secretaire": {"prix": 500.0, "intervalle_s": 4.0},
}
## Formation du personnel : vitesse de travail par niveau (le niveau 1 est l'embauche) et prix de chaque
## formation (x facteur de la ville). Avec 3 s de gestes à la main, la secrétaire n'est plus un frein à partir du niveau 3.
const EMPLOYES_VITESSES: Array[float] = [1.0, 1.8, 3.2, 5.5, 9.0]
const EMPLOYES_FORMATION_PRIX: Array[float] = [1500.0, 6000.0, 25000.0, 100000.0]

# --- Déplacements : trottinette puis chariot (boutique Roule-Malin, touche « mobilite ») ---
## « prix », facteur de « vitesse » (marche et course) et « cartons » portés en plus par le chariot.
const MOBILITES: Dictionary = {
	"trottinette": {"prix": 2500.0, "vitesse": 1.7, "cartons": 0},
	"chariot": {"prix": 12000.0, "vitesse": 1.2, "cartons": 3},
}
const MOBILITES_ORDRE: Array[String] = ["trottinette", "chariot"]

# --- Aéroport (v0.29) ---
## Les neuf aéronefs : prix, vitesse max (m/s), vitesse de décollage (m/s, 0 = décollage vertical), accélération (en fractions de la
## vitesse max par seconde), agilité (1 = normale), hélicoptère ou non, et leur ordre dans l'aéroport (du moins cher au plus cher).
const AERONEFS: Dictionary = {
	"ulm": {"prix": 180000.0, "vitesse": 22.0, "decollage": 11.0, "accel": 0.14, "agilite": 0.9, "helico": false},
	"avion": {"prix": 650000.0, "vitesse": 38.0, "decollage": 17.0, "accel": 0.13, "agilite": 1.0, "helico": false},
	"helico": {"prix": 1500000.0, "vitesse": 30.0, "decollage": 0.0, "accel": 0.3, "agilite": 1.0, "helico": true},
	# Le second hélicoptère (« voltige ») : assiette entièrement libre, plus puissant, plus rapide, bien plus cher.
	"helico_voltige": {"prix": 25000000.0, "vitesse": 58.0, "decollage": 0.0, "accel": 0.4, "agilite": 1.0, "helico": true, "voltige": true},
	"avion_gros": {"prix": 4500000.0, "vitesse": 48.0, "decollage": 22.0, "accel": 0.11, "agilite": 0.85, "helico": false},
	"jet_petit": {"prix": 14000000.0, "vitesse": 70.0, "decollage": 28.0, "accel": 0.12, "agilite": 1.0, "helico": false},
	"jet_moyen": {"prix": 45000000.0, "vitesse": 85.0, "decollage": 32.0, "accel": 0.11, "agilite": 0.95, "helico": false},
	"jet_gros": {"prix": 140000000.0, "vitesse": 100.0, "decollage": 36.0, "accel": 0.1, "agilite": 0.9, "helico": false},
	"chasseur": {"prix": 600000000.0, "vitesse": 140.0, "decollage": 40.0, "accel": 0.16, "agilite": 1.7, "helico": false},
	"gros_porteur": {"prix": 1500000000.0, "vitesse": 90.0, "decollage": 38.0, "accel": 0.08, "agilite": 0.7, "helico": false},
}
## Ordre des stands (du sud au nord) et de la boutique.
const AERONEFS_ORDRE: Array[String] = ["ulm", "avion", "helico", "helico_voltige", "chasseur", "jet_petit", "avion_gros", "jet_moyen", "jet_gros", "gros_porteur"]
const PARACHUTE_PRIX: float = 25000.0
## Vol : plafond (m) et marge avec le mur d'enceinte (m).
const VOL_PLAFOND: float = 320.0
const VOL_MARGE_BORD: float = 25.0
## Un aéronef qui touche le sol plus vite que ça (m/s, vers le bas) s'écrase : le pilote est assommé.
const VOL_ECRASEMENT_VITESSE: float = 16.0
## Contre un mur, un arbre ou un autre appareil : en dessous de COLLISION_ARRET_M_S (vitesse de rapprochement) l'appareil
## s'arrête simplement contre l'obstacle ; au-dessus, c'est un écrasement (pilote assommé, appareil détruit).
const VOL_COLLISION_VITESSE: float = 9.0
## Une surface dont la normale pointe vers le haut au moins à ce point (composante y) est un sol ou un toit, pas un mur :
## on y roule ou on s'y pose (voir Aeronef._sol), on ne s'y écrase pas de côté.
const VOL_SOL_NORMALE_Y: float = 0.6
## Pilotage façon simulateur : vitesses de tangage et de roulis du manche à fond (rad/s), force du virage incliné,
## ralentissement en montée, retour à plat des ailes (rad/s), vitesse de décrochage volets sortis ; hélicoptère :
## montée ou descente (m/s) et sa mise en route (m/s²).
const VOL_TANGAGE_MAX: float = 0.75
const VOL_ROULIS_MAX: float = 1.5
const VOL_VIRAGE_G: float = 14.0
const VOL_GRAVITE_PENTE: float = 7.0
const VOL_STABILITE_ROULIS: float = 0.08
const VOL_VOLETS_DECROCHAGE: float = 0.82
const HELICO_MONTEE: float = 11.0
const HELICO_ACCEL_VERTICALE: float = 10.0
## Hélicoptère façon Arma : pesanteur, vitesse à laquelle le manche penche l'appareil (rad/s), durée de mise en route du
## rotor, inclinaison maximale du stationnaire automatique et vitesse horizontale au-delà de laquelle on s'écrase en touchant.
const HELICO_GRAVITE: float = 9.8
const HELICO_TANGAGE: float = 0.7
const HELICO_ROULIS: float = 1.1
const HELICO_DEMARRAGE_S: float = 2.5
const HELICO_STATIONNAIRE_INCLINAISON: float = 0.3
const HELICO_ATTERRISSAGE_VMAX: float = 18.0
## Avion : vitesse de lacet au palonnier (rad/s).
const VOL_PALONNIER: float = 0.35
## Deux véhicules qui se heurtent avec au moins cette différence de vitesse (m/s) explosent.
const CHOC_VITESSE: float = 8.0
## Hélicoptère de voltige : vitesses de rotation au manche et au palonnier (rad/s), poussée maximale (en « g ») et ce
## qu'il en reste sur le dos.
const VOLTIGE_TANGAGE: float = 1.8
const VOLTIGE_ROULIS: float = 3.0
const VOLTIGE_LACET: float = 1.8
const VOLTIGE_POUSSEE_MAX: float = 2.4
const VOLTIGE_POUSSEE_DOS: float = 0.35
## Inclinaison permise au stationnaire automatique pour freiner (rad).
const VOLTIGE_STATIONNAIRE_INCLINAISON: float = 0.5
## L'aide des commandes s'efface au bout de ce temps.
const VOL_AIDE_S: float = 20.0
## Véhicules dehors en même temps, par joueur (voiture de l'école comprise). Même valeur que serveur/src/presence.js.
const VEHICULES_SORTIS_MAX: int = 4
# --- Tour de l'hôtel, derrière le casino (en ligne) ---
## Les étages : prix d'un étage libre ; un étage occupé se rachète à son propriétaire pour SURENCHERE fois ce qu'il a
## payé, et lui ne touche rien. Mêmes valeurs que serveur/src/etages.js (un test le vérifie).
const TOUR_ETAGE_PRIX: float = 10000000.0
const TOUR_ETAGE_SURENCHERE: float = 1.2
## Appartements qu'un même joueur peut avoir à la fois.
const TOUR_ETAGES_MAX: int = 3
## Au-delà de cette vitesse (m/s), un appareil casse la tour ; en dessous, elle l'arrête.
const TOUR_CRASH_VITESSE: float = 15.0
## Durée avant reconstruction, et hauteurs entre lesquelles la tour peut casser. Mêmes valeurs que serveur/src/tour.js.
const TOUR_RECONSTRUCTION_S: float = 180.0
const TOUR_CASSURE_MIN: float = 14.0
const TOUR_CASSURE_MAX: float = 34.0
## Chute : au-delà de cette vitesse verticale (m/s) l'atterrissage sans parachute assomme (comme une voiture : voir DonneesReseau.PVP_ASSOMME_S).
## 22 m/s = environ 15 m de chute libre : les toits des maisons restent sans danger.
const CHUTE_DEGATS_VITESSE: float = 22.0
const CHUTE_VITESSE_MAX: float = 60.0
## Parachute ouvert : vitesse de descente (m/s) et hauteur minimale au-dessus du sol pour l'ouvrir (m).
const PARACHUTE_DESCENTE: float = 5.5
const PARACHUTE_HAUTEUR_MIN: float = 5.0

# --- Événements d'école ---
## Portes ouvertes : des élèves guides présentent l'école (leur formation est suspendue), puis les visiteurs deviennent des prospects.
const PO_GUIDES_MAX: int = 3
const PO_DUREE_S: float = 45.0
const PO_RECHARGE_S: float = 240.0
const PO_PROSPECTS_PAR_GUIDE: int = 3
const PO_REPUTATION: float = 4.0
## Salon étudiant : le stand se paie (de quoi couvrir ~SALON_PRIX_S secondes de revenus, avec un minimum) et multiplie les arrivées.
const SALON_PRIX_S: float = 90.0
const SALON_PRIX_MIN: float = 300.0
const SALON_DUREE_S: float = 150.0
const SALON_RECHARGE_S: float = 420.0
const SALON_FACTEUR: float = 3.0
## Inspecteur : visite toutes les INSPECTION_INTERVALLE_S, verdict après INSPECTION_DUREE_S.
## Conforme (satisfaction >= seuil, ni panne ni déchet) : prime de INSPECTION_PRIME_S secondes de revenus + réputation.
## Sinon : amende de INSPECTION_AMENDE_S secondes de revenus (jamais plus que l'argent en caisse).
const INSPECTION_INTERVALLE_S: float = 600.0
const INSPECTION_DUREE_S: float = 40.0
const INSPECTION_SATISFACTION_MIN: float = 55.0
const INSPECTION_PRIME_S: float = 150.0
const INSPECTION_AMENDE_S: float = 45.0
const INSPECTION_REPUTATION: float = 6.0
const INSPECTION_ELEVES_MIN: int = 2

# --- Renaissances (prestige) ---
## Revenus cumulés (€) de la vie en cours pour un 1er point à la 1re renaissance (x2 à la 2e, x3 à la 3e…) ; les
## points suivants suivent une racine cubique, avec un plafond par renaissance.
const RENAISSANCE_SEUIL: float = 2000000.0
const RENAISSANCE_POINTS_MAX: int = 6
## Bonus de revenus par point de renaissance gagné (dépensé ou non).
const RENAISSANCE_BONUS_PAR_POINT: float = 0.02

## Professeurs : un par salle, dans l'ordre ; chaque prof coûte plus cher que le précédent.
const PROF_PRIX_BASE: float = 6000.0
const PROF_PRIX_CROISSANCE: float = 1.6
## Pause entre deux cours donnés par un prof.
const PROF_PAUSE_S: float = 4.0
## Machine à café en panne depuis ce délai : les profs partent manifester.
const GREVE_DELAI_S: float = 8.0
const MANIFESTANTS_NB: int = 7

## Sous ce seuil de satisfaction les étudiants manifestent (ni cours ni frais de scolarité),
## jusqu'à ce qu'elle remonte au seuil de fin.
const GREVE_ELEVES_SEUIL: float = 5.0
const GREVE_ELEVES_FIN: float = 20.0

## Agent d'entretien, niveaux 1 à 3 : prix, durée d'une tâche, délai moyen avant sa sieste.
const AGENT_PRIX: Array[float] = [900.0, 2500.0, 6000.0]
const AGENT_DUREES_TACHE_S: Array[float] = [12.0, 8.0, 5.0]
const AGENT_DELAIS_SIESTE_S: Array[float] = [70.0, 130.0, 220.0]
## À partir de ce niveau, il va chercher les cartons livrés et installe les postes.
const AGENT_NIVEAU_INSTALLATION: int = 3
const AGENT_INSTALLATION_S: float = 8.0

## Chaque salle rapporte ce supplément de plus que la précédente (frais et primes de diplôme).
const SALLE_RENTABILITE_PAR_RANG: float = 1.0

# --- Améliorations du personnage ---
## Cartons portés à la fois selon le niveau, et prix pour passer au niveau suivant.
const CARTONS_CAPACITES: Array[int] = [1, 2, 3, 4]
const CARTONS_PRIX: Array[float] = [120.0, 700.0, 3500.0]
## Durée des actions « maintenir E » : multiplicateur selon le niveau (lent au début).
const MAINTIEN_FACTEURS: Array[float] = [1.8, 1.4, 1.0, 0.75, 0.5]
const MAINTIEN_PRIX: Array[float] = [80.0, 300.0, 1200.0, 5000.0]
## Abonnement « Amazon Prime » (un seul niveau, gardé à la renaissance) : les commandes arrivent PRIME_VITESSE fois plus vite.
const PRIME_PRIX: Array[float] = [3000.0]
const PRIME_VITESSE: float = 2.0

# --- Pêche (lac débloqué par la renaissance) ---
## Prix de la canne à la cabane, puis de chacune de ses améliorations.
const PECHE_CANNE_PRIX: float = 4000000.0
const PECHE_AMELIORATIONS_PRIX: Array[float] = [2000000.0, 5000000.0, 12000000.0, 30000000.0, 75000000.0]
## Poids du tirage par rareté avec la canne de base, puis ce que chaque amélioration ajoute.
const PECHE_POIDS: Dictionary = {"commun": 70.0, "peu_commun": 22.0, "rare": 7.0, "legendaire": 1.0}
const PECHE_POIDS_PAR_NIVEAU: Dictionary = {"commun": 0.0, "peu_commun": 2.0, "rare": 2.0, "legendaire": 1.5}
## Poissons visibles dans le lac, et délai avant qu'un autre arrive après une prise.
const PECHE_OMBRES: int = 4
const PECHE_RETOUR_S: float = 4.0
## Un poisson voit le bouchon à cette distance ; sinon, au bout de PECHE_PATIENCE_S, le plus proche vient quand même.
const PECHE_VUE_M: float = 4.0
const PECHE_PATIENCE_S: float = 2.5
## Petits coups avant de mordre (de 0 à ce nombre), écart entre deux coups, puis temps pour ferrer.
const PECHE_COUPS_MAX: int = 4
const PECHE_COUP_MIN_S: float = 0.6
const PECHE_COUP_MAX_S: float = 1.3
const PECHE_FERRAGE_S: float = 1.1
## Distance maximale d'un lancer.
const PECHE_PORTEE_M: float = 14.0
## Rayon du lac derrière l'école.
const PECHE_LAC_RAYON_M: float = 9.0
# --- Post LinkedIn (ordinateur du bureau, à partir de la 2e ville) ---
const LINKEDIN_PROSPECTS: int = 6
const LINKEDIN_RECHARGE_S: float = 150.0

# --- Examen du permis ---
const QUIZ_NB_QUESTIONS: int = 10
const QUIZ_NOTE_MINIMALE: int = 8
## Rond-point d'Armor : rayons de l'îlot et du bord extérieur, voies [rayon, vitesse (m/s), voitures].
const RONDPOINT_RAYON_ILOT: float = 16.8
const RONDPOINT_RAYON_BORD: float = 30.8
## La première et la dernière voie rasent les bords : impossible de contourner la circulation.
const RONDPOINT_VOIES: Array = [[18.7, 20.0, 3], [24.0, 24.0, 3], [29.4, 28.0, 4]]
## Écart (m) et rythme (rad/s) du zigzag : sans lui, rouler entre deux voies est sans danger.
const RONDPOINT_ZIGZAG_M: float = 0.9
const RONDPOINT_ZIGZAG_RYTHME: float = 2.6
const RONDPOINT_VITESSE_JOUEUR: float = 16.0
const RONDPOINT_ACCELERATION: float = 12.0

# --- Voiture ---
const PERMIS_PRIX: float = 1500.0
## Du tacot au bolide : prix, vitesse maximale (m/s), modèle 3D, fumée (particules).
const VOITURES: Dictionary = {
	"tacot": {"prix": 1200.0, "vitesse": 9.0, "modele": "sedan", "fumee": 26},
	"occasion": {"prix": 4500.0, "vitesse": 13.0, "modele": "van", "fumee": 10},
	"berline": {"prix": 18000.0, "vitesse": 19.0, "modele": "suv-luxury", "fumee": 0},
	"ferrari": {"prix": 90000.0, "vitesse": 30.0, "modele": "sedan-sports", "fumee": 0},
	# Vendues au salon de l'auto de Lyon
	"taxi": {"prix": 40000.0, "vitesse": 18.0, "modele": "taxi", "fumee": 0, "salon": true},
	"kart": {"prix": 60000.0, "vitesse": 22.0, "modele": "kart-oobi", "fumee": 0, "salon": true},
	"tracteur": {"prix": 75000.0, "vitesse": 8.0, "modele": "tractor", "fumee": 6, "salon": true},
	"poubelle": {"prix": 95000.0, "vitesse": 12.0, "modele": "garbage-truck", "fumee": 8, "salon": true},
	"ambulance": {"prix": 130000.0, "vitesse": 21.0, "modele": "ambulance", "fumee": 0, "salon": true},
	"police": {"prix": 180000.0, "vitesse": 27.0, "modele": "police", "fumee": 0, "salon": true},
	"pompiers": {"prix": 320000.0, "vitesse": 19.0, "modele": "firetruck", "fumee": 0, "salon": true},
	"course": {"prix": 600000.0, "vitesse": 36.0, "modele": "race", "fumee": 0, "salon": true},
	"futur": {"prix": 1500000.0, "vitesse": 42.0, "modele": "race-future", "fumee": 0, "salon": true},
}
const VOITURE_ACCELERATION: float = 8.0
const VOITURE_FREINAGE: float = 16.0
const VOITURE_BRAQUAGE_DEG_S: float = 90.0
## Abscisse de la route au-delà de laquelle on change de ville.
const ROUTE_LIMITE_X: float = 62.0

# --- Montée de niveau d'école (en ligne) ---
## Prix de l'école d'arrivée. Il vaut ~10 minutes du revenu plein de l'école quittée, pour qu'une ville
## prenne un temps comparable (10-15 min) quelle que soit sa taille : avant, la fin de partie s'emballait.
const MONTEE_PRIX: Dictionary = {
	"rennes": 8000.0, "niort": 65000.0, "quimper": 290000.0,
	"bordeaux": 1000000.0, "lyon": 3000000.0, "paris": 8000000.0,
}

# --- Course à plusieurs sur le circuit (en ligne) ---
## Prime des trois premiers (x3, x2, x1) : « secondes » de revenus, avec un minimum.
## Pas de prime à moins de 3 pilotes (sinon deux comptes se la passeraient).
const COURSE_PRIME_S: float = 60.0
const COURSE_PRIME_MINI: float = 150.0
const COURSE_PILOTES_PRIME_MINI: int = 3

# --- Sauvegarde ---
const AUTOSAVE_INTERVALLE_S: float = 30.0

# --- Joueur (sensations de contrôle) ---
const JOUEUR_VITESSE_MARCHE: float = 4.5
const JOUEUR_VITESSE_COURSE: float = 7.5
const JOUEUR_ACCELERATION: float = 12.0
const JOUEUR_SAUT: float = 4.5
const JOUEUR_PORTEE_INTERACTION: float = 3.0
## Vitesse de rotation de la vue aux flèches (degrés par seconde, multipliée par la sensibilité).
const JOUEUR_ROTATION_CLAVIER_DEG_S: float = 120.0
## Souris « bureau à distance » : largeur de la marge (fraction de la fenêtre) où la vue tourne
## toute seule, et vitesse maximale au ras du bord (degrés par seconde).
const JOUEUR_BORD_SOURIS_PCT: float = 0.08
const JOUEUR_ROTATION_BORD_DEG_S: float = 140.0

# --- Personnages ---
const PNJ_VITESSE_MARCHE: float = 2.2
const PNJ_VITESSE_COURSE: float = 4.5
## Niveaux de détail des personnages (élèves, PNJ, joueurs) selon la distance à la caméra, en mètres :
## au-delà de LOD_OMBRE_M plus d'ombre portée, au-delà de LOD_ANIMATION_M plus d'animation,
## au-delà de LOD_MASQUE_M le personnage n'est plus dessiné. Recalculé toutes les LOD_INTERVALLE_S secondes.
const PNJ_LOD_OMBRE_M: float = 9.0
const PNJ_LOD_ANIMATION_M: float = 28.0
const PNJ_LOD_MASQUE_M: float = 60.0
const PNJ_LOD_INTERVALLE_S: float = 0.25
## Les personnages hors du champ de la caméra ne sont pas animés (l'animation des squelettes est ce qui coûte le plus
## avec beaucoup d'élèves). Visibles, ils sont animés toutes les PNJ_ANIM_PAS_*_S secondes seulement (proche, puis moyen).
const PNJ_ANIM_PAS_PROCHE_S: float = 0.04
const PNJ_ANIM_PAS_MOYEN_S: float = 0.11

# --- Qualité automatique et fluidité (v0.34) ---
## Images par seconde mesurées sur QUALITE_ECHANTILLON_S secondes : en dessous de BAS on baisse d'un niveau de qualité,
## au-dessus de HAUT, et après QUALITE_ATTENTE_REMONTEE_S secondes stables, on en remonte un. Un niveau qui ne tient pas
## double l'attente suivante (jusqu'à QUALITE_ATTENTE_MAX_S).
const QUALITE_IPS_BAS: float = 38.0
const QUALITE_IPS_HAUT: float = 56.0
const QUALITE_ECHANTILLON_S: float = 3.0
const QUALITE_ATTENTE_REMONTEE_S: float = 25.0
const QUALITE_ATTENTE_MAX_S: float = 200.0
## Par niveau (0 pleine qualité … 3 minimale) : échelle du rendu 3D, portée des ombres (part de la portée normale, 0 = aucune
## ombre) et part des distances de détail des personnages.
const QUALITE_ECHELLE_3D: Array[float] = [1.0, 0.85, 0.72, 0.6]
const QUALITE_PORTEE_OMBRES: Array[float] = [1.0, 0.7, 0.45, 0.0]
const QUALITE_FACTEUR_LOD: Array[float] = [1.0, 0.8, 0.6, 0.45]
## Météo : un temps pour tous les joueurs (tiré de l'heure UTC, sans serveur) change toutes les METEO_BLOC_S secondes, avec un
## fondu sur les METEO_FONDU part dernières secondes du bloc. Le vent (m/s) pousse les aéronefs en l'air (VENT_PRISE : part
## de la vitesse du vent subie à pleine altitude) et les parachutistes (PARACHUTE_VENT : part subie).
const METEO_BLOC_S: float = 600.0
const METEO_FONDU: float = 0.25
const VENT_PRISE: float = 0.35
const VENT_PRISE_ALTITUDE_M: float = 40.0
const PARACHUTE_VENT: float = 0.55

# --- Précision au parachute (v0.34) ---
## Anneaux de la cible (rayons en m) et part de la prime maximale pour chacun ; au-delà du dernier : rien.
const PRECISION_ANNEAUX: Array[float] = [2.5, 8.0, 20.0, 40.0]
const PRECISION_PARTS: Array[float] = [1.0, 0.6, 0.3, 0.1]
const PRECISION_PRIME_MAX: float = 20000.0
## Entre deux primes, au moins ce temps (s) : on ne gagne pas en sautant dans le vide à répétition.
const PRECISION_ATTENTE_S: float = 45.0

# --- Fret aérien (v0.34) ---
## Caisses emportées par appareil (0 = pas de soute) et prime par mètre et par caisse (avion lent, gros porteur : très rentable).
const FRET_CAISSES: Dictionary = {"ulm": 1, "avion": 2, "helico": 3, "helico_voltige": 2, "avion_gros": 8, "jet_petit": 2, "jet_moyen": 4,
	"jet_gros": 8, "chasseur": 0, "gros_porteur": 30}
const FRET_TARIF_M: Dictionary = {"ulm": 14.0, "avion": 24.0, "helico": 40.0, "helico_voltige": 90.0, "avion_gros": 90.0, "jet_petit": 150.0,
	"jet_moyen": 280.0, "jet_gros": 650.0, "chasseur": 0.0, "gros_porteur": 2400.0}
## Rayon (m) du cercle d'une balise de livraison et vitesse (m/s) au-dessous de laquelle on est « posé ».
const FRET_RAYON_M: float = 18.0
const FRET_VITESSE_POSE: float = 4.0

# --- Course aérienne (v0.34) ---
## Rayon (m) des portes, temps maximal d'un tour (s) et temps en dessous duquel un tour n'est pas crédible (le serveur le vérifie aussi).
const COURSE_CIEL_RAYON_M: float = 20.0
const COURSE_CIEL_TEMPS_MAX_S: float = 300.0
## Une école visitée se construit par morceaux de ce temps (ms) par image, au lieu d'un seul bloc qui fige le jeu.
const VISITE_BUDGET_MS: float = 3.5
## Pièces de décor fusionnées à chaque petit pas de la construction d'une école visitée.
const FUSION_PIECES_PAR_PAS: int = 40
## Au-delà de cette vitesse (m/s), on ne construit pas l'école d'un voisin : on ne ferait que la traverser.
const VISITE_VITESSE_MAX: float = 14.0
## Les petits décors (moins de DECOR_PETIT_M de côté) ne sont plus dessinés au-delà de DECOR_PORTEE_M.
const DECOR_PETIT_M: float = 3.5
const DECOR_PORTEE_M: float = 160.0

# --- Combo « Rush » : actions du joueur enchaînées ---
## Temps pour enchaîner l'action suivante.
const RUSH_FENETRE_S: float = 7.0
## Nombre d'actions enchaînées pour atteindre chaque palier, et revenus correspondants.
const RUSH_SEUILS: Array[int] = [4, 9, 16]
const RUSH_MULTIPLICATEURS: Array[float] = [2.0, 3.0, 5.0]

# --- Cartes de promotion ---
const CARTES_PREMIER_SEUIL: int = 4
const CARTES_CROISSANCE: int = 2
## Chance relative d'une carte commune, rare, légendaire.
const CARTES_POIDS_RARETE: Array[float] = [10.0, 4.0, 1.0]

# --- Prospect doré ---
const DORE_INTERVALLE_S: float = 100.0
const DORE_DUREE_S: float = 14.0
const DORE_DIPLOMES_REQUIS: int = 8
## Jackpot : au moins ce montant, ou tant de secondes de revenus (le plus élevé des deux).
const DORE_JACKPOT_MIN: float = 80.0
const DORE_JACKPOT_S: float = 60.0
const DORE_PLUIE: int = 6
const DORE_FOLIE_S: float = 30.0
const DORE_FOLIE_FACTEUR: float = 7.0

# --- Pauses : clope et café ---
const PAUSES_DIPLOMES_REQUIS: int = 3
const CLOPE_DUREE_S: float = 10.0
const CLOPE_VITESSE: float = 2.0
const CLOPE_RECHARGE_S: float = 60.0
const NAUSEE_DUREE_S: float = 5.0
const NAUSEE_VITESSE: float = 0.55
const CAFE_DUREE_S: float = 20.0
const CAFE_VITESSE: float = 1.3
const CAFE_RECHARGE_S: float = 120.0

# --- Casino parodique (argent du jeu) ---
## Part des mises rendue en moyenne : la maison garde le reste.
const CASINO_RETOUR: float = 0.85
const CASINO_BONUS: float = 100.0
## Durée du lancer de la roulette (la roue tourne, la bille ralentit puis se pose).
const CASINO_ROULETTE_DUREE_S: float = 4.5
## Les Mines sont plus dures que le reste : moins rendu, et gain plafonné.
const CASINO_MINES_RETOUR: float = 0.7
const CASINO_MINES_MAX: float = 20.0
const CASINO_CRASH_MAX: float = 100.0
const CASINO_CRASH_VITESSE: float = 0.22
## Poids des cases du Plinko (mis à l'échelle pour respecter CASINO_RETOUR).
const PLINKO_POIDS: Array[float] = [25.0, 8.0, 3.0, 1.2, 0.5, 0.2, 0.5, 1.2, 3.0, 8.0, 25.0]
## Machine à sous : fréquence de chaque symbole, gain de trois identiques, gain de la paire.
const SOUS_FREQUENCES: Array[float] = [8.0, 6.0, 5.0, 3.0, 2.0, 1.0]
const SOUS_GAINS: Array[float] = [5.0, 8.0, 12.0, 25.0, 60.0, 200.0]
const SOUS_PAIRE: float = 1.5

# --- Boulangerie « Maison Beurre-Salé » ---
## Prix = « secondes » de revenus, avec un minimum multiplié par le facteur de la ville.
const PATISSERIES: Dictionary = {
	"flan": {"secondes": 20.0, "mini": 20.0, "stock": 4},
	"eclair": {"secondes": 40.0, "mini": 40.0, "stock": 3},
	"kouign": {"secondes": 90.0, "mini": 150.0, "stock": 1},
	"cookie": {"secondes": 120.0, "mini": 200.0, "stock": 2},
	"boite": {"secondes": 80.0, "mini": 120.0, "stock": 2},
}
const FOURNEE_INTERVALLE_S: float = 180.0
const FLAN_DUREE_S: float = 120.0
const FLAN_SATISFACTION: float = 25.0
## Le flan passe très mal : nausée immédiate.
const FLAN_NAUSEE_S: float = 3.0
const ECLAIR_DUREE_S: float = 45.0
const ECLAIR_VITESSE: float = 1.4
const ECLAIR_MAINTIEN: float = 0.6
const COOKIE_DUREE_S: float = 90.0
const COOKIE_REVENUS: float = 3.0
## Calme garanti des profs après une boîte de gâteaux.
const BOITE_CALME_S: float = 180.0
## Crise de foie au-delà de ce nombre de gâteaux ; un gâteau se digère en DIGESTION_S.
const FOIE_MAX: float = 3.0
const DIGESTION_S: float = 60.0
const FOIE_NAUSEE_S: float = 8.0

# --- Kévin et sa start-up ---
const KEVIN_MISE_MINI: float = 1000.0
## « Frais de dossier » prélevés dès la signature.
const KEVIN_FRAIS: float = 0.15
const KEVIN_RYTHME_S: float = 1.6
## Au-delà, ou sous ce reste de la mise, c'est la faillite.
const KEVIN_TOURS_MAX: int = 14
const KEVIN_FAILLITE: float = 0.08
## [probabilité, multiplicateur de la somme, nombre de textes] : moyenne inférieure à 1.
const KEVIN_EVENEMENTS: Dictionary = {
	"depense": [0.47, 0.88, 5],
	"gouffre": [0.37, 0.65, 4],
	"nouvelle": [0.11, 1.3, 3],
	"journal": [0.047, 2.0, 2],
	"rachat": [0.003, 20.0, 1],
}

# --- Pétanque contre Marius ---
const PETANQUE_POINTS: int = 7
const PETANQUE_BOULES: int = 3
const PETANQUE_DEMI_LARGEUR: float = 3.0
const PETANQUE_LONGUEUR: float = 13.0
## Ralentissement d'une boule qui roule (m/s²).
const PETANQUE_FROTTEMENT: float = 2.5
const PETANQUE_PORTEE_MIN: float = 2.0
const PETANQUE_PORTEE_MAX: float = 12.0
## En pointant, la boule vole sur cette part de la distance puis roule.
const PETANQUE_PART_VOL: float = 0.55
## En tirant, elle arrive à cette vitesse.
const PETANQUE_VITESSE_TIR: float = 6.0
## Imprécision de Marius (radians, puissance), et chance d'avoir « le soleil dans l'œil ».
const MARIUS_ECART_ANGLE: float = 0.035
const MARIUS_ECART_PUISSANCE: float = 0.04
const MARIUS_SOLEIL: float = 0.1
## Gain d'une victoire pour l'honneur et enjeu d'une partie d'argent, en secondes de revenus.
const PETANQUE_PRIME_S: float = 30.0
const PETANQUE_ENJEU_S: float = 120.0
const PETANQUE_PRIME_MINI: float = 100.0
# --- Passants de la rue ---
const PASSANTS_NOMBRE: int = 7
## Vitesse minimale (m/s) de la voiture pour renverser, et demi-emprise de la voiture.
const ECRASE_VITESSE_MIN: float = 3.0
const ECRASE_DEMI_LONGUEUR: float = 2.2
const ECRASE_DEMI_LARGEUR: float = 1.25
## Le corps et la flaque disparaissent après ce délai.
const ECRASE_DUREE_S: float = 90.0
# --- Burger Bazar ---
const BURGER_DUREE_S: float = 45.0
const BURGER_PENALITE_S: float = 2.0
const BURGER_RECHARGE_S: float = 120.0
const MENU_PAR_BURGER_S: float = 15.0
const MENU_MAX_S: float = 120.0
const MENU_REVENUS: float = 1.5
## Les cacahuètes offertes finissent par terre dans l'école.
const CACAHUETES_MAX: int = 3

# --- Basket ---
const BASKET_DUREE_S: float = 45.0
## Distance maximale entre le tir et le centre du panier ; tremblement du cercle à 4,5 m.
const BASKET_TOLERANCE_M: float = 0.28
const BASKET_TREMBLE_M: float = 0.42
const BASKET_TREMBLE_FEU: float = 0.4
const BASKET_TROIS_POINTS_M: float = 6.0
const BASKET_SERIE_FEU: int = 3
const BASKET_PRIME_S: float = 1.0
const BASKET_PRIME_MINI: float = 5.0

# --- Armurerie ---
## cadence : secondes entre deux balles ; auto : tire tant que le clic reste enfoncé ;
## dispersion en radians ; zoom : champ de vision au clic droit (0 = pas de lunette).
const ARMES: Dictionary = {
	"pistolet": {"prix": 600.0, "cadence": 0.3, "auto": false, "portee": 45.0, "dispersion": 0.012, "zoom": 0.0},
	"assaut": {"prix": 4000.0, "cadence": 0.11, "auto": true, "portee": 80.0, "dispersion": 0.025, "zoom": 0.0},
	"sniper": {"prix": 9000.0, "cadence": 1.2, "auto": false, "portee": 200.0, "dispersion": 0.03, "zoom": 18.0},
}
## Rayon d'un passant pour les balles.
const TIR_RAYON_PNJ: float = 0.35
## Solo : l'enceinte de l'école (bâtiment et parvis) est au nord de cette ligne (z), ni arme en main, ni balle qui y entre.
## En ligne, c'est tout ce qui est à l'extérieur de la route circulaire (les parcelles d'école) : voir Balistique.
const TIR_Z_ECOLE: float = 9.0
const TIR_RAYON_CIBLE_M: float = 0.6

# --- Maisons du centre (en ligne) ---
## Prix d'une parcelle de maison (une seule par joueur).
const MAISON_PARCELLE_PRIX: float = 300000.0
## Dans l'ordre de DonneesMaisons.IDS : prix de chaque maison (de 400 k€ à 5 Md€)…
const MAISONS_PRIX: Array[float] = [400000.0, 1200000.0, 3500000.0, 10000000.0, 28000000.0, 80000000.0,
	220000000.0, 650000000.0, 1800000000.0, 5000000000.0]
## … et durée de son chantier, en secondes (10 minutes pour la première, 2 heures pour la dernière).
## Mêmes valeurs que DUREES_S dans serveur/src/maisons.js (un test le vérifie).
const MAISONS_DUREE_S: Array[float] = [600.0, 800.0, 1000.0, 1400.0, 1800.0, 2400.0, 3100.0, 4100.0, 5400.0, 7200.0]

# --- Salon de l'auto ---
## Bonus de revenus par voiture possédée.
const BONUS_PAR_VOITURE: float = 0.02

# --- Téléphone [A] : messages et contrats entre joueurs (v0.31) ---
## Types de contrat dans l'ordre d'affichage, et leur prix (payé par celui qui appelle, remboursé si le serveur refuse).
const TELEPHONE_ORDRE: Array[String] = ["blocus", "tueur", "pizza", "controleur", "paparazzi", "depanneur"]
const TELEPHONE_PRIX: Dictionary = {
	"blocus": 8000.0, "tueur": 60000.0, "pizza": 1500.0, "controleur": 12000.0, "paparazzi": 25000.0, "depanneur": 5000.0,
}
## Appeler la brigade anti-émeute pour lever un blocus chez soi.
const BRIGADE_PRIX: float = 2000.0
## Blocus : nombre de bloqueurs, part des arrivées d'élèves qui subsiste tant qu'il dure, durée maximale (s).
const BLOCUS_BLOQUEURS: int = 9
const BLOCUS_FACTEUR: float = 0.5
const BLOCUS_DUREE_MAX_S: float = 240.0
## Tueurs à gages : voitures, tireurs par voiture, balles à recevoir avant d'être assommé, vie d'un tireur (tirs), durée, protection après un réveil.
const TUEURS_VOITURES: int = 2
const TUEURS_PAR_VOITURE: int = 2
const TUEUR_VIE: int = 2
const TUEUR_CADENCE_S: float = 1.3
const TUEUR_PRECISION: float = 0.22
const TUEUR_DUREE_S: float = 75.0
const TUEUR_GRACE_S: float = 10.0
const TUEUR_PRIME: float = 4000.0
## Pizzas : livreur qui attend (s), prix à payer, part des arrivées qui subsiste tant que la pile bloque l'entrée.
const PIZZA_ATTENTE_S: float = 60.0
const PIZZA_A_PAYER: float = 800.0
const PIZZA_FACTEUR: float = 0.8
## Faux contrôleur : durée avant qu'il s'en aille, amende s'il part sans avoir été satisfait, pot-de-vin, amende d'une mauvaise réponse.
const CONTROLEUR_DUREE_S: float = 80.0
const CONTROLEUR_AMENDE: float = 2000.0
const CONTROLEUR_POT_DE_VIN: float = 4000.0
const CONTROLEUR_MAUVAISE_REPONSE: float = 500.0
## Hélicoptère de paparazzi : durée, tirs pour l'abattre, prime de la caméra récupérée.
const PAPARAZZI_DUREE_S: float = 90.0
const PAPARAZZI_VIE: int = 12
const PAPARAZZI_PRIME: float = 3000.0
## Dépanneur : temps pour venir, durée de la fourrière, prix pour récupérer tout de suite.
const DEPANNEUR_ARRIVEE_S: float = 14.0
const DEPANNEUR_FOURRIERE_S: float = 40.0
const DEPANNEUR_RACHAT: float = 600.0
