class_name DonneesCentre
extends RefCounted
## Le centre de la carte ronde (en ligne) : deux routes se croisent au milieu du monde et les commerces les bordent
## (ceux du nord regardent vers le sud, ceux du sud vers le nord), avec le casino et son quartier dans l'angle sud-ouest.
## Les positions sont des décalages (x vers l'est, z vers le nord) par rapport au centre du monde, dans le repère
## du quartier. Hors ligne (solo), les lieux gardent leur place historique en face de l'école.

## Largeur de la chaussée et des trottoirs de chaque route.
const LARGEUR_ROUTE := 8.0
const LARGEUR_TROTTOIR := 2.5
## Longueur d'un bras de route, du centre jusqu'à la route circulaire.
const LONGUEUR_BRAS := 143.0
## Distance au centre de l'axe d'une route à partir de laquelle les façades se tiennent (trottoir compris + marge).
const FACADE := 7.5

## Lieu -> [décalage x, décalage z, lacet]. Lacet 0 : façade côté sud (au nord de la route) ; lacet PI : façade côté nord ;
## lacet -PI/2 : façade côté est (à l'ouest de la route nord-sud).
const LIEUX: Dictionary = {
	"armurerie": [-46.0, 10.2, 0.0],
	"boulangerie": [-33.0, 10.2, 0.0],
	"kevin": [-21.0, 8.6, 0.0],
	"fastfood": [14.0, 10.2, 0.0],
	"concession": [36.0, 11.5, 0.0],
	"constructeur": [56.5, 10.2, 0.0],
	"boutique": [-11.5, 10.2, 0.0],
	# Au bord du boulevard nord, côté ouest : toute la façade donne sur le trottoir.
	"salon_etudiant": [-11.5, 33.0, -PI * 0.5],
	"basket": [24.0, 34.0, 0.0],
	"essais": [13.0, -8.6, PI],
	"salon": [33.0, -18.5, PI],
	"petanque": [57.0, -8.4, PI],
	"casino": [-36.0, -10.0, PI],
}


## Position (repère du quartier) et lacet d'un lieu en ligne.
static func emplacement(lieu: String) -> Dictionary:
	var e: Array = LIEUX[lieu]
	var centre := DonneesReseau.CENTRE_QUARTIER
	return {"pos": Vector3(centre.x + float(e[0]), 0.0, centre.y + float(e[1])), "lacet": float(e[2])}