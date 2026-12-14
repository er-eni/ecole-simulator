class_name ProfilJoueur
extends RefCounted
## Améliorations du personnage (communes à toutes les villes). Logique pure.
## « cartons » : nombre de cartons portés à la fois ; « mains » : vitesse des actions maintenues ; « prime » : livraisons rapides.

signal change

const TYPES: Array[String] = ["cartons", "mains", "prime"]

var portefeuille: Portefeuille
var stats: Dictionary
var niveaux: Dictionary = {"cartons": 0, "mains": 0, "prime": 0}


func _init(p_portefeuille: Portefeuille, p_stats: Dictionary = {}) -> void:
	portefeuille = p_portefeuille
	stats = p_stats


func niveau(type: String) -> int:
	return int(niveaux[type])


func niveau_max(type: String) -> int:
	return _prix(type).size()


## Prix du niveau suivant, ou -1 au niveau maximum.
func prix(type: String) -> float:
	return -1.0 if niveau(type) >= niveau_max(type) else _prix(type)[niveau(type)]


func ameliorer(type: String) -> bool:
	var p := prix(type)
	if p < 0.0 or not portefeuille.depenser(p):
		return false
	niveaux[type] = niveau(type) + 1
	stats["personnage_ameliore"] = float(stats.get("personnage_ameliore", 0.0)) + 1.0
	change.emit()
	return true


func capacite_cartons() -> int:
	return Equilibrage.CARTONS_CAPACITES[niveau("cartons")] + EtatJeu.mobilite.cartons_en_plus()


## Multiplie la durée des actions où l'on maintient E (plus grand = plus lent).
func facteur_maintien() -> float:
	return Equilibrage.MAINTIEN_FACTEURS[niveau("mains")]


## Divise le délai des livraisons (et la durée du camion).
func vitesse_livraison() -> float:
	return Equilibrage.PRIME_VITESSE if niveau("prime") > 0 else 1.0


func _prix(type: String) -> Array[float]:
	match type:
		"cartons":
			return Equilibrage.CARTONS_PRIX
		"prime":
			return Equilibrage.PRIME_PRIX
	return Equilibrage.MAINTIEN_PRIX


func vers_dictionnaire() -> Dictionary:
	return niveaux.duplicate()


func depuis_dictionnaire(d: Dictionary) -> void:
	for type in TYPES:
		var v: Variant = d.get(type, 0)
		niveaux[type] = clampi(int(v) if v is int or v is float else 0, 0, niveau_max(type))
