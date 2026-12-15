class_name PrecisionParachute
extends RefCounted
## Atterrir au parachute sur une cible : plus on se pose près du centre, plus la prime est forte. Logique pure.


## Anneau touché (0 = le centre) à cette distance (m) du centre, ou -1 hors de la cible.
static func anneau(distance: float) -> int:
	for i in Equilibrage.PRECISION_ANNEAUX.size():
		if distance <= Equilibrage.PRECISION_ANNEAUX[i]:
			return i
	return -1


## Prime pour un atterrissage à cette distance du centre (0 hors de la cible).
static func prime(distance: float) -> float:
	var i := anneau(distance)
	return 0.0 if i < 0 else roundf(Equilibrage.PRECISION_PRIME_MAX * Equilibrage.PRECISION_PARTS[i])


## La cible la plus proche (au sens du plan horizontal) parmi ces centres, à moins de `dy_max` mètres de hauteur : sa distance,
## ou -1.0 s'il n'y en a aucune dans la plus grande zone.
static func distance_a_la_cible(position: Vector3, centres: Array[Vector3], dy_max: float = 3.0) -> float:
	var meilleure := -1.0
	for c in centres:
		if absf(position.y - c.y) > dy_max:
			continue
		var d := Vector2(position.x - c.x, position.z - c.z).length()
		if meilleure < 0.0 or d < meilleure:
			meilleure = d
	return meilleure
