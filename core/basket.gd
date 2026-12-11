class_name Basket
extends RefCounted
## Concours de paniers contre la montre. Le tir part exactement là où se trouve le cercle de
## visée, qui tremble autour du point désigné. Logique pure.
## « ecart » : position du cercle par rapport au centre du panier, en mètres.

var rng := RandomNumberGenerator.new()
var temps: float = Equilibrage.BASKET_DUREE_S
var horloge: float = 0.0
var points: int = 0
var serie: int = 0
## Position du joueur (x, distance), qui change après chaque lancer.
var place := Vector2(0.0, 4.5)


func _init() -> void:
	rng.randomize()


func terminee() -> bool:
	return temps <= 0.0


func avancer(delta: float) -> void:
	temps = maxf(temps - delta, 0.0)
	horloge += delta


func en_feu() -> bool:
	return serie >= Equilibrage.BASKET_SERIE_FEU


func distance() -> float:
	return place.length()


## La main tremble, d'autant plus qu'on est loin ; beaucoup moins quand on est en feu.
func tremblement() -> Vector2:
	var force := Equilibrage.BASKET_TREMBLE_M * distance() / 4.5
	if en_feu():
		force *= Equilibrage.BASKET_TREMBLE_FEU
	return Vector2(sin(horloge * 2.3), sin(horloge * 3.7) * 0.7) * force


static func dans_le_panier(ecart: Vector2) -> bool:
	return ecart.length() <= Equilibrage.BASKET_TOLERANCE_M


## Renvoie {"panier": bool, "points": n} puis change de place.
func lancer(ecart: Vector2) -> Dictionary:
	if terminee():
		return {}
	var reussi := dans_le_panier(ecart)
	var gagnes := 0
	if reussi:
		gagnes = 3 if distance() >= Equilibrage.BASKET_TROIS_POINTS_M else 2
		if en_feu():
			gagnes *= 2
		serie += 1
		points += gagnes
	else:
		serie = 0
	place = Vector2(rng.randf_range(-2.8, 2.8), rng.randf_range(3.5, 7.0))
	return {"panier": reussi, "points": gagnes}
