extends Node
## État de la partie en cours : portefeuille, écoles (modèles logiques), statistiques.
## Données pures et sérialisables (aucun affichage ici).

signal argent_change(argent: float, delta: float)
## Émis quand les modèles d'école sont recréés (nouvelle partie, chargement).
signal partie_reinitialisee

## Une partie est-elle lancée (en jeu) ?
var partie_en_cours: bool = false
## Emplacement de sauvegarde actif (1 à 3). 0 = partie temporaire, jamais sauvegardée.
var emplacement: int = 0

var portefeuille: Portefeuille
var temps_jeu_s: float = 0.0
var ecole_actuelle: String = "nantes"
var statistiques: Dictionary = {}
## id école -> ModeleEcole
var ecoles: Dictionary = {}
var arsenal: Arsenal
var garage: Garage
var profil: ProfilJoueur
var cartes: Cartes
var rush: Rush
var pauses: Pauses
var casino: Casino
var aides: Aides
var boulangerie: Boulangerie
var startup: Startup
var fast_food: FastFood
var renaissance: Renaissance
var mobilite: Mobilite
var peche: Peche
var aviation: Aviation
## J'ai un appartement dans la tour derrière le casino (voir TourHotel).
var appartement: bool = false
## Téléphone : messages de la session (pas sauvegardés).
var telephone: TelephoneJeu
var perso: Personnalisation
## Vrai quand on arrive dans une ville au volant (non sauvegardé). -1 ou 1 : sens de la route.
var arrivee_en_voiture: int = 0

## « bak » si la partie a été restaurée depuis la copie de secours.
var source_chargement: String = ""

var argent: float:
	get:
		return portefeuille.argent
	set(valeur):
		portefeuille.argent = valeur

var argent_total_gagne: float:
	get:
		return portefeuille.total_gagne


func _ready() -> void:
	reinitialiser()


func _process(delta: float) -> void:
	if partie_en_cours:
		temps_jeu_s += delta
		rush.avancer(delta)
		pauses.avancer(delta)
		boulangerie.avancer(delta)
		fast_food.avancer(delta)


## Remet l'état d'une nouvelle partie.
func reinitialiser() -> void:
	portefeuille = Portefeuille.new()
	portefeuille.argent = Equilibrage.ARGENT_DEPART
	portefeuille.change.connect(func(a: float, d: float) -> void: argent_change.emit(a, d))
	temps_jeu_s = 0.0
	ecole_actuelle = "nantes"
	statistiques = {}
	garage = Garage.new(portefeuille, statistiques)
	arsenal = Arsenal.new(portefeuille)
	profil = ProfilJoueur.new(portefeuille, statistiques)
	cartes = Cartes.new(statistiques)
	rush = Rush.new(statistiques, cartes)
	pauses = Pauses.new(statistiques, cartes)
	casino = Casino.new(portefeuille, statistiques)
	aides = Aides.new()
	boulangerie = Boulangerie.new(portefeuille, statistiques, cartes, pauses)
	startup = Startup.new(portefeuille, statistiques)
	fast_food = FastFood.new()
	renaissance = Renaissance.new()
	mobilite = Mobilite.new(portefeuille)
	peche = Peche.new(portefeuille)
	aviation = Aviation.new(portefeuille)
	telephone = TelephoneJeu.new(portefeuille)
	perso = Personnalisation.new(portefeuille)
	appartement = false
	arrivee_en_voiture = 0
	ecoles = {}
	for id_ecole: String in DonneesEcoles.ORDRE:
		var m := ModeleEcole.new(id_ecole, portefeuille, statistiques)
		m.cartes = cartes
		m.rush = rush
		m.boulangerie = boulangerie
		m.profil = profil
		m.renaissance = renaissance
		ecoles[id_ecole] = m
	source_chargement = ""
	partie_reinitialisee.emit()


## École où se trouve le joueur.
func ecole() -> ModeleEcole:
	return ecoles.get(ecole_actuelle, ecoles.values()[0])


## Applique un ordre de l'administrateur (déjà nettoyé par Protocole.lire_ordre).
## Renvoie "argent" ou "ecole" (la scène doit alors être rechargée), ou "" si rien n'a changé.
func appliquer_ordre(ordre: Dictionary) -> String:
	match str(ordre.get("type", "")):
		"argent":
			var montant := float(ordre.get("montant", 0.0))
			if montant >= 0.0:
				ajouter_argent(montant)
			else:
				portefeuille.argent = maxf(portefeuille.argent + montant, 0.0)
				argent_change.emit(portefeuille.argent, montant)
			return "argent"
		"ecole":
			var id_ecole := str(ordre.get("ecole", ""))
			if ecoles.has(id_ecole) and id_ecole != ecole_actuelle:
				ecole_actuelle = id_ecole
				arrivee_en_voiture = 0
				return "ecole"
	return ""


## Passe à l'école du niveau suivant si la conseillère l'a proposée et que le joueur peut payer.
## Renvoie l'id de la nouvelle école, ou "" si rien n'a changé. La scène de jeu doit ensuite être rechargée.
func monter_de_niveau() -> String:
	var suivante := MonteeNiveau.acheter(ecole(), portefeuille)
	if suivante == "":
		return ""
	ecole_actuelle = suivante
	arrivee_en_voiture = 0
	incrementer_stat("villes_visitees")
	return suivante


## Points que rapporterait une renaissance maintenant.
func points_renaissance() -> int:
	return Renaissance.points_pour(portefeuille.total_gagne, renaissance.nombre)


## Renaissance : on repart de zéro mais on garde les cartes, le garage, l'armurerie, le profil, le casino, les aides,
## les statistiques et les points. Renvoie les points gagnés (0 = pas assez de revenus). Recharger ensuite la scène.
func renaitre() -> int:
	var gain := renaissance.renaitre(portefeuille.total_gagne)
	if gain <= 0:
		return 0
	var ancien := vers_dictionnaire()
	var garde := {"statistiques": ancien["statistiques"]}
	for cle: String in ["cartes", "garage", "arsenal", "profil", "casino", "aides", "renaissance", "mobilite", "perso", "peche", "aviation", "appartement"]:
		garde[cle] = ancien[cle]
	# Les menus et les agrandissements se redécouvrent petit à petit, comme au début.
	Deblocages.nouvelle_vie(garde["statistiques"])
	depuis_dictionnaire(garde)
	portefeuille.argent = Equilibrage.ARGENT_DEPART + renaissance.argent_depart()
	var depart := ecoles["nantes"] as ModeleEcole
	if renaissance.secretaire_offerte():
		depart.employes["secretaire"] = {"niveau": 1, "minuteur": 1.0}
	var offerts := renaissance.postes_offerts()
	for i in depart.nb_postes_total():
		if offerts > 0 and not depart.postes_installes[i]:
			depart.postes_installes[i] = true
			offerts -= 1
	incrementer_stat("renaissances")
	argent_change.emit(portefeuille.argent, 0.0)
	return gain


## Démarre une partie non sauvegardée (lancement direct d'une scène, captures, tests).
func demarrer_partie_temporaire() -> void:
	reinitialiser()
	emplacement = 0
	partie_en_cours = true


func ajouter_argent(montant: float) -> void:
	portefeuille.ajouter(montant)


## Un appartement dans la tour, une fois pour toutes (gardé à la renaissance).
func acheter_appartement() -> bool:
	if appartement or not portefeuille.depenser(Equilibrage.APPART_PRIX):
		return false
	appartement = true
	return true


## Dépense si possible. Renvoie false si l'argent est insuffisant.
func depenser(montant: float) -> bool:
	return portefeuille.depenser(montant)


func incrementer_stat(cle: String, valeur: float = 1.0) -> void:
	statistiques[cle] = float(statistiques.get(cle, 0.0)) + valeur


func vers_dictionnaire() -> Dictionary:
	var donnees_ecoles := {}
	for id_ecole: String in ecoles:
		donnees_ecoles[id_ecole] = (ecoles[id_ecole] as ModeleEcole).vers_dictionnaire()
	return {
		"argent": portefeuille.argent,
		"argent_total_gagne": portefeuille.total_gagne,
		"temps_jeu_s": temps_jeu_s,
		"ecole_actuelle": ecole_actuelle,
		"statistiques": statistiques.duplicate(true),
		"ecoles": donnees_ecoles,
		"garage": garage.vers_dictionnaire(),
		"arsenal": arsenal.vers_dictionnaire(),
		"profil": profil.vers_dictionnaire(),
		"cartes": cartes.vers_dictionnaire(),
		"pauses": pauses.vers_dictionnaire(),
		"casino": casino.vers_dictionnaire(),
		"aides": aides.vers_dictionnaire(),
		"boulangerie": boulangerie.vers_dictionnaire(),
		"startup": startup.vers_dictionnaire(),
		"fast_food": fast_food.vers_dictionnaire(),
		"renaissance": renaissance.vers_dictionnaire(),
		"mobilite": mobilite.vers_dictionnaire(),
		"peche": peche.vers_dictionnaire(),
		"aviation": aviation.vers_dictionnaire(),
		"perso": perso.vers_dictionnaire(),
		"appartement": appartement,
	}


func depuis_dictionnaire(d: Dictionary) -> void:
	reinitialiser()
	portefeuille.argent = maxf(_nombre(d.get("argent"), Equilibrage.ARGENT_DEPART), 0.0)
	portefeuille.total_gagne = maxf(_nombre(d.get("argent_total_gagne"), portefeuille.argent), 0.0)
	temps_jeu_s = maxf(_nombre(d.get("temps_jeu_s"), 0.0), 0.0)
	var id_ecole := str(d.get("ecole_actuelle", ecole_actuelle))
	if ecoles.has(id_ecole):
		ecole_actuelle = id_ecole
	var stats: Variant = d.get("statistiques", {})
	if stats is Dictionary:
		statistiques.merge(stats, true)   # même dictionnaire, partagé avec les modèles
	var donnees_ecoles: Variant = d.get("ecoles", {})
	if donnees_ecoles is Dictionary:
		for cle: Variant in donnees_ecoles:
			if ecoles.has(cle) and donnees_ecoles[cle] is Dictionary:
				(ecoles[cle] as ModeleEcole).depuis_dictionnaire(donnees_ecoles[cle])
	var donnees_profil: Variant = d.get("profil", {})
	if donnees_profil is Dictionary:
		profil.depuis_dictionnaire(donnees_profil)
	var donnees_garage: Variant = d.get("garage", {})
	if donnees_garage is Dictionary:
		garage.depuis_dictionnaire(donnees_garage)
	for paire: Array in [["cartes", cartes], ["pauses", pauses], ["casino", casino], ["aides", aides],
			["boulangerie", boulangerie], ["startup", startup],
			["fast_food", fast_food], ["arsenal", arsenal], ["renaissance", renaissance], ["mobilite", mobilite], ["perso", perso], ["peche", peche], ["aviation", aviation]]:
		var donnees: Variant = d.get(paire[0], {})
		if donnees is Dictionary:
			paire[1].depuis_dictionnaire(donnees)
	var a_appartement: Variant = d.get("appartement")
	appartement = a_appartement is bool and a_appartement
	argent_change.emit(portefeuille.argent, 0.0)


## Convertit une valeur lue (JSON) en nombre fini, sinon valeur par défaut.
static func _nombre(valeur: Variant, defaut: float) -> float:
	if valeur is int or valeur is float:
		var f := float(valeur)
		return f if is_finite(f) else defaut
	return defaut
