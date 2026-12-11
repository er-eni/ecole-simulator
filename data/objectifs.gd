class_name Objectifs
extends RefCounted
## Objectifs successifs affichés en haut de l'écran pour guider les premières minutes.
## Chaque objectif est atteint quand la statistique « stat » atteint « valeur ».
## (Le tutoriel complet avec le mentor arrive au jalon 6.)

const LISTE: Array[Dictionary] = [
	{"texte": "objectif.accueillir", "stat": "eleves_accueillis", "valeur": 1},
	{"texte": "objectif.cours", "stat": "cours_donnes", "valeur": 1},
	{"texte": "objectif.confort", "stat": "conforts_achetes", "valeur": 1},
	{"texte": "objectif.commander", "stat": "postes_commandes", "valeur": 1},
	{"texte": "objectif.installer", "stat": "postes_installes", "valeur": 1},
	{"texte": "objectif.diplome", "stat": "eleves_diplomes", "valeur": 1},
	{"texte": "objectif.rush", "stat": "rushs", "valeur": 1},
	{"texte": "objectif.secretaire", "stat": "employes_embauches", "valeur": 1},
	{"texte": "objectif.carte", "stat": "cartes_choisies", "valeur": 1},
	{"texte": "objectif.salle", "stat": "salles_debloquees", "valeur": 1},
	{"texte": "objectif.pause", "stat": "pauses_prises", "valeur": 1},
	{"texte": "objectif.agent", "stat": "agents_embauches", "valeur": 1},
	{"texte": "objectif.permis", "stat": "permis_achetes", "valeur": 1},
	{"texte": "objectif.voiture", "stat": "voitures_achetees", "valeur": 1},
	{"texte": "objectif.ville", "stat": "villes_visitees", "valeur": 1},
	{"texte": "objectif.telephone", "stat": "contrats_signes", "valeur": 1},
	{"texte": "objectif.patisserie", "stat": "patisseries_mangees", "valeur": 1},
	{"texte": "objectif.petanque", "stat": "petanques_jouees", "valeur": 1},
	{"texte": "objectif.kevin", "stat": "investissements", "valeur": 1},
]


## Index du premier objectif non atteint (LISTE.size() si tous sont atteints).
static func courant(stats: Dictionary) -> int:
	for i in LISTE.size():
		if float(stats.get(LISTE[i]["stat"], 0.0)) < float(LISTE[i]["valeur"]):
			return i
	return LISTE.size()


## Texte de l'objectif courant, avec les touches et les prix remplacés.
static func texte(stats: Dictionary) -> String:
	var i := courant(stats)
	if i >= LISTE.size():
		return Textes.t("objectif.fin")
	var cle: String = LISTE[i]["texte"]
	var touche := Parametres.nom_touche("tablette") if cle == "objectif.commander" else Parametres.nom_touche("interagir")
	var prix := float(DonneesEcoles.ECOLES["nantes"]["prix_salle"])
	if cle == "objectif.secretaire":
		prix = float(Equilibrage.EMPLOYES["secretaire"]["prix"])
	elif cle == "objectif.confort":
		prix = float(Equilibrage.CONFORT["plantes"]["prix"])
	return Textes.t(cle, {"touche": touche, "prix": FormatNombres.argent(prix)})
