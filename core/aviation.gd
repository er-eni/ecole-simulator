class_name Aviation
extends RefCounted
## L'aéroport côté joueur : les aéronefs achetés et le parachute. On peut acheter dans n'importe quel ordre : seul l'argent
## compte. Logique pure.

signal change

var portefeuille: Portefeuille
var possedes: Array[String] = []
var parachute: bool = false


func _init(p_portefeuille: Portefeuille) -> void:
	portefeuille = p_portefeuille


func possede(id: String) -> bool:
	return possedes.has(id)


static func prix(id: String) -> float:
	return float(Equilibrage.AERONEFS[id]["prix"])


## "" si on peut acheter, sinon la raison : "inconnu", "deja" ou "argent".
func refus(id: String) -> String:
	if not Equilibrage.AERONEFS.has(id):
		return "inconnu"
	if possede(id):
		return "deja"
	return "" if portefeuille.peut_payer(prix(id)) else "argent"


func acheter(id: String) -> bool:
	if refus(id) != "" or not portefeuille.depenser(prix(id)):
		return false
	possedes.append(id)
	change.emit()
	return true


## Issue d'un contact avec un obstacle : "" (rien : sol ou toit), "arret" (l'appareil s'arrête contre lui) ou "ecrasement".
## `normale` : celle de la surface touchée ; `rapprochement` : vitesse (m/s) à laquelle l'appareil allait vers elle.
static func choc(normale: Vector3, rapprochement: float) -> String:
	if normale.y >= Equilibrage.VOL_SOL_NORMALE_Y or rapprochement <= 0.0:
		return ""
	return "ecrasement" if rapprochement > Equilibrage.VOL_COLLISION_VITESSE else "arret"


func refus_parachute() -> String:
	if parachute:
		return "deja"
	return "" if portefeuille.peut_payer(Equilibrage.PARACHUTE_PRIX) else "argent"


func acheter_parachute() -> bool:
	if refus_parachute() != "" or not portefeuille.depenser(Equilibrage.PARACHUTE_PRIX):
		return false
	parachute = true
	change.emit()
	return true


func vers_dictionnaire() -> Dictionary:
	return {"possedes": possedes.duplicate(), "parachute": parachute}


func depuis_dictionnaire(d: Dictionary) -> void:
	possedes.clear()
	var liste: Variant = d.get("possedes")
	if liste is Array:
		for id: Variant in liste:
			if id is String and Equilibrage.AERONEFS.has(id) and not possedes.has(id):
				possedes.append(id)
	var p: Variant = d.get("parachute")
	parachute = p is bool and p
