class_name Flotte
extends Node3D
## Mes véhicules sortis dans le monde : un exemplaire de chaque aéronef possédé et de chaque voiture possédée au
## maximum. On les fait venir depuis le menu des véhicules ; ils restent là où on les laisse et les autres joueurs les
## voient (voir garees()). Pas plus de VEHICULES_SORTIS_MAX dehors à la fois, voiture de l'école comprise.

var joueur: Joueur
var route: RouteEcole

var aeronefs: Dictionary = {}   # id -> Aeronef
var voitures: Dictionary = {}   # id -> Voiture


func _ready() -> void:
	add_to_group("flotte")
	EtatJeu.garage.change.connect(_sans_doublon)


func _exit_tree() -> void:
	if EtatJeu.garage != null and EtatJeu.garage.change.is_connected(_sans_doublon):
		EtatJeu.garage.change.disconnect(_sans_doublon)


## La voiture choisie à la concession est garée devant l'école : pas de second exemplaire dehors.
func _sans_doublon() -> void:
	var v := _voiture_ecole()
	if v != null and voitures.has(v.id):
		ranger(v.id)
	_respecter_limite()


## Nombre de mes véhicules dehors.
func nombre_sortis() -> int:
	return aeronefs.size() + voitures.size() + (1 if _voiture_ecole() != null else 0)


## Vrai si ce véhicule peut être dehors : il y est déjà, ou il reste une place.
func a_de_la_place(id: String) -> bool:
	return est_sorti(id) or nombre_sortis() < Equilibrage.VEHICULES_SORTIS_MAX


## La voiture de l'école vient d'apparaître en plus : on range le plus ancien de ceux que personne ne conduit.
func _respecter_limite() -> void:
	for id: String in aeronefs.keys() + voitures.keys():
		if nombre_sortis() <= Equilibrage.VEHICULES_SORTIS_MAX:
			return
		ranger(id)


# ----- Faire venir et ranger -----

func est_sorti(id: String) -> bool:
	if Equilibrage.AERONEFS.has(id):
		return aeronefs.has(id)
	return voitures.has(id) or (_voiture_ecole() != null and _voiture_ecole().id == id)


func possede(id: String) -> bool:
	return EtatJeu.aviation.possede(id) if Equilibrage.AERONEFS.has(id) else EtatJeu.garage.voitures.has(id)


## Fait venir le véhicule près du joueur. Renvoie "" si c'est fait, sinon la clé du texte qui dit pourquoi non.
func faire_venir(id: String) -> String:
	if joueur == null or not possede(id):
		return "vehicules.indisponible"
	if Aeronef.actif != null or Voiture.en_cours() != null:
		return "vehicules.a_pied"
	if not _dehors():
		return "vehicules.dehors"
	if not a_de_la_place(id):
		return "vehicules.plein"
	var avion := Equilibrage.AERONEFS.has(id)
	var taille := Vector3(1.9, 1.1, 3.6)
	var decalage_z := 0.0
	if avion:
		var e: Array = DonneesAeroport.EMPREINTES[id]
		taille = Vector3(maxf(float(e[0]), float(DonneesAeroport.ENVERGURES[id])), float(e[1]), float(e[2]))
		decalage_z = float(e[3])
	var cap := joueur.rotation.y if avion else joueur.rotation.y + PI * 0.5
	var ignorer: Array[RID] = []
	var deja := noeud(id)
	if deja != null:
		for c: Node in deja.find_children("*", "StaticBody3D", true, false):
			ignorer.append((c as StaticBody3D).get_rid())
		if deja is CollisionObject3D:
			ignorer.append((deja as CollisionObject3D).get_rid())
	var trouve: Variant = place_libre(joueur.global_position, joueur.rotation.y, cap, taille, decalage_z, ignorer)
	if trouve == null:
		return "vehicules.pas_de_place"
	var point: Vector3 = trouve
	if avion:
		sortir_aeronef(id, point, cap)
	else:
		sortir_voiture(id, point, cap)
	return ""


## Pose (ou déplace) mon aéronef à cet endroit.
func sortir_aeronef(id: String, point: Vector3, cap: float) -> Aeronef:
	var a: Aeronef = aeronefs.get(id)
	if a == null:
		a = Aeronef.creer(self, id, joueur)
		aeronefs[id] = a
		a.detruit.connect(_retirer.bind(id))
	a.poser(point, cap)
	return a


## Pose (ou déplace) une de mes voitures. Celle de l'école est déplacée plutôt que doublée.
func sortir_voiture(id: String, point: Vector3, cap: float) -> Voiture:
	var v: Voiture = _voiture_ecole()
	if v == null or v.id != id:
		v = voitures.get(id)
	if v == null:
		v = Voiture.creer(self, id, point, cap)
		voitures[id] = v
		v.set_meta("flotte", true)
		v.zone.interaction_terminee.connect(func(_j: Node) -> void:
			if route != null:
				route.monter_dans(v))
		v.descendu.connect(func() -> void:
			if route != null:
				route.descendre_de(v))
	v.global_position = point + Vector3(0, 0.05, 0)
	v.rotation.y = cap
	v.velocity = Vector3.ZERO
	return v


## Mon aéronef posé sur la piste de l'aéroport, prêt à décoller (à côté d'un autre des miens s'il y en a un).
## null si trop de mes véhicules sont déjà dehors.
func sortir_sur_piste(id: String) -> Aeronef:
	if not a_de_la_place(id):
		return null
	var e: Array = DonneesAeroport.EMPREINTES[id]
	var longueur: float = e[2]
	var z := -DonneesAeroport.PISTE_DEMI_LONGUEUR + longueur * 0.5 + 8.0
	var local := Vector3(DonneesAeroport.PISTE_X, 0.0, z)
	for essai in 8:
		var libre := true
		for autre: String in aeronefs:
			if autre != id and (aeronefs[autre] as Aeronef).position.distance_to(MondeJeu.vers_local(DonneesAeroport.vers_monde(local))) \
					< (float(DonneesAeroport.ENVERGURES[id]) + float(DonneesAeroport.ENVERGURES[autre])) * 0.5:
				libre = false
		if libre:
			break
		local.z += longueur + 8.0
	return sortir_aeronef(id, MondeJeu.vers_local(DonneesAeroport.vers_monde(local)), MondeJeu.cap_vers_local(PI))


func ranger(id: String) -> void:
	if aeronefs.has(id):
		if not (aeronefs[id] as Aeronef).pilote:
			_retirer(id)
	elif voitures.has(id):
		var v: Voiture = voitures[id]
		if not v.en_conduite:
			voitures.erase(id)
			v.queue_free()


func _retirer(id: String) -> void:
	var a: Aeronef = aeronefs.get(id)
	if a != null:
		aeronefs.erase(id)
		a.queue_free()


## Mon véhicule de ce modèle qui est dehors (la voiture de l'école comprise), ou null.
func noeud(id: String) -> Node3D:
	if aeronefs.has(id):
		return aeronefs[id]
	var v := _voiture_ecole()
	if v != null and v.id == id:
		return v
	return voitures.get(id)


## Ma voiture a explosé : je descends si je la conduisais ; celle de l'école retourne à sa place, les autres disparaissent.
func detruire_voiture(id: String) -> void:
	var v := noeud(id) as Voiture
	if v == null:
		return
	if v.en_conduite:
		v.arreter_conduite()
	if voitures.get(id) == v:
		voitures.erase(id)
		v.queue_free()
	else:
		v.global_position = RouteEcole.PLACE_GAREE
		v.rotation.y = PI * 0.5
		v.velocity = Vector3.ZERO


func _voiture_ecole() -> Voiture:
	return route.voiture if route != null else null


# ----- Ce que les autres voient -----

## Mes véhicules à l'arrêt (celui que je conduis est déjà montré avec moi) : [{v, pos (scène), cap}].
func garees() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for id: String in aeronefs:
		var a: Aeronef = aeronefs[id]
		if not a.pilote and a != Aeronef.en_largage:   # celui du largage est envoyé comme un appareil en vol
			liste.append({"v": "air_" + id, "pos": a.global_position, "cap": a.rotation.y})
	var autos: Array = voitures.values()
	if _voiture_ecole() != null:
		autos.append(_voiture_ecole())
	for v: Voiture in autos:
		if not v.en_conduite:
			liste.append({"v": v.id, "pos": v.global_position, "cap": v.rotation.y})
	return liste


# ----- Trouver de la place -----

## Vrai s'il n'y a pas de toit au-dessus du joueur.
func _dehors() -> bool:
	var depart := joueur.global_position + Vector3(0, 1.6, 0)
	var q := PhysicsRayQueryParameters3D.create(depart, depart + Vector3(0, 40.0, 0), Construction.COUCHE_MONDE)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Un endroit dégagé autour de « depart » pour une boîte « taille » orientée au cap « cap », ou null.
## On essaie devant, puis sur les côtés et derrière, de plus en plus loin.
func place_libre(depart: Vector3, regard: float, cap: float, taille: Vector3, decalage_z: float, ignorer: Array[RID]) -> Variant:
	var espace := get_world_3d().direct_space_state
	var boite := BoxShape3D.new()
	boite.size = taille
	var requete := PhysicsShapeQueryParameters3D.new()
	requete.shape = boite
	requete.collision_mask = Construction.COUCHE_MONDE
	requete.exclude = ignorer
	var recul := maxf(taille.x, taille.z) * 0.5 + 3.0
	for loin: float in [1.0, 1.4, 2.0]:
		for angle: float in [0.0, 0.8, -0.8, 1.57, -1.57, 2.36, -2.36, PI]:
			var point := depart + Basis(Vector3.UP, regard + angle) * Vector3(0, 0, -recul * loin)
			point.y = 0.0
			if MondeJeu.distance_centre(point) > DonneesReseau.RAYON_MONDE - taille.z * 0.5 - 2.0:
				continue
			var repere := Basis(Vector3.UP, cap)
			requete.transform = Transform3D(repere, point + Vector3(0, taille.y * 0.5 + 0.25, 0) + repere * Vector3(0, 0, decalage_z))
			if not espace.intersect_shape(requete, 1).is_empty():
				continue
			# Pas de l'autre côté d'un mur.
			var rayon := PhysicsRayQueryParameters3D.create(depart + Vector3(0, 1.2, 0), point + Vector3(0, 1.2, 0), Construction.COUCHE_MONDE)
			rayon.exclude = ignorer
			if not espace.intersect_ray(rayon).is_empty():
				continue
			return point
	return null
