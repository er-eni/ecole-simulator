class_name MigrationsSauvegarde
extends RefCounted
## Migrations des sauvegardes entre versions du format.
##
## Pour changer le format : incrémenter VERSION_ACTUELLE, écrire une fonction
## _vN_vers_vN1() et l'ajouter dans migrer(). Ne jamais modifier une migration existante.
##
## Historique du format :
##   v1 : prototype, tout à plat (argent, eleves, places, temps_jeu, horodatage).
##   v2 : état regroupé dans « etat », ajout de « apercu » (menu) et des statistiques.
##   v3 : jalon 2, une entrée par école dans etat.ecoles (postes, élèves, file, pannes…).
##   v4 : améliorations (durée des cours, confort), paliers de contrats, professeurs.
##   v5 : permis et voitures (etat.garage), agent d'entretien, villes.
##   v6 : salles de 6, 9 ou 12 places (postes renumérotés), améliorations du personnage.
##   v7 : code de la route (etat.garage.code).
##   v8 : cartes de promotion, fiches d'aide, pauses, casino.
##   v9 : le quartier (boulangerie, start-up de Kévin).
##   v10 : armurerie et fast-food.
##   v11 : plus d'armurerie (achats remboursés).
##   v12 : retour d'une armurerie (arsenal vide).
##   v13 : renaissances, trottinette/chariot, personnalisation, événements (sections vides).
##   v14 : canne à pêche et carnet des poissons (section vide).
##   v15 : aéroport (aéronefs et parachute : section vide).
##   v16 : appartement dans la tour.
##   v17 : les étages de la tour sont tenus par le serveur (ancien appartement remboursé).

const VERSION_ACTUELLE := 17

## Prix payés au format v10, pour le remboursement (figé).
const _PRIX_ARMES_V10: Dictionary = {"glock": 3000.0, "ak47": 14000.0}

## Places par salle de chaque ville au format v6 (figé : ne pas suivre les données du jeu).
const _PLACES_V6: Dictionary = {
	"nantes": [6, 9], "rennes": [6, 9, 12], "niort": [6, 9, 12, 12], "quimper": [9, 12, 12, 12, 12],
	"bordeaux": [9, 12, 12, 12, 12, 12], "lyon": [9, 12, 12, 12, 12, 12, 12],
	"paris": [9, 12, 12, 12, 12, 12, 12, 12],
}


## Renvoie une copie migrée vers VERSION_ACTUELLE, ou {} si la version est inconnue/invalide.
static func migrer(donnees: Dictionary) -> Dictionary:
	var d := donnees.duplicate(true)
	var version_brute: Variant = d.get("version", 0)
	if not (version_brute is int or version_brute is float or version_brute is String):
		return {}
	var v := int(version_brute)
	if v < 1 or v > VERSION_ACTUELLE:
		return {}
	while v < VERSION_ACTUELLE:
		match v:
			1:
				d = _v1_vers_v2(d)
			2:
				d = _v2_vers_v3(d)
			3:
				d = _v3_vers_v4(d)
			4:
				d = _v4_vers_v5(d)
			5:
				d = _v5_vers_v6(d)
			6:
				d = _v6_vers_v7(d)
			7:
				d = _v7_vers_v8(d)
			8:
				d = _v8_vers_v9(d)
			9:
				d = _v9_vers_v10(d)
			10:
				d = _v10_vers_v11(d)
			11:
				d = _v11_vers_v12(d)
			12:
				d = _v12_vers_v13(d)
			13:
				d = _v13_vers_v14(d)
			14:
				d = _v14_vers_v15(d)
			15:
				d = _v15_vers_v16(d)
			16:
				d = _v16_vers_v17(d)
			_:
				return {}
		v += 1
		d["version"] = v
	return d


static func _v1_vers_v2(d: Dictionary) -> Dictionary:
	var etat := {
		"argent": float(d.get("argent", 0.0)),
		"argent_total_gagne": float(d.get("argent", 0.0)),
		"eleves_inscrits": int(d.get("eleves", 0)),
		"places": int(d.get("places", 4)),
		"temps_jeu_s": float(d.get("temps_jeu", 0.0)),
		"ecole_actuelle": "nantes",
		"statistiques": {},
	}
	return {
		"version": 1,
		"horodatage": float(d.get("horodatage", 0.0)),
		"apercu": {
			"ecole": "nantes",
			"argent": etat["argent"],
			"temps_jeu_s": etat["temps_jeu_s"],
			"date": "",
		},
		"etat": etat,
	}


## v2 -> v3 : les places et élèves du prototype deviennent des postes installés et des
## élèves assis dans la première salle de l'école de Nantes.
static func _v2_vers_v3(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if not (etat is Dictionary):
		return d
	var places := clampi(int(etat.get("places", 2)), 0, 6)
	var nb_eleves := clampi(int(etat.get("eleves_inscrits", 0)), 0, places)
	var postes: Array = []
	for i in 12:
		postes.append(i < maxi(places, 2))
	var eleves: Array = []
	for i in nb_eleves:
		eleves.append({"id": i + 1, "poste": i, "xp": 0.0})
	etat["ecoles"] = {"nantes": {"postes_installes": postes, "eleves": eleves, "prochain_id_eleve": nb_eleves + 1}}
	etat.erase("places")
	etat.erase("eleves_inscrits")
	d["etat"] = etat
	return d

## v3 -> v4 : aucune amélioration achetée, aucun palier ni professeur.
static func _v3_vers_v4(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if not (etat is Dictionary) or not (etat.get("ecoles") is Dictionary):
		return d
	var ecoles: Dictionary = etat["ecoles"]
	for id_ecole: Variant in ecoles:
		if ecoles[id_ecole] is Dictionary:
			ecoles[id_ecole].merge({"niveau_cours": 0, "confort": [], "palier_max": 0, "profs": 0})
	return d


## v4 -> v5 : ni permis ni voiture.
static func _v4_vers_v5(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if etat is Dictionary:
		etat.merge({"garage": {"permis": false, "voitures": [], "active": ""}})
	return d


## v5 -> v6 : les salles passent de 6 places chacune à 6, 9 ou 12 ; chaque élève, poste installé
## et panne reste dans sa salle. Personnage sans amélioration.
static func _v5_vers_v6(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if not (etat is Dictionary):
		return d
	etat.merge({"profil": {"cartons": 0, "mains": 0}})
	if not (etat.get("ecoles") is Dictionary):
		return d
	var ecoles: Dictionary = etat["ecoles"]
	for id_ecole: Variant in ecoles:
		if not (ecoles[id_ecole] is Dictionary) or not _PLACES_V6.has(id_ecole):
			continue
		var places: Array = _PLACES_V6[id_ecole]
		var ecole: Dictionary = ecoles[id_ecole]
		var anciens: Variant = ecole.get("postes_installes")
		if anciens is Array:
			var total := 0
			for n: int in places:
				total += n
			var nouveaux: Array = []
			nouveaux.resize(total)
			nouveaux.fill(false)
			for i in mini((anciens as Array).size(), places.size() * 6):
				nouveaux[_poste_v6(i, places)] = anciens[i]
			ecole["postes_installes"] = nouveaux
		if ecole.get("eleves") is Array:
			for e: Variant in ecole["eleves"]:
				if e is Dictionary and (e.get("poste") is int or e.get("poste") is float):
					e["poste"] = _poste_v6(int(e["poste"]), places)
		if ecole.get("pannes") is Array:
			var pannes: Array = ecole["pannes"]
			for i in pannes.size():
				if pannes[i] is String and (pannes[i] as String).begins_with("poste_"):
					pannes[i] = "poste_%d" % _poste_v6(int((pannes[i] as String).trim_prefix("poste_")), places)
	return d


static func _poste_v6(ancien: int, places: Array) -> int:
	var salle := clampi(ancien / 6, 0, places.size() - 1)
	var debut := 0
	for s in salle:
		debut += int(places[s])
	return debut + posmod(ancien, 6)


## v6 -> v7 : qui a déjà le permis a déjà le code.
static func _v6_vers_v7(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if etat is Dictionary and etat.get("garage") is Dictionary:
		etat["garage"]["code"] = bool(etat["garage"].get("permis", false))
	return d

## v7 -> v8 : une ancienne partie très avancée ne reçoit pas une dizaine de cartes d'un coup :
## au plus trois à choisir (seuils figés : 4, 10, 18, 28…).
static func _v7_vers_v8(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if not (etat is Dictionary):
		return d
	var stats: Variant = etat.get("statistiques", {})
	var diplomes := 0.0
	if stats is Dictionary and (stats.get("eleves_diplomes") is int or stats.get("eleves_diplomes") is float):
		diplomes = float(stats["eleves_diplomes"])
	var passes := 0
	while passes < 1000 and diplomes >= 4.0 * (passes + 1) + passes * (passes + 1):
		passes += 1
	etat["cartes"] = {"possedees": {}, "choisies": maxi(passes - 3, 0), "offre": []}
	etat["pauses"] = {}
	etat["casino"] = {}
	etat["aides"] = {}
	return d


## v8 -> v9 : le quartier est neuf (vitrine pleine, aucun monument).
static func _v8_vers_v9(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if etat is Dictionary:
		etat.merge({"boulangerie": {}, "startup": {}})
	return d


## v9 -> v10 : aucune arme, fast-food prêt.
static func _v9_vers_v10(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if etat is Dictionary:
		etat.merge({"armurerie": {}, "fast_food": {}})
	return d


## v10 -> v11 : l'armurerie et le stand de tir sont retirés du jeu ; l'argent dépensé est rendu.
static func _v10_vers_v11(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if not (etat is Dictionary):
		return d
	var armurerie: Variant = etat.get("armurerie", {})
	if armurerie is Dictionary and armurerie.get("armes") is Array:
		var rendu := 0.0
		for id: String in _PRIX_ARMES_V10:
			if (armurerie["armes"] as Array).has(id):
				rendu += float(_PRIX_ARMES_V10[id])
		var argent: Variant = etat.get("argent", 0.0)
		if rendu > 0.0 and (argent is int or argent is float):
			etat["argent"] = float(argent) + rendu
	etat.erase("armurerie")
	if etat.get("statistiques") is Dictionary:
		etat["statistiques"].erase("record_tir")
	return d


## v11 -> v12 : l'armurerie revient, sans aucune arme achetée.
static func _v11_vers_v12(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if etat is Dictionary:
		etat.merge({"arsenal": {}})
	return d


## v12 -> v13 : aucune renaissance faite, aucun point.
static func _v12_vers_v13(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if etat is Dictionary:
		etat.merge({"renaissance": {}, "mobilite": {}, "perso": {}, "evenements": {}})
	return d


## v13 -> v14 : ni canne ni poisson.
static func _v13_vers_v14(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if etat is Dictionary:
		etat.merge({"peche": {}})
	return d


## v14 -> v15 : aucun aéronef, pas de parachute.
static func _v14_vers_v15(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if etat is Dictionary:
		etat.merge({"aviation": {}})
	return d

static func _v15_vers_v16(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if etat is Dictionary:
		etat.merge({"appartement": false})
	return d

## v16 -> v17 : les étages sont désormais vendus par le serveur ; l'ancien appartement (500 000 €) est remboursé.
static func _v16_vers_v17(d: Dictionary) -> Dictionary:
	var etat: Variant = d.get("etat", {})
	if etat is Dictionary:
		var argent: Variant = etat.get("argent", 0.0)
		var avait: Variant = etat.get("appartement", false)
		if avait is bool and avait and (argent is int or argent is float):
			etat["argent"] = float(argent) + 500000.0
		etat.erase("appartement")
	return d
