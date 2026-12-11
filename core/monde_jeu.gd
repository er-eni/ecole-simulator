class_name MondeJeu
extends RefCounted
## La carte du jeu vue depuis la parcelle du joueur.
##
## En ligne, la carte est ronde. Le « monde » (coordonnées échangées avec le serveur) a son centre en (0, 0) :
## c'est le quartier commun. Les parcelles sont sur un cercle autour, la parcelle n°p à l'angle p / 10 de tour.
## Dans MA scène, ma parcelle reste TOUJOURS à l'origine, tournée vers +z (rien de l'école n'est déplacé) :
## le centre du monde est donc en (0, 0, RAYON_PARCELLES), et tout le reste est tourné autour de lui d'un angle
## qui dépend de mon numéro de parcelle. Les fonctions ci-dessous passent d'un repère à l'autre.
## En solo (hors ligne), la carte est celle d'avant : une seule parcelle, voyage entre les villes.

## Vrai quand la partie est jouée en ligne (carte ronde, plus de voyage entre les villes).
static var en_ligne: bool = false
static var ma_parcelle: int = 0
## Bords de la carte (haies et murs invisibles) et bouts de la route, en x local (solo seulement).
static var bord_ouest: float = -(Equilibrage.ROUTE_LIMITE_X + 6.0)
static var bord_est: float = Equilibrage.ROUTE_LIMITE_X + 6.0
static var route_ouest: float = -Equilibrage.ROUTE_LIMITE_X
static var route_est: float = Equilibrage.ROUTE_LIMITE_X


static func regler_solo() -> void:
	en_ligne = false
	ma_parcelle = 0
	bord_ouest = -(Equilibrage.ROUTE_LIMITE_X + 6.0)
	bord_est = Equilibrage.ROUTE_LIMITE_X + 6.0
	route_ouest = -Equilibrage.ROUTE_LIMITE_X
	route_est = Equilibrage.ROUTE_LIMITE_X


static func regler_en_ligne(parcelle: int) -> void:
	en_ligne = true
	ma_parcelle = clampi(parcelle, 0, DonneesReseau.NB_PARCELLES - 1)
	# Pas de bout de route sur une route circulaire : la voiture n'en sort jamais par là.
	bord_ouest = -1.0e6
	bord_est = 1.0e6
	route_ouest = -1.0e6
	route_est = 1.0e6


## Angle (radians) de la parcelle n° « parcelle » autour du centre du monde.
static func angle_de(parcelle: int) -> float:
	return TAU * float(parcelle) / float(DonneesReseau.NB_PARCELLES)


## Centre du monde (le quartier commun) dans ma scène.
static func centre() -> Vector3:
	return Vector3(0.0, 0.0, DonneesReseau.RAYON_PARCELLES)


## Position de la parcelle n° p dans ma scène (la mienne est à l'origine).
static func place_parcelle(p: int) -> Vector3:
	var phi := angle_de(p - ma_parcelle)
	var r := DonneesReseau.RAYON_PARCELLES
	return Vector3(r * sin(phi), 0.0, r - r * cos(phi))


## Rotation (autour de y) d'une parcelle dans ma scène : sa façade regarde le centre.
static func lacet_parcelle(p: int) -> float:
	return -angle_de(p - ma_parcelle)


## Rotation du repère du monde dans ma scène (pour poser le quartier commun, qui est le même pour tout le monde).
static func lacet_monde() -> float:
	return angle_de(ma_parcelle)


## Ma position (scène) -> position dans le monde, échangée avec le serveur.
static func vers_monde(pos: Vector3) -> Vector3:
	if not en_ligne:
		return pos
	var th := angle_de(ma_parcelle)
	var x := pos.x
	var z := pos.z - DonneesReseau.RAYON_PARCELLES
	return Vector3(x * cos(th) - z * sin(th), pos.y, x * sin(th) + z * cos(th))


## Position dans le monde -> position dans ma scène.
static func vers_local(pos: Vector3) -> Vector3:
	if not en_ligne:
		return pos
	var th := angle_de(ma_parcelle)
	return Vector3(pos.x * cos(th) + pos.z * sin(th), pos.y, -pos.x * sin(th) + pos.z * cos(th) + DonneesReseau.RAYON_PARCELLES)


## Cap (rotation autour de y) dans ma scène -> dans le monde, et inversement.
static func cap_vers_monde(cap: float) -> float:
	return cap - angle_de(ma_parcelle) if en_ligne else cap


static func cap_vers_local(cap: float) -> float:
	return cap + angle_de(ma_parcelle) if en_ligne else cap


## Distance horizontale d'un point de ma scène au centre du monde.
static func distance_centre(pos: Vector3) -> float:
	return Vector2(pos.x, pos.z - DonneesReseau.RAYON_PARCELLES).length()