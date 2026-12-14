class_name Mobilite
extends RefCounted
## Trottinette puis chariot : achetés à la boutique, on en monte un ou on les range avec la touche « mobilite ».
## Le chariot ne s'achète qu'après la trottinette. Logique pure.

signal change

var portefeuille: Portefeuille
var possedes: Array[String] = []
## "" = à pied.
var actif: String = ""


func _init(p_portefeuille: Portefeuille) -> void:
	portefeuille = p_portefeuille


func possede(id: String) -> bool:
	return possedes.has(id)


## "" si on peut acheter, sinon la raison : "inconnu", "deja", "ordre" (trottinette d'abord) ou "argent".
func refus(id: String) -> String:
	if not Equilibrage.MOBILITES.has(id):
		return "inconnu"
	if possede(id):
		return "deja"
	var rang := Equilibrage.MOBILITES_ORDRE.find(id)
	if rang > 0 and not possede(Equilibrage.MOBILITES_ORDRE[rang - 1]):
		return "ordre"
	return "" if portefeuille.peut_payer(float(Equilibrage.MOBILITES[id]["prix"])) else "argent"


func acheter(id: String) -> bool:
	if refus(id) != "" or not portefeuille.depenser(float(Equilibrage.MOBILITES[id]["prix"])):
		return false
	possedes.append(id)
	actif = id
	change.emit()
	return true


## Passe à la monture suivante, puis à pied. Renvoie la nouvelle valeur de « actif ».
func basculer() -> String:
	if possedes.is_empty():
		return ""
	var liste: Array[String] = [""]
	for id: String in Equilibrage.MOBILITES_ORDRE:
		if possede(id):
			liste.append(id)
	actif = liste[(liste.find(actif) + 1) % liste.size()]
	change.emit()
	return actif


## Monte sur cette monture (ou la range si on y est déjà). Sans effet si elle n'est pas achetée.
func choisir(id: String) -> void:
	if not possede(id):
		return
	actif = "" if actif == id else id
	change.emit()


func ranger() -> void:
	if actif == "":
		return
	actif = ""
	change.emit()


func facteur_vitesse() -> float:
	return float(Equilibrage.MOBILITES[actif]["vitesse"]) if actif != "" else 1.0


## Cartons portés en plus : seulement avec le chariot en main.
func cartons_en_plus() -> int:
	return int(Equilibrage.MOBILITES["chariot"]["cartons"]) if actif == "chariot" else 0


func vers_dictionnaire() -> Dictionary:
	return {"possedes": possedes.duplicate(), "actif": actif}


func depuis_dictionnaire(d: Dictionary) -> void:
	possedes.clear()
	var liste: Variant = d.get("possedes")
	if liste is Array:
		for id: Variant in liste:
			if id is String and Equilibrage.MOBILITES.has(id) and not possedes.has(id):
				possedes.append(id)
	actif = str(d.get("actif", ""))
	if not possedes.has(actif):
		actif = ""
