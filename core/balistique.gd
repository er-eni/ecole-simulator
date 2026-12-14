class_name Balistique
extends RefCounted
## Règles du tir. Logique pure.


## Rayon de la zone où les armes sont permises en ligne : le quartier, la route et ses trottoirs.
static func rayon_libre() -> float:
	return DonneesReseau.RAYON_ROUTE + DonneesReseau.LARGEUR_ROUTE * 0.5 + 2.0


## L'enceinte de l'école (bâtiment et parvis) : aucune arme n'y est sortie. En ligne, ce sont toutes les parcelles
## d'école, c'est-à-dire tout ce qui est au-delà de la route circulaire.
static func dans_l_ecole(point: Vector3) -> bool:
	if MondeJeu.en_ligne:
		return MondeJeu.distance_centre(point) > rayon_libre()
	return point.z < Equilibrage.TIR_Z_ECOLE


## Distance maximale de la balle : elle s'arrête à la limite de l'école.
static func portee_utile(origine: Vector3, direction: Vector3, portee: float) -> float:
	if dans_l_ecole(origine):
		return 0.0
	if MondeJeu.en_ligne:
		# Sortie du disque libre (dans le plan horizontal) : racine positive de |o + t d|² = R².
		var o := Vector2(origine.x, origine.z - DonneesReseau.RAYON_PARCELLES)
		var d := Vector2(direction.x, direction.z)
		var a := d.dot(d)
		if a < 0.000001:
			return portee
		var b := o.dot(d)
		var c := o.dot(o) - rayon_libre() * rayon_libre()
		var t := (-b + sqrt(maxf(b * b - a * c, 0.0))) / a
		return minf(portee, t)
	if direction.z >= -0.0001:
		return portee
	return minf(portee, (Equilibrage.TIR_Z_ECOLE - origine.z) / direction.z)

## Distance le long du tir jusqu'au personnage debout en « pieds », ou INF s'il est manqué.
## « direction » doit être normalisée.
static func distance_personnage(origine: Vector3, direction: Vector3, pieds: Vector3) -> float:
	var plat := Vector2(direction.x, direction.z)
	if plat.length_squared() < 0.000001:
		return INF
	var vers := Vector2(pieds.x - origine.x, pieds.z - origine.z)
	var t := vers.dot(plat) / plat.length_squared()
	if t <= 0.0 or (plat * t - vers).length() > Equilibrage.TIR_RAYON_PNJ:
		return INF
	var hauteur := origine.y + direction.y * t - pieds.y
	return t if hauteur >= 0.0 and hauteur <= Personnage.HAUTEUR else INF


## Distance le long du tir jusqu'à une sphère (hélicoptère, bloqueur…), ou INF si elle est manquée.
## « direction » doit être normalisée.
static func distance_sphere(origine: Vector3, direction: Vector3, centre: Vector3, rayon: float) -> float:
	var vers := centre - origine
	var t := vers.dot(direction)
	if t <= 0.0:
		return INF
	var ecart2 := vers.length_squared() - t * t
	if ecart2 > rayon * rayon:
		return INF
	return t - sqrt(rayon * rayon - ecart2)


## Points d'une cible : 10 au centre, puis 8, 6, 4, 2 anneau par anneau, 0 en dehors.
static func points_cible(ecart: float) -> int:
	var anneau := int(ecart / (Equilibrage.TIR_RAYON_CIBLE_M / 5.0))
	return 10 - anneau * 2 if anneau < 5 else 0
