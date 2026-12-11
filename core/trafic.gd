class_name Trafic
extends RefCounted
## Géométrie du rond-point d'Armor (logique pure). Repère centré sur l'îlot, sud = +Z, nord = -Z.
## L'angle croît dans le sens de circulation français : sud -> est -> nord -> ouest.

## Demi-largeur des routes d'entrée (sud) et de sortie (nord).
const DEMI_ROUTE := 5.0
## Une voiture = deux disques le long de son axe.
const DECALAGE_DISQUE := 1.0
const RAYON_DISQUE := 0.95


static func position(rayon: float, angle: float) -> Vector3:
	return Vector3(rayon * sin(angle), 0.0, rayon * cos(angle))


## Rayon d'une voiture qui zigzague autour du milieu de sa voie.
static func rayon_zigzag(rayon_voie: float, phase: float) -> float:
	return rayon_voie + Equilibrage.RONDPOINT_ZIGZAG_M * sin(phase)


## Direction de marche d'une voiture du rond-point.
static func direction(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, -sin(angle))


static func se_touchent(p1: Vector3, d1: Vector3, p2: Vector3, d2: Vector3) -> bool:
	var a := Vector2(p1.x, p1.z)
	var b := Vector2(p2.x, p2.z)
	var u := Vector2(d1.x, d1.z).normalized() * DECALAGE_DISQUE
	var v := Vector2(d2.x, d2.z).normalized() * DECALAGE_DISQUE
	for i: float in [-1.0, 1.0]:
		for j: float in [-1.0, 1.0]:
			if (a + u * i).distance_to(b + v * j) < RAYON_DISQUE * 2.0:
				return true
	return false


## Vrai sur l'anneau ou sur les routes d'entrée et de sortie (ni îlot, ni pelouse).
static func sur_la_route(p: Vector3) -> bool:
	var r := Vector2(p.x, p.z).length()
	if r < Equilibrage.RONDPOINT_RAYON_ILOT:
		return false
	return r <= Equilibrage.RONDPOINT_RAYON_BORD + 0.5 or absf(p.x) <= DEMI_ROUTE
