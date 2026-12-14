class_name DonneesAeroport
extends RefCounted
## L'aéroport (en ligne seulement) : à l'est de la carte, dans le prolongement de la route est, entre deux écoles.
## Tout est décrit dans un repère local aligné sur le monde (x vers l'est, z vers le nord) dont l'origine est le centre
## de l'aire de stationnement. Les mêmes dimensions servent à poser le décor et à vérifier qu'il tient dans la carte.

## Origine de l'aéroport dans le monde (centre de la carte en (0, 0)).
const ORIGINE := Vector2(395.0, 0.0)
## Début de l'avenue (au bord de la route circulaire) et son entrée dans l'aéroport.
const AVENUE_DEBUT_X := 150.0
const AVENUE_LARGEUR := 10.0

## Aire de stationnement : x de -84 à 93, z de -145 à 145. Les aéronefs y sont garés, nez à l'est.
const APRON_X1 := -84.0
const APRON_X2 := 93.0
const APRON_DEMI_Z := 145.0
const X_STAND := 20.0
## Piste (nord-sud) : milieu, largeur, demi-longueur.
const PISTE_X := 112.0
const PISTE_LARGEUR := 38.0
const PISTE_DEMI_LONGUEUR := 230.0
## Terminal (à l'ouest de l'aire) : de x -112 à -84.
const TERMINAL_X1 := -112.0
const TERMINAL_X2 := -84.0
const TERMINAL_DEMI_Z := 46.0

## Envergure de chaque aéronef (m), pour espacer les stands.
const ENVERGURES: Dictionary = {
	"ulm": 10.0, "avion": 10.4, "helico": 9.0, "helico_voltige": 9.6, "chasseur": 10.0, "jet_petit": 11.7,
	"avion_gros": 22.0, "jet_moyen": 17.0, "jet_gros": 25.4, "gros_porteur": 77.6,
}
const ECART_STANDS := 9.0
## Emprise de chaque aéronef garé : [largeur du fuselage, hauteur, longueur, décalage z du centre] (pour la collision et la zone de visée).
const EMPREINTES: Dictionary = {
	"ulm": [1.8, 3.0, 3.0, 0.3], "avion": [1.9, 3.0, 8.2, 1.2], "helico": [2.6, 3.6, 11.2, 1.0], "helico_voltige": [2.2, 3.4, 11.4, 1.0], "chasseur": [1.9, 3.5, 13.8, -0.3],
	"jet_petit": [1.9, 5.0, 15.8, 0.4], "avion_gros": [3.8, 6.8, 19.4, 1.3], "jet_moyen": [2.7, 6.8, 22.9, 0.6],
	"jet_gros": [4.0, 9.6, 34.4, 0.9], "gros_porteur": [9.0, 14.0, 104.0, 3.0],
}


## Position (z local) du stand de chaque aéronef : rangés du sud au nord, centrés sur l'aire.
static func z_stands() -> Dictionary:
	var total := ECART_STANDS * float(Equilibrage.AERONEFS_ORDRE.size() - 1)
	for id: String in Equilibrage.AERONEFS_ORDRE:
		total += float(ENVERGURES[id])
	var z := -total * 0.5
	var resultat := {}
	for id: String in Equilibrage.AERONEFS_ORDRE:
		var l := float(ENVERGURES[id])
		resultat[id] = z + l * 0.5
		z += l + ECART_STANDS
	return resultat


## Position d'un point local de l'aéroport dans le repère du quartier.
static func vers_quartier(local: Vector3) -> Vector3:
	var c := DonneesReseau.CENTRE_QUARTIER
	return Vector3(c.x + ORIGINE.x + local.x, local.y, c.y + ORIGINE.y + local.z)


## Position d'un point local dans le monde (centre en (0, 0)).
static func vers_monde(local: Vector3) -> Vector3:
	return Vector3(ORIGINE.x + local.x, local.y, ORIGINE.y + local.z)


## Vrai si le point du monde est dans l'emprise de l'aéroport (on y est à l'abri, comme dans une école).
static func contient(monde: Vector3) -> bool:
	var l := Vector2(monde.x - ORIGINE.x, monde.z - ORIGINE.y)
	return l.x > TERMINAL_X1 - 70.0 and l.x < PISTE_X + PISTE_LARGEUR and absf(l.y) < PISTE_DEMI_LONGUEUR + 20.0
