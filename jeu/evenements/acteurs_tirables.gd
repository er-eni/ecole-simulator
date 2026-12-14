class_name ActeursTirables
extends RefCounted
## Les personnages et engins des contrats du téléphone sur lesquels on peut tirer (bloqueurs, tueurs, hélicoptère).
## Chacun est une sphère : un tir qui la traverse lui retire une vie ; à zéro, « au_mort » est appelé.

static var entrees: Array[Dictionary] = []


## « suivi » : le nœud dont la position suit la cible ; « decalage » : hauteur du centre de la sphère au-dessus.
static func enregistrer(suivi: Node3D, rayon: float, decalage: float, vie: int, au_mort: Callable) -> Dictionary:
	var e := {"suivi": suivi, "rayon": rayon, "decalage": decalage, "vie": vie, "au_mort": au_mort}
	entrees.append(e)
	return e


static func retirer(e: Dictionary) -> void:
	entrees.erase(e)


static func vider() -> void:
	entrees.clear()


static func vivants() -> int:
	nettoyer()
	return entrees.size()


static func nettoyer() -> void:
	var gardes: Array[Dictionary] = []
	for e in entrees:
		if is_instance_valid(e["suivi"]):
			gardes.append(e)
	entrees = gardes


## La première cible touchée avant « max » : {entree, distance}, ou {} si le tir ne touche personne.
static func viser(origine: Vector3, direction: Vector3, max_distance: float) -> Dictionary:
	nettoyer()
	var meilleur: Dictionary = {}
	var proche := max_distance
	for e in entrees:
		var centre := (e["suivi"] as Node3D).global_position + Vector3(0.0, float(e["decalage"]), 0.0)
		var t := Balistique.distance_sphere(origine, direction, centre, float(e["rayon"]))
		if t < proche:
			proche = t
			meilleur = {"entree": e, "distance": t}
	return meilleur


## Retire une vie ; renvoie vrai si la cible est tombée.
static func toucher(e: Dictionary) -> bool:
	e["vie"] = int(e["vie"]) - 1
	if int(e["vie"]) > 0:
		return false
	entrees.erase(e)
	var cb: Callable = e["au_mort"]
	if cb.is_valid():
		cb.call()
	return true
