class_name CourseAerienne
extends RefCounted
## La course aérienne : sept portes à traverser dans l'ordre autour de l'aéroport, la première servant aussi d'arrivée.
## Le chrono part à la première traversée de la porte 1 et s'arrête à sa seconde traversée, après les six autres. Le meilleur
## temps part au serveur (circuit « ciel »). Logique pure.

## Portes (repère de l'aéroport, voir DonneesAeroport) : x, altitude, z.
const PORTES: Array[Vector3] = [Vector3(112, 30, 150), Vector3(150, 60, -60), Vector3(60, 90, -260), Vector3(-80, 110, -200),
	Vector3(-150, 80, 0), Vector3(-80, 60, 200), Vector3(40, 40, 260)]

enum Etat { ATTENTE, EN_COURS, TERMINEE, ABANDON }

var etat: Etat = Etat.ATTENTE
## Prochaine porte à traverser (0 = la première, puis 1 à 6, puis de nouveau 0 : l'arrivée).
var suivante: int = 0
var temps: float = 0.0
## Les portes franchies depuis le départ.
var franchies: int = 0


## Sens de traversée attendu d'une porte : vers la suivante du circuit (la normale du plan de la porte).
static func normale(i: int) -> Vector3:
	var vers := PORTES[(i + 1) % PORTES.size()] - PORTES[(i + PORTES.size() - 1) % PORTES.size()]
	return vers.normalized()


## Le segment `de` -> `a` traverse-t-il le disque de la porte `i` (centre `centre`, repère libre) ?
static func traverse(de: Vector3, a: Vector3, centre: Vector3, normale_porte: Vector3, rayon: float = Equilibrage.COURSE_CIEL_RAYON_M) -> bool:
	var d0 := (de - centre).dot(normale_porte)
	var d1 := (a - centre).dot(normale_porte)
	if d0 == d1 or (d0 > 0.0) == (d1 > 0.0):
		return false
	var t := d0 / (d0 - d1)
	var point := de.lerp(a, t)
	return point.distance_to(centre) <= rayon


func demarrer() -> void:
	etat = Etat.ATTENTE
	suivante = 0
	temps = 0.0
	franchies = 0


## Fait avancer le chrono de `dt` secondes et dit si la porte `suivante` vient d'être traversée (le chrono lit `traversee`).
## Renvoie le nouvel état si quelque chose a changé, sinon -1.
func avancer(dt: float, traversee: bool) -> int:
	if etat == Etat.EN_COURS:
		temps += dt
		if temps > Equilibrage.COURSE_CIEL_TEMPS_MAX_S:
			etat = Etat.ABANDON
			return etat
	if not traversee or etat == Etat.TERMINEE or etat == Etat.ABANDON:
		return -1
	if etat == Etat.ATTENTE:
		if suivante == 0:
			etat = Etat.EN_COURS
			temps = 0.0
			suivante = 1
			franchies = 0
			return etat
		return -1
	franchies += 1
	if suivante == 0:
		etat = Etat.TERMINEE
		return etat
	suivante = (suivante + 1) % PORTES.size()
	return etat


## Abandon (on se pose, on descend de l'appareil…).
func abandonner() -> void:
	if etat == Etat.EN_COURS:
		etat = Etat.ABANDON
