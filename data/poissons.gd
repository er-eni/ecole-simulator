class_name DonneesPoissons
extends RefCounted
## Les poissons du lac, à collectionner. Textes : poisson.<id>. « kg » : poids minimal et maximal.

const RARETES: Array[String] = ["commun", "peu_commun", "rare", "legendaire"]

const COULEURS_RARETE: Dictionary = {
	"commun": Color(0.82, 0.86, 0.9), "peu_commun": Color(0.45, 0.85, 0.45),
	"rare": Color(0.4, 0.65, 1.0), "legendaire": Color(1.0, 0.76, 0.2),
}

## id -> {rarete, kg: [min, max], couleur}, dans l'ordre du carnet.
const POISSONS: Dictionary = {
	"gardon": {"rarete": "commun", "kg": [0.1, 0.8], "couleur": Color(0.72, 0.76, 0.8)},
	"ablette": {"rarete": "commun", "kg": [0.02, 0.1], "couleur": Color(0.86, 0.9, 0.95)},
	"goujon": {"rarete": "commun", "kg": [0.02, 0.15], "couleur": Color(0.62, 0.52, 0.36)},
	"perche": {"rarete": "commun", "kg": [0.2, 1.5], "couleur": Color(0.5, 0.68, 0.3)},
	"chevesne": {"rarete": "commun", "kg": [0.3, 2.5], "couleur": Color(0.55, 0.6, 0.55)},
	"tanche": {"rarete": "peu_commun", "kg": [0.5, 3.0], "couleur": Color(0.32, 0.45, 0.22)},
	"carpe": {"rarete": "peu_commun", "kg": [2.0, 15.0], "couleur": Color(0.68, 0.5, 0.2)},
	"truite": {"rarete": "peu_commun", "kg": [0.4, 5.0], "couleur": Color(0.85, 0.5, 0.55)},
	"sandre": {"rarete": "peu_commun", "kg": [1.0, 8.0], "couleur": Color(0.45, 0.52, 0.4)},
	"brochet": {"rarete": "rare", "kg": [2.0, 18.0], "couleur": Color(0.3, 0.55, 0.25)},
	"anguille": {"rarete": "rare", "kg": [0.5, 4.0], "couleur": Color(0.24, 0.22, 0.18)},
	"esturgeon": {"rarete": "rare", "kg": [8.0, 60.0], "couleur": Color(0.42, 0.45, 0.52)},
	"carpe_doree": {"rarete": "legendaire", "kg": [5.0, 25.0], "couleur": Color(1.0, 0.78, 0.15)},
	"silure_geant": {"rarete": "legendaire", "kg": [60.0, 140.0], "couleur": Color(0.22, 0.2, 0.3)},
	"poisson_diplome": {"rarete": "legendaire", "kg": [1.0, 6.0], "couleur": Color(0.3, 0.75, 0.9)},
}


static func ids() -> Array[String]:
	var liste: Array[String] = []
	for id: String in POISSONS:
		liste.append(id)
	return liste


static func de_rarete(rarete: String) -> Array[String]:
	var liste: Array[String] = []
	for id: String in POISSONS:
		if str(POISSONS[id]["rarete"]) == rarete:
			liste.append(id)
	return liste