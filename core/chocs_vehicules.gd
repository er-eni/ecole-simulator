class_name ChocsVehicules
extends RefCounted
## Chocs entre véhicules : chacun est résumé par une ou deux boîtes orientées comme lui (caisse ou fuselage, ailes ou
## rotor). Logique pure : deux véhicules se touchent quand deux de leurs boîtes se chevauchent (axes séparateurs).
## « v » est l'id d'une voiture, ou « air_ » suivi de l'id d'un aéronef (comme dans la position envoyée au serveur).


## La caisse d'un véhicule : [taille, centre] dans son repère.
static func coque(v: String) -> Array:
	if not v.begins_with("air_"):
		return [Vector3(1.9, 1.1, 3.6), Vector3(0, 0.75, 0)]
	var e: Array = DonneesAeroport.EMPREINTES[v.substr(4)]
	return [Vector3(float(e[0]), float(e[1]) * 0.8, float(e[2])), Vector3(0, float(e[1]) * 0.4 + 0.1, float(e[3]))]


## Une boîte : [repère placé en son centre, demi-taille].
static func boite(t: Transform3D, taille: Vector3, centre: Vector3) -> Array:
	return [Transform3D(t.basis.orthonormalized(), t * centre), taille * 0.5]


## Les boîtes d'un véhicule placé en « t ».
static func boites(v: String, t: Transform3D) -> Array:
	var c := coque(v)
	var liste: Array = [boite(t, c[0], c[1])]
	if v.begins_with("air_"):
		var id := v.substr(4)
		var e: Array = DonneesAeroport.EMPREINTES[id]
		var envergure := float(DonneesAeroport.ENVERGURES[id])
		if bool(Equilibrage.AERONEFS[id]["helico"]):
			liste.append(boite(t, Vector3(envergure * 0.7, 0.4, envergure * 0.7), Vector3(0, float(e[1]) * 0.95, 0)))
		else:
			liste.append(boite(t, Vector3(envergure, 0.6, maxf(float(e[2]) * 0.18, 1.2)), Vector3(0, float(e[1]) * 0.45, 0)))
	return liste


## Vrai si une boîte de « a » touche une boîte de « b », à « marge » mètres près.
static func touche(a: Array, b: Array, marge: float = 0.0) -> bool:
	for x: Array in a:
		for y: Array in b:
			if _chevauche(x, y, marge):
				return true
	return false


static func _chevauche(a: Array, b: Array, marge: float) -> bool:
	var ta: Transform3D = a[0]
	var tb: Transform3D = b[0]
	var da: Vector3 = a[1] + Vector3.ONE * marge
	var db: Vector3 = b[1]
	var ecart := tb.origin - ta.origin
	var axes: Array[Vector3] = [ta.basis.x, ta.basis.y, ta.basis.z, tb.basis.x, tb.basis.y, tb.basis.z]
	for i in 3:
		for j in 3:
			var n: Vector3 = axes[i].cross(axes[3 + j])
			if n.length_squared() > 0.0001:
				axes.append(n.normalized())
	for axe: Vector3 in axes:
		var ra := absf(axe.dot(ta.basis.x)) * da.x + absf(axe.dot(ta.basis.y)) * da.y + absf(axe.dot(ta.basis.z)) * da.z
		var rb := absf(axe.dot(tb.basis.x)) * db.x + absf(axe.dot(tb.basis.y)) * db.y + absf(axe.dot(tb.basis.z)) * db.z
		if absf(ecart.dot(axe)) > ra + rb:
			return false
	return true


## Un choc à cette différence de vitesse fait-il exploser les véhicules ?
static func explose(vitesse_a: Vector3, vitesse_b: Vector3) -> bool:
	return (vitesse_a - vitesse_b).length() >= Equilibrage.CHOC_VITESSE
