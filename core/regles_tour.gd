class_name ReglesTour
extends RefCounted
## La tour de l'hôtel, derrière le casino : ses dimensions, ses appartements et ce qui la fait tomber. Logique pure, en
## coordonnées de la tour (centre au sol). Les hauteurs de cassure et la durée sont les mêmes dans serveur/src/tour.js.

const DEMI := 8.0
const HAUTEUR := 46.0
## Haut du bloc du sommet (l'antenne ne compte pas).
const SOMMET := 52.2
const ETAGES := 10
const HAUTEUR_ETAGE := 3.4


## Hauteur du plancher de l'appartement d'un étage (0 à 9).
static func plancher(etage: int) -> float:
	return 7.6 + clampi(etage, 0, ETAGES - 1) * HAUTEUR_ETAGE


## Ce qu'il faut payer pour un étage : « paye » est ce que son propriétaire actuel a payé (0 s'il est libre).
static func prix_achat(paye: float) -> float:
	return roundf(paye * Equilibrage.TOUR_ETAGE_SURENCHERE) if paye > 0.0 else Equilibrage.TOUR_ETAGE_PRIX


## L'entrée [{e, nom, paye}] d'un étage, ou {} s'il est libre.
static func entree(etages: Array[Dictionary], etage: int) -> Dictionary:
	for l: Dictionary in etages:
		if int(l["e"]) == etage:
			return l
	return {}


## Les étages d'un joueur, du plus bas au plus haut.
static func etages_de(etages: Array[Dictionary], nom: String) -> Array[int]:
	var liste: Array[int] = []
	for l: Dictionary in etages:
		if str(l["nom"]) == nom:
			liste.append(int(l["e"]))
	liste.sort()
	return liste


## « marge » : place que prend ce qui s'approche (voir marge()).
static func dans_la_tour(local: Vector3, marge_autour: float) -> bool:
	return absf(local.x) < DEMI + marge_autour and absf(local.z) < DEMI + marge_autour \
		and local.y > -1.0 and local.y < SOMMET + marge_autour * 0.5


static func marge(envergure: float) -> float:
	return clampf(envergure * 0.3, 0.5, 10.0)


static func hauteur_cassure(y: float) -> float:
	return clampf(y, Equilibrage.TOUR_CASSURE_MIN, Equilibrage.TOUR_CASSURE_MAX)


## Le haut tombe du côté où l'appareil allait : -1 ou 1, le long de l'axe x (loin du casino).
static func cote_de_chute(sens: Vector3) -> float:
	return -1.0 if sens.x < 0.0 else 1.0


## Un endroit libre au pied de la tour, du côté du point donné.
static func sortie(local: Vector3) -> Vector3:
	var loin := DEMI + 4.0
	if absf(local.x) > absf(local.z):
		return Vector3(loin if local.x > 0.0 else -loin, 0.15, clampf(local.z, -DEMI, DEMI))
	return Vector3(clampf(local.x, -DEMI, DEMI), 0.15, loin if local.z > 0.0 else -loin)
