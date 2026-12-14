class_name Renaissance
extends RefCounted
## Prestige : on repart de zéro (argent, écoles, cartes, quartier) contre des points qui achètent des boosts
## permanents. Le garage, l'armurerie, le profil et les maisons en ligne sont conservés. Règles pures.

## Renaissances déjà faites.
var nombre: int = 0
## Points non dépensés.
var points: int = 0
## Points gagnés depuis le début, dépensés ou non (chacun donne un bonus de revenus).
var points_gagnes: int = 0
## id de boost -> niveau acheté.
var boosts: Dictionary = {}


## Points qu'on gagnerait en renaissant avec `total_vie` € gagnés depuis la dernière renaissance.
static func points_pour(total_vie: float) -> int:
	if total_vie < Equilibrage.RENAISSANCE_SEUIL:
		return 0
	return int(floor(sqrt(total_vie / Equilibrage.RENAISSANCE_SEUIL)))


func niveau(id: String) -> int:
	return int(boosts.get(id, 0))


## Prix en points du prochain niveau du boost, ou -1 au niveau maximum (ou boost inconnu).
func prix(id: String) -> int:
	if not DonneesRenaissance.BOOSTS.has(id):
		return -1
	var def: Dictionary = DonneesRenaissance.BOOSTS[id]
	var n := niveau(id)
	return -1 if n >= int(def["niveau_max"]) else int((def["prix"] as Array)[n])


func acheter(id: String) -> bool:
	var p := prix(id)
	if p < 0 or p > points:
		return false
	points -= p
	boosts[id] = niveau(id) + 1
	return true


func _effet(id: String) -> float:
	return float(DonneesRenaissance.BOOSTS[id]["valeur"]) * niveau(id)


## Facteur appliqué aux revenus de toutes les écoles.
func multiplicateur() -> float:
	return (1.0 + Equilibrage.RENAISSANCE_BONUS_PAR_POINT * points_gagnes) * (1.0 + _effet("frais"))


func argent_depart() -> float:
	return _effet("depart")


func secretaire_offerte() -> bool:
	return niveau("secretaire") > 0


## Fraction du prix de la montée de niveau qui est offerte (jamais plus de 50 %).
func remise_montee() -> float:
	return minf(_effet("montee"), 0.5)


## Enregistre une renaissance : ajoute les points gagnés. Renvoie ce nombre (0 = rien ne s'est passé).
func renaitre(total_vie: float) -> int:
	var gain := points_pour(total_vie)
	if gain <= 0:
		return 0
	nombre += 1
	points += gain
	points_gagnes += gain
	return gain


func vers_dictionnaire() -> Dictionary:
	return {"nombre": nombre, "points": points, "points_gagnes": points_gagnes, "boosts": boosts.duplicate()}


func depuis_dictionnaire(d: Dictionary) -> void:
	nombre = maxi(int(_n(d.get("nombre"))), 0)
	points = maxi(int(_n(d.get("points"))), 0)
	points_gagnes = maxi(int(_n(d.get("points_gagnes"))), points)
	boosts = {}
	var b: Variant = d.get("boosts")
	if b is Dictionary:
		for id: Variant in b:
			if id is String and DonneesRenaissance.BOOSTS.has(id):
				boosts[id] = clampi(int(_n(b[id])), 0, int(DonneesRenaissance.BOOSTS[id]["niveau_max"]))


static func _n(v: Variant) -> float:
	if v is int or v is float:
		var f := float(v)
		return f if is_finite(f) else 0.0
	return 0.0
