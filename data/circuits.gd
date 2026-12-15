class_name DonneesCircuits
extends RefCounted
## Les circuits automobiles (posés très haut au-dessus de la ville). Les identifiants et les temps minimaux
## doivent rester ceux de serveur/src/circuits.js (un test le vérifie).

const IDS: Array[String] = ["piste", "grand"]
## Les classements qui ne sont pas des circuits de voiture : la course aérienne de l'aéroport (voir CourseAerienne).
const CLASSEMENTS_AERIENS: Array[String] = ["ciel"]

const CIRCUITS: Dictionary = {
	# La piste d'essai. Points de passage (x, z) dans le sens de la course ; garder |x| < 55 en solo :
	# au-delà, la voiture croit être au bout de la route.
	"piste": {
		"controle": [Vector2(-22, 30), Vector2(2, 30), Vector2(26, 30), Vector2(42, 18),
			Vector2(42, -2), Vector2(31, -12), Vector2(13, -9), Vector2(1, -19), Vector2(-5, -33), Vector2(-24, -36),
			Vector2(-42, -23), Vector2(-45, 0), Vector2(-39, 22)],
		"dalle": Vector3(124, 0.4, 110), "centre_dalle": Vector3(0, -0.22, -2),
		"temps_min_s": 3.0,
	},
	# Le grand circuit : près de 750 m, de longues lignes droites et des virages larges. Réservé au jeu en ligne
	# (la route du solo s'arrête à ±55 m). La ligne de départ est au milieu de la première ligne droite.
	"grand": {
		"controle": [Vector2(-60, 70), Vector2(0, 70), Vector2(60, 70), Vector2(105, 55), Vector2(125, 20),
			Vector2(118, -18), Vector2(92, -42), Vector2(62, -40), Vector2(44, -62), Vector2(52, -95),
			Vector2(20, -115), Vector2(-30, -110), Vector2(-65, -85), Vector2(-70, -50), Vector2(-100, -30),
			Vector2(-125, 0), Vector2(-120, 40), Vector2(-95, 62)],
		"dalle": Vector3(300, 0.4, 230), "centre_dalle": Vector3(0, -0.22, -22),
		"temps_min_s": 6.0,
	},
}


static func existe(id: String) -> bool:
	return CIRCUITS.has(id)


## Un classement de meilleurs temps existe pour cet identifiant (circuit de voiture, ou course aérienne).
static func classement_existe(id: String) -> bool:
	return CIRCUITS.has(id) or CLASSEMENTS_AERIENS.has(id)


## Les circuits proposés : en solo, seulement la piste d'essai.
static func disponibles() -> Array[String]:
	var liste: Array[String] = []
	for id in IDS:
		if id == "piste" or MondeJeu.en_ligne:
			liste.append(id)
	return liste


static func controle(id: String) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for p: Vector2 in (CIRCUITS[id] as Dictionary)["controle"]:
		points.append(p)
	return points


static func dalle(id: String) -> Vector3:
	return (CIRCUITS[id] as Dictionary)["dalle"]


static func centre_dalle(id: String) -> Vector3:
	return (CIRCUITS[id] as Dictionary)["centre_dalle"]


static func temps_min_s(id: String) -> float:
	return float((CIRCUITS[id] as Dictionary)["temps_min_s"])