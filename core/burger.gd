class_name Burger
extends RefCounted
## Coup de feu chez Burger Bazar : empiler les garnitures dans l'ordre de la commande. Logique pure.

const INGREDIENTS: Array[String] = ["steak", "cheddar", "salade", "tomate"]

var rng := RandomNumberGenerator.new()
var temps: float = Equilibrage.BURGER_DUREE_S
## Garnitures demandées, de bas en haut.
var commande: Array[String] = []
var pile: Array[String] = []
var servis: int = 0


func _init() -> void:
	rng.randomize()
	nouvelle_commande()


func nouvelle_commande() -> void:
	pile.clear()
	commande = ["steak"]
	# Jamais deux fois de suite la même garniture : le dessin reste lisible.
	for i in rng.randi_range(2, 3):
		var autres := INGREDIENTS.filter(func(g: String) -> bool: return g != commande[-1])
		commande.append(autres[rng.randi_range(0, autres.size() - 1)])


func terminee() -> bool:
	return temps <= 0.0


func avancer(delta: float) -> void:
	temps = maxf(temps - delta, 0.0)


## Pose une garniture. Renvoie "ok", "servi" (burger terminé), "faux" ou "fini".
func poser(id: String) -> String:
	if terminee():
		return "fini"
	if commande[pile.size()] != id:
		temps = maxf(temps - Equilibrage.BURGER_PENALITE_S, 0.0)
		return "faux"
	pile.append(id)
	if pile.size() < commande.size():
		return "ok"
	servis += 1
	nouvelle_commande()
	return "servi"
