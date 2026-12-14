class_name Personnalisation
extends RefCounted
## Personnalisation de l'école : thèmes de décoration achetés et thème choisi. Logique pure.

signal change

var portefeuille: Portefeuille
var possedes: Array[String] = ["classique"]
var theme: String = "classique"


func _init(p_portefeuille: Portefeuille) -> void:
	portefeuille = p_portefeuille


## Choisit le thème ; l'achète d'abord s'il ne l'est pas (prix déjà adapté à la ville par l'appelant).
func choisir(id: String, prix: float = 0.0) -> bool:
	if not DonneesDecor.THEMES.has(id):
		return false
	if not possedes.has(id):
		if not portefeuille.depenser(prix):
			return false
		possedes.append(id)
	theme = id
	change.emit()
	return true


func vers_dictionnaire() -> Dictionary:
	return {"possedes": possedes.duplicate(), "theme": theme}


func depuis_dictionnaire(d: Dictionary) -> void:
	possedes = ["classique"]
	var liste: Variant = d.get("possedes")
	if liste is Array:
		for id: Variant in liste:
			if id is String and DonneesDecor.THEMES.has(id) and not possedes.has(id):
				possedes.append(id)
	theme = str(d.get("theme", "classique"))
	if not possedes.has(theme):
		theme = "classique"
