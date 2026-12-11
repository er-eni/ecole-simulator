class_name Arsenal
extends RefCounted
## Les armes achetées (communes à toutes les villes) et celle que le joueur a choisie. Logique pure.

signal change

var portefeuille: Portefeuille
var armes: Array[String] = []
## Arme sortie par la touche « arme » ("" = aucune achetée).
var choisie: String = ""


func _init(p_portefeuille: Portefeuille) -> void:
	portefeuille = p_portefeuille


## Achète l'arme (ou reprend une arme déjà possédée) et la choisit.
func choisir(id: String) -> bool:
	if not Equilibrage.ARMES.has(id):
		return false
	if not armes.has(id):
		if not portefeuille.depenser(float(Equilibrage.ARMES[id]["prix"])):
			return false
		armes.append(id)
	choisie = id
	change.emit()
	return true


## Passe à l'arme possédée suivante.
func suivante() -> void:
	if armes.is_empty():
		return
	choisie = armes[(armes.find(choisie) + 1) % armes.size()]
	change.emit()


func vers_dictionnaire() -> Dictionary:
	return {"armes": armes.duplicate(), "choisie": choisie}


func depuis_dictionnaire(d: Dictionary) -> void:
	armes.clear()
	var liste: Variant = d.get("armes")
	if liste is Array:
		for a: Variant in liste:
			if a is String and Equilibrage.ARMES.has(a) and not armes.has(a):
				armes.append(a)
	choisie = str(d.get("choisie", ""))
	if not armes.has(choisie):
		choisie = "" if armes.is_empty() else armes[0]
