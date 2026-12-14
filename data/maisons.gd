class_name DonneesMaisons
extends RefCounted
## Les maisons du centre (en ligne) : dix parcelles à vendre (une par joueur au maximum) le long des quatre bras des
## routes, et dix modèles de maisons à y construire, de la maisonnette au palace. Les prix et les durées de chantier
## sont dans Equilibrage (MAISON_PARCELLE_PRIX, MAISONS_PRIX, MAISONS_DUREE_S) ; les identifiants et les durées doivent
## rester ceux de serveur/src/maisons.js (un test le vérifie).

## Les modèles, de la plus modeste à la plus chère (même ordre que Equilibrage.MAISONS_PRIX et MAISONS_DUREE_S).
const IDS: Array[String] = ["petite", "pavillon", "bretonne", "etage", "longere", "moderne", "piscine", "manoir", "chateau", "palace"]

## Une parcelle : 29 m le long de la route, 32 m de profondeur (de quoi laisser un palace s'imposer). Son origine est le milieu de sa façade (côté route).
const LARGEUR := 29.0
const PROFONDEUR := 32.0

## Parcelle -> [décalage x, décalage z (par rapport au centre des deux routes), lacet].
## Lacet 0 : au nord de la route est-ouest (façade vers le sud) ; PI : au sud ; ±PI/2 : à l'est / à l'ouest de la route nord-sud.
const PARCELLES: Array = [
	[88.0, 7.5, 0.0], [88.0, -7.5, PI], [117.5, 7.5, 0.0],         # bras est
	[-88.0, 7.5, 0.0], [-88.0, -7.5, PI], [-117.5, -7.5, PI],      # bras ouest
	[7.5, 88.0, PI * 0.5], [-7.5, 88.0, -PI * 0.5],                # bras nord
	[7.5, -88.0, PI * 0.5], [-7.5, -88.0, -PI * 0.5],              # bras sud
]


static func nombre() -> int:
	return PARCELLES.size()


static func index(id: String) -> int:
	return IDS.find(id)


static func existe(id: String) -> bool:
	return IDS.has(id)


## Place d'une parcelle (repère du quartier) et lacet de sa façade.
static func emplacement(p: int) -> Dictionary:
	var e: Array = PARCELLES[p]
	var centre := DonneesReseau.CENTRE_QUARTIER
	return {"pos": Vector3(centre.x + float(e[0]), 0.0, centre.y + float(e[1])), "lacet": float(e[2])}


static func prix_parcelle() -> float:
	return Equilibrage.MAISON_PARCELLE_PRIX


static func prix(id: String) -> float:
	return Equilibrage.MAISONS_PRIX[index(id)]


## Durée du chantier, en secondes.
static func duree_s(id: String) -> float:
	return Equilibrage.MAISONS_DUREE_S[index(id)]
