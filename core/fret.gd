class_name Fret
extends RefCounted
## Le fret aérien : le bureau du terminal donne une balise de livraison ; on la rejoint avec n'importe quel appareil qui
## a une soute et on s'y pose. La prime dépend de la distance, des caisses emportées et de l'appareil. Logique pure.

## Les quatre balises, dans le monde (x vers l'est, z vers le nord, centre de la carte en 0, 0) : loin des écoles (à 160 m du
## centre), de l'aéroport (à l'est) et des routes.
const BALISES: Array[Vector2] = [Vector2(-300.0, 0.0), Vector2(0.0, 330.0), Vector2(0.0, -330.0), Vector2(-230.0, 230.0)]
const NOMS: Array[String] = ["ouest", "nord", "sud", "nord_ouest"]


static func caisses(id: String) -> int:
	return int(Equilibrage.FRET_CAISSES.get(id, 0))


## Prime d'une livraison faite par cet appareil, sur `distance` mètres (0 s'il n'a pas de soute).
static func prime(id: String, distance: float) -> float:
	if caisses(id) <= 0 or distance <= 0.0:
		return 0.0
	return roundf(distance * float(caisses(id)) * float(Equilibrage.FRET_TARIF_M.get(id, 0.0)))


## Une balise tirée au hasard, différente de la précédente (-1 si aucune).
static func tirer(precedente: int, hasard: float) -> int:
	var n := BALISES.size()
	if precedente < 0 or precedente >= n:
		return clampi(int(hasard * float(n)), 0, n - 1)
	var i := clampi(int(hasard * float(n - 1)), 0, n - 2)
	return i if i < precedente else i + 1


## Livré : posé (vitesse faible, au sol) dans le cercle de la balise.
static func livre(position_xz: Vector2, balise: int, au_sol: bool, vitesse: float) -> bool:
	if balise < 0 or balise >= BALISES.size() or not au_sol or absf(vitesse) > Equilibrage.FRET_VITESSE_POSE:
		return false
	return position_xz.distance_to(BALISES[balise]) <= Equilibrage.FRET_RAYON_M
