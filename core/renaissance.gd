class_name Renaissance
extends RefCounted
## Prestige : on repart de zéro (argent, écoles, quartier, découverte des menus) contre des points qui achètent
## des boosts permanents. Les cartes de promotion, le garage, l'armurerie, le profil et les maisons en ligne sont
## conservés. Règles pures.

## Renaissances déjà faites.
var nombre: int = 0
## Points non dépensés.
var points: int = 0
## Points gagnés depuis le début, dépensés ou non (chacun donne un bonus de revenus).
var points_gagnes: int = 0
## id de boost -> niveau acheté.
var boosts: Dictionary = {}


## Revenus à gagner dans la vie en cours pour pouvoir renaître : de plus en plus à chaque fois.
static func seuil(faites: int) -> float:
	return Equilibrage.RENAISSANCE_SEUIL * (faites + 1)


## Points qu'on gagnerait en renaissant avec `total_vie` € gagnés depuis la dernière renaissance (`faites` :
## renaissances déjà faites). Croissance en racine cubique, plafonnée : la fortune ne suffit pas à tout débloquer.
static func points_pour(total_vie: float, faites: int = 0) -> int:
	var requis := seuil(faites)
	if total_vie < requis:
		return 0
	return mini(int(floor(pow(total_vie / requis, 1.0 / 3.0) + 0.0001)), Equilibrage.RENAISSANCE_POINTS_MAX)


func niveau(id: String) -> int:
	return int(boosts.get(id, 0))


## Prix en points du prochain niveau du boost, ou -1 au niveau maximum (ou boost inconnu).
func prix(id: String) -> int:
	if not DonneesRenaissance.BOOSTS.has(id):
		return -1
	var def: Dictionary = DonneesRenaissance.BOOSTS[id]
	var n := niveau(id)
	return -1 if n >= int(def["niveau_max"]) else int((def["prix"] as Array)[n])


## Niveau le plus haut qu'on peut acheter aujourd'hui (dépend du nombre de renaissances).
func niveau_ouvert(id: String) -> int:
	var def: Dictionary = DonneesRenaissance.BOOSTS[id]
	return mini(maxi(nombre - int(def["des"]) + 1, 0) * int(def["par"]), int(def["niveau_max"]))


## Numéro de la renaissance qui ouvrira le prochain niveau du boost.
func renaissance_requise(id: String) -> int:
	var def: Dictionary = DonneesRenaissance.BOOSTS[id]
	return int(def["des"]) + niveau(id) / int(def["par"])


func acheter(id: String) -> bool:
	var p := prix(id)
	if p < 0 or p > points or niveau(id) >= niveau_ouvert(id):
		return false
	points -= p
	boosts[id] = niveau(id) + 1
	return true


func _effet(id: String) -> float:
	return float(DonneesRenaissance.BOOSTS[id]["valeur"]) * niveau(id)


## Bonus apporté à l'école ou au joueur pour cet effet (« primes », « arrivees », « vitesse »).
func bonus(effet: String) -> float:
	return _effet(effet) if DonneesRenaissance.EFFETS_MODELE.has(effet) else 0.0


func lac_debloque() -> bool:
	return niveau("lac") > 0


## Postes déjà installés à Nantes au début de chaque vie.
func postes_offerts() -> int:
	return int(_effet("postes"))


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
	var gain := points_pour(total_vie, nombre)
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
