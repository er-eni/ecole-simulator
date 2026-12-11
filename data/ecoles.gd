class_name DonneesEcoles
extends RefCounted
## Les 7 écoles, dans l'ordre de la route : chaque ville a une école plus grande et plus belle.
##
## - nb_salles : salles de classe ; la première est ouverte. Les suivantes ont plus de places
##   et rapportent davantage.
## - facteur_prix : multiplie le prix de tout ce qu'on achète dans cette école.
## - multiplicateur : facteur sur tous les revenus de cette école.
## - prix_salle : prix de la 2e salle (multiplié par CROISSANCE_PRIX_SALLE pour les suivantes).
## - couleurs : mur, soubassement, sol des salles, enseigne, toit.

const ORDRE: Array[String] = ["nantes", "rennes", "niort", "quimper", "bordeaux", "lyon", "paris"]
## Tailles de salle possibles ; à partir de la 4e ville, on commence à la taille au-dessus.
const PLACES_PAR_TAILLE: Array[int] = [6, 9, 12]
const RANG_GRANDES_SALLES: int = 3
const CROISSANCE_PRIX_SALLE: float = 2.5
const NOMS_SALLES: Array[String] = [
	"Salle Turing", "Salle Lovelace", "Salle Hopper", "Salle Berners-Lee",
	"Salle Torvalds", "Salle Hamilton", "Salle Knuth", "Salle Dijkstra",
]

const ECOLES: Dictionary = {
	"nantes": {"nom": "Nantes", "nb_salles": 2, "multiplicateur": 1.0, "facteur_prix": 0.45, "prix_salle": 550.0,
		"couleurs": {"mur": "f2e6cc", "bas": "5a9bb5", "sol": "e3a971", "enseigne": "ffb627", "toit": "8c5c4d"}},
	"rennes": {"nom": "Rennes", "nb_salles": 3, "multiplicateur": 4.0, "facteur_prix": 1.5, "prix_salle": 4000.0,
		"couleurs": {"mur": "f4efe6", "bas": "b5524a", "sol": "c9955f", "enseigne": "ff7a59", "toit": "3f4a5a"}},
	"niort": {"nom": "Niort", "nb_salles": 4, "multiplicateur": 10.0, "facteur_prix": 3.0, "prix_salle": 11000.0,
		"couleurs": {"mur": "eef2e4", "bas": "5e8c4a", "sol": "b98a5a", "enseigne": "8ed16b", "toit": "6b3f35"}},
	"quimper": {"nom": "Quimper", "nb_salles": 5, "multiplicateur": 22.0, "facteur_prix": 5.0, "prix_salle": 25000.0,
		"couleurs": {"mur": "f7f9fc", "bas": "2f5f98", "sol": "a9754c", "enseigne": "5fc8ff", "toit": "27405f"}},
	"bordeaux": {"nom": "Bordeaux", "nb_salles": 6, "multiplicateur": 45.0, "facteur_prix": 8.0, "prix_salle": 55000.0,
		"couleurs": {"mur": "f5e9d3", "bas": "7a2639", "sol": "8a5636", "enseigne": "e8b45a", "toit": "4a2430"}},
	"lyon": {"nom": "Lyon", "nb_salles": 7, "multiplicateur": 90.0, "facteur_prix": 13.0, "prix_salle": 110000.0,
		"couleurs": {"mur": "eceef4", "bas": "463a78", "sol": "6f4a38", "enseigne": "c79bff", "toit": "2b2640"}},
	"paris": {"nom": "Paris", "nb_salles": 8, "multiplicateur": 180.0, "facteur_prix": 20.0, "prix_salle": 220000.0,
		"couleurs": {"mur": "fbfbf8", "bas": "23252e", "sol": "54382b", "enseigne": "ffd76a", "toit": "1c1e26"}},
}


## Définition complète d'une école (salles détaillées comprises).
static func definition(id: String) -> Dictionary:
	var base: Dictionary = ECOLES.get(id, ECOLES["nantes"])
	var salles: Array = []
	for s in int(base["nb_salles"]):
		var prix := 0.0 if s == 0 else float(base["prix_salle"]) * pow(CROISSANCE_PRIX_SALLE, s - 1)
		var taille := s + (1 if ORDRE.find(id) >= RANG_GRANDES_SALLES else 0)
		salles.append({"nom": NOMS_SALLES[s], "postes": PLACES_PAR_TAILLE[mini(taille, PLACES_PAR_TAILLE.size() - 1)],
			"prix": roundf(prix), "rentabilite": 1.0 + Equilibrage.SALLE_RENTABILITE_PAR_RANG * s})
	var d := base.duplicate(true)
	d["id"] = id if ECOLES.has(id) else "nantes"
	d["salles"] = salles
	d["postes_depart"] = 2 if d["id"] == "nantes" else 4
	d["emplacements_dechets"] = 14
	d["equipements"] = ["cafe", "imprimante"]
	d["concessionnaire"] = d["id"] == "nantes"
	d["bureau"] = d["id"] != "nantes"
	return d


static func couleur(id: String, element: String) -> Color:
	return Color.html(str(ECOLES.get(id, ECOLES["nantes"])["couleurs"][element]))


## Ville suivante (decalage = 1) ou précédente (-1) sur la route, "" s'il n'y en a pas.
static func voisine(id: String, decalage: int) -> String:
	var i := ORDRE.find(id) + decalage
	return ORDRE[i] if i >= 0 and i < ORDRE.size() else ""
