class_name TourHotel
extends Node3D
## La tour de l'hôtel, derrière le casino (en ligne). Ses étages s'achètent à la porte, et se rachètent entre joueurs
## (voir FenetreEtages) ; on les rejoint par l'ascenseur. Un aéronef lancé contre elle la casse en deux : le haut s'abat, et tout
## est reconstruit au bout de 3 minutes. Le serveur date le choc : tout le monde voit la même chute.

const COULEUR := Color(0.16, 0.18, 0.3)
const OR := Color(1.0, 0.8, 0.25)
const MUR := Color(0.93, 0.9, 0.84)
const METAL := Color(0.62, 0.65, 0.72)
## Déroulé de la chute (s) : l'explosion seule, puis le haut bascule et tombe.
const DEBUT_BASCULE := 0.45
const DUREE_BASCULE := 2.2
const DEBUT_CHUTE := 1.1
const DUREE_CHUTE := 1.75

var quartier: Quartier

var _debout: Node3D          # la tour entière (null quand elle est à terre)
var _ruine: Node3D           # le pied cassé
var _haut: Node3D            # le morceau qui bascule, pivot au bord de la cassure
var _porte: Interactif
var _etages_batis: Array[int] = []   # mes appartements, creux dans la tour
var _temps_chute: float = -1.0   # secondes depuis le choc ; négatif : debout
var _debut_ms: int = 0           # date du choc (mes Time.get_ticks_msec) : juste même après une pause
var _h: float = 0.0
var _cote: float = 1.0
var _atterri: bool = false
var _verif: float = 0.0


func _ready() -> void:
	add_to_group("tour_hotel")
	_construire_porte()
	_construire_debout()
	Compte.tour_recue.connect(_sur_tour)
	Compte.etages_changes.connect(_sur_etages)
	_sur_tour()   # déjà à terre à mon arrivée


func _exit_tree() -> void:
	if Compte.tour_recue.is_connected(_sur_tour):
		Compte.tour_recue.disconnect(_sur_tour)
	if Compte.etages_changes.is_connected(_sur_etages):
		Compte.etages_changes.disconnect(_sur_etages)


func a_terre() -> bool:
	return _temps_chute >= 0.0


## Mes étages ont changé : si l'on m'a racheté celui où je me tiens, me voilà en bas.
func _sur_etages() -> void:
	var miens := Compte.mes_etages()
	if miens == _etages_batis or a_terre():
		return
	var joueur := _mon_joueur()
	if joueur != null:
		var local := to_local(joueur.global_position)
		if ReglesTour.dans_la_tour(local, 4.0):
			for e: int in _etages_batis:
				var y := ReglesTour.plancher(e)
				if not (e in miens) and local.y > y - 1.0 and local.y < y + ReglesTour.HAUTEUR_ETAGE:
					descendre(joueur)
					break
	_reconstruire_debout()

func _process(delta: float) -> void:
	if a_terre():
		_temps_chute = (Time.get_ticks_msec() - _debut_ms) / 1000.0
		if _temps_chute >= Equilibrage.TOUR_RECONSTRUCTION_S:
			relever()
			return
		if _haut != null:
			_placer_haut()
		if not _atterri and _temps_chute >= DEBUT_CHUTE + DUREE_CHUTE:
			_atterri = true
			var longueur := ReglesTour.SOMMET - _h
			_exploser(Vector3(_cote * (ReglesTour.DEMI + longueur * 0.5), 4.0, 0.0), 9.0)
			_semer_gravats()
	_verif -= delta
	if _verif <= 0.0:
		_verif = 0.5
		if not a_terre() and Compte.mes_etages() != _etages_batis:
			_sur_etages()
		_actualiser_porte()


# ----- La tour debout -----

func _construire_debout() -> void:
	_debout = Node3D.new()
	add_child(_debout)
	_etages_batis = Compte.mes_etages()
	var bas := 0.0
	for e: int in _etages_batis:
		var y := ReglesTour.plancher(e)
		if y - bas > 0.01:
			_bloc(_debout, bas, y)
		_appartement(_debout, y)
		bas = y + ReglesTour.HAUTEUR_ETAGE
	_bloc(_debout, bas, ReglesTour.HAUTEUR)
	_couronne(_debout, true)
	_actualiser_porte()


func _reconstruire_debout() -> void:
	if _debout != null:
		_debout.queue_free()
	_construire_debout()


## Une tranche pleine de la tour, de y0 à y1, avec ses fenêtres éclairées.
func _bloc(parent: Node3D, y0: float, y1: float, solide: bool = true, decalage: Vector3 = Vector3.ZERO) -> void:
	var taille := Vector3(ReglesTour.DEMI * 2.0, y1 - y0, ReglesTour.DEMI * 2.0)
	var milieu := Vector3(0, (y0 + y1) * 0.5, 0) + decalage
	Construction.boite(parent, taille, milieu, COULEUR)
	if solide:
		Construction.collision_boite(parent, taille, milieu)
	var places: Array[Transform3D] = []
	for e in 11:
		var y := 9.0 + e * ReglesTour.HAUTEUR_ETAGE
		if y - 0.9 < y0 or y + 0.9 > y1:
			continue
		for col in 5:
			var d := -6.0 + col * 3.0
			places.append(Transform3D(Basis.IDENTITY, Vector3(d, y, -8.05) + decalage))
			places.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(8.05, y, d) + decalage))
			places.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-8.05, y, d) + decalage))
	if places.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var fenetre := BoxMesh.new()
	fenetre.size = Vector3(1.8, 1.7, 0.12)
	multi.mesh = fenetre
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
	var fenetres := MultiMeshInstance3D.new()
	fenetres.multimesh = multi
	fenetres.material_override = Construction.materiau(Color(1.0, 0.85, 0.5), 0.5, 1.5)
	fenetres.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(fenetres)


## Le sommet : bandeau doré, dernier bloc, antenne et enseigne.
func _couronne(parent: Node3D, solide: bool, decalage: Vector3 = Vector3.ZERO) -> void:
	Construction.boite(parent, Vector3(17.0, 1.2, 17.0), Vector3(0, 46.6, 0) + decalage, OR, 0.6)
	Construction.boite(parent, Vector3(11.0, 5.0, 11.0), Vector3(0, 49.7, 0) + decalage, Color(0.12, 0.13, 0.24))
	if solide:
		Construction.collision_boite(parent, Vector3(11.0, 5.0, 11.0), Vector3(0, 49.7, 0) + decalage)
	Construction.cylindre(parent, 0.12, 9.0, Vector3(0, 56.7, 0) + decalage, Palette.METAL)
	Construction.boite(parent, Vector3(0.4, 0.4, 0.4), Vector3(0, 61.4, 0) + decalage, Color(1.0, 0.1, 0.1), 3.0)
	var hotel := quartier.texte_3d(parent, Textes.t("casino.hotel"), Vector3(0, 49.7, -5.6) + decalage, 160, OR, PI)
	hotel.pixel_size = 0.018
	hotel.outline_size = 24


# ----- L'appartement -----

## Mon étage, creux : quatre murs vitrés, un balcon côté ville, des meubles et l'ascenseur.
func _appartement(parent: Node3D, y: float) -> void:
	var a := Node3D.new()
	a.position.y = y
	parent.add_child(a)
	var h := ReglesTour.HAUTEUR_ETAGE
	Construction.boite(a, Vector3(15.6, 0.06, 15.6), Vector3(0, 0.03, 0), Color(0.55, 0.38, 0.22))
	Construction.boite(a, Vector3(15.6, 0.08, 15.6), Vector3(0, h - 0.05, 0), Color(0.96, 0.95, 0.92), 0.25)
	# Façade côté ville (-z) : deux baies et la porte du balcon (ouverte).
	Construction.mur_perce(a, -8.0, 8.0, 0.0, h, 0.3,
		[Rect2(-6.5, 0.45, 4.5, 2.4), Rect2(-1.1, 0.0, 2.2, 2.7), Rect2(2.0, 0.45, 4.5, 2.4)], MUR, -7.85)
	for x: float in [-4.25, 4.25]:
		Construction.vitre(a, Vector3(4.5, 2.4, 0.04), Vector3(x, 1.65, -7.85))
	for bord: float in [-1.0, 1.0]:
		Construction.collision_boite(a, Vector3(6.9, h, 0.3), Vector3(bord * 4.55, h * 0.5, -7.85))
	Construction.collision_boite(a, Vector3(2.2, h - 2.7, 0.3), Vector3(0, (h + 2.7) * 0.5, -7.85))
	# Côtés : une grande baie chacun.
	for bord: float in [-1.0, 1.0]:
		var cote := Node3D.new()
		cote.position.x = bord * 7.85
		cote.rotation.y = PI * 0.5
		a.add_child(cote)
		Construction.mur_perce(cote, -7.7, 7.7, 0.0, h, 0.3, [Rect2(-5.0, 0.45, 10.0, 2.4)], MUR)
		Construction.vitre(cote, Vector3(10.0, 2.4, 0.04), Vector3(0, 1.65, 0))
		Construction.collision_boite(cote, Vector3(15.4, h, 0.3), Vector3(0, h * 0.5, 0))
	# Fond : mur plein et ascenseur.
	Construction.boite_solide(a, Vector3(16.0, h, 0.3), Vector3(0, h * 0.5, 7.85), MUR)
	for x: float in [-0.62, 0.62]:
		Construction.boite(a, Vector3(1.2, 2.5, 0.08), Vector3(x, 1.25, 7.66), METAL, 0.15)
	quartier.texte_3d(a, Textes.t("tour.ascenseur"), Vector3(0, 2.85, 7.66), 60, OR, PI)
	var ascenseur := Construction.zone_interaction(a, Vector3(2.6, 2.6, 0.7), Vector3(0, 1.3, 7.35), Textes.t("tour.descendre"))
	ascenseur.interaction_terminee.connect(func(j: Node) -> void: descendre(j as Joueur))
	# Balcon.
	Construction.boite_solide(a, Vector3(9.0, 0.2, 2.8), Vector3(0, -0.1, -9.4), Color(0.75, 0.73, 0.68))
	for rambarde: Array in [[Vector3(9.0, 1.15, 0.1), Vector3(0, 0.6, -10.75)], [Vector3(0.1, 1.15, 2.8), Vector3(-4.45, 0.6, -9.4)],
			[Vector3(0.1, 1.15, 2.8), Vector3(4.45, 0.6, -9.4)]]:
		Construction.collision_boite(a, rambarde[0], rambarde[1])
		Construction.vitre(a, rambarde[0], rambarde[1])
		Construction.boite(a, Vector3((rambarde[0] as Vector3).x + 0.04, 0.08, (rambarde[0] as Vector3).z + 0.04),
			Vector3((rambarde[1] as Vector3).x, 1.2, (rambarde[1] as Vector3).z), METAL)
	_meubles(a)
	var lumiere := OmniLight3D.new()
	lumiere.position = Vector3(0, 2.9, 0)
	lumiere.light_color = Color(1.0, 0.92, 0.78)
	lumiere.light_energy = 1.3
	lumiere.omni_range = 13.0
	a.add_child(lumiere)


func _meubles(a: Node3D) -> void:
	# Salon (à gauche, face à la baie).
	Modeles.meuble(a, "rugRounded", Vector3(-4.2, 0.07, -3.5))
	Modeles.meuble(a, "loungeSofaCorner", Vector3(-5.2, 0.06, -2.0), 180.0)
	Modeles.meuble(a, "tableCoffee", Vector3(-4.2, 0.06, -3.8))
	Modeles.meuble(a, "cabinetTelevision", Vector3(-4.2, 0.06, -6.7))
	Modeles.meuble(a, "pottedPlant", Vector3(-7.0, 0.06, -6.8))
	# Chambre (au fond à gauche).
	Modeles.meuble(a, "bedDouble", Vector3(-5.2, 0.06, 5.2), 180.0)
	Modeles.meuble(a, "cabinetBedDrawerTable", Vector3(-7.0, 0.06, 6.8), 180.0)
	Modeles.meuble(a, "bookcaseClosedDoors", Vector3(-7.2, 0.06, 2.6), 90.0)
	# Cuisine et table (à droite).
	Modeles.meuble(a, "kitchenFridgeSmall", Vector3(7.0, 0.06, 6.8), 180.0)
	Modeles.meuble(a, "kitchenStove", Vector3(5.8, 0.06, 7.0), 180.0)
	Modeles.meuble(a, "kitchenCabinet", Vector3(4.6, 0.06, 7.0), 180.0)
	Modeles.meuble(a, "tableRound", Vector3(4.6, 0.06, 0.5))
	Modeles.meuble(a, "chair", Vector3(3.5, 0.06, 0.5), 90.0)
	Modeles.meuble(a, "chair", Vector3(5.7, 0.06, 0.5), -90.0)
	Modeles.meuble(a, "loungeDesignChair", Vector3(5.6, 0.06, -5.6), -30.0)
	Modeles.meuble(a, "lampRoundFloor", Vector3(7.0, 0.06, -6.8))
	# Bureau et bibliothèque (à droite, près de la baie).
	Modeles.meuble(a, "deskCorner", Vector3(6.6, 0.06, -3.2), -90.0)
	Modeles.meuble(a, "computerScreen", Vector3(6.6, 0.82, -3.2), -90.0)
	Modeles.meuble(a, "chairModernCushion", Vector3(5.4, 0.06, -3.2), 90.0)
	Modeles.meuble(a, "bookcaseOpen", Vector3(7.3, 0.06, 2.8), -90.0)
	# Tapis de la chambre et de l'entrée.
	Modeles.meuble(a, "rugRectangle", Vector3(-5.2, 0.07, 4.0))
	Modeles.meuble(a, "rugRectangle", Vector3(0, 0.07, 5.6))

## Dans la tour, à l'un de mes étages, face aux baies.
func monter(joueur: Joueur, e: int) -> void:
	if joueur == null or a_terre() or not (e in Compte.mes_etages()):
		return
	if not (e in _etages_batis):
		_reconstruire_debout()
	joueur.global_position = to_global(Vector3(0, ReglesTour.plancher(e) + 0.15, 4.5))
	joueur.rotation.y = global_rotation.y
	joueur.velocity = Vector3.ZERO

func descendre(joueur: Joueur) -> void:
	if joueur == null:
		return
	joueur.global_position = to_global(Vector3(0, 0.15, -11.0))
	joueur.rotation.y = global_rotation.y
	joueur.velocity = Vector3.ZERO


# ----- La porte au pied de la tour -----

func _construire_porte() -> void:
	var z := -ReglesTour.DEMI
	Construction.boite(self, Vector3(3.6, 3.2, 0.12), Vector3(0, 1.6, z - 0.04), OR, 0.3)
	for x: float in [-0.75, 0.75]:
		Construction.boite(self, Vector3(1.4, 2.7, 0.1), Vector3(x, 1.35, z - 0.1), METAL, 0.1)
	Construction.boite(self, Vector3(4.4, 0.55, 1.4), Vector3(0, 3.5, z - 0.7), Color(0.62, 0.08, 0.14))
	quartier.texte_3d(self, Textes.t("tour.appartements"), Vector3(0, 3.5, z - 1.42), 80, OR, PI)
	_porte = Construction.zone_interaction(self, Vector3(3.0, 2.6, 0.9), Vector3(0, 1.3, z - 0.55), "")
	_porte.verificateur = _refus_porte
	_porte.interaction_terminee.connect(func(j: Node) -> void: _sur_porte(j as Joueur))


func _actualiser_porte() -> void:
	if _porte == null:
		return
	if a_terre():
		_porte.texte_action = Textes.t("tour.detruite", {"secondes": ceili(Equilibrage.TOUR_RECONSTRUCTION_S - _temps_chute)})
	else:
		_porte.texte_action = Textes.t("tour.porte")


func _refus_porte() -> String:
	if a_terre():
		return Textes.t("tour.detruite", {"secondes": ceili(Equilibrage.TOUR_RECONSTRUCTION_S - _temps_chute)})
	return ""


func _sur_porte(_joueur: Joueur) -> void:
	if not a_terre():
		quartier.ouvrir_etages(self)

# ----- Le choc et la chute -----

## Vrai si un appareil à cet endroit (dans la scène) touche la tour debout.
func touchee_par(position_scene: Vector3, envergure: float) -> bool:
	return not a_terre() and ReglesTour.dans_la_tour(to_local(position_scene), ReglesTour.marge(envergure))


## Mon appareil l'a percutée à pleine vitesse : on le signale, et tout le monde la voit tomber.
func percuter(position_scene: Vector3, sens_scene: Vector3) -> void:
	var local := to_local(position_scene)
	var sens := global_basis.inverse() * sens_scene
	Compte.signaler_tour(ReglesTour.hauteur_cassure(local.y), ReglesTour.cote_de_chute(sens),
		clampf(local.x, -ReglesTour.DEMI, ReglesTour.DEMI), clampf(local.z, -ReglesTour.DEMI, ReglesTour.DEMI))


func _sur_tour() -> void:
	if Compte.tour_a_terre():
		var t := Compte.tour
		abattre(float(t["h"]), float(t["cote"]), Vector3(float(t["px"]), float(t["h"]), float(t["pz"])),
			(Time.get_ticks_msec() - int(t["debut_ms"])) / 1000.0)


## Casse la tour en deux à la hauteur « h » ; « age » : secondes déjà écoulées depuis le choc.
func abattre(h: float, cote: float, point: Vector3, age: float) -> void:
	if a_terre() or age >= Equilibrage.TOUR_RECONSTRUCTION_S:
		return
	_h = h
	_cote = cote
	_temps_chute = maxf(age, 0.0)
	_debut_ms = Time.get_ticks_msec() - int(_temps_chute * 1000.0)
	_atterri = _temps_chute >= DEBUT_CHUTE + DUREE_CHUTE
	_evacuer()
	if _debout != null:
		_debout.queue_free()
		_debout = null
	_construire_ruine()
	_construire_haut()
	_placer_haut()
	if _atterri:
		_semer_gravats()
	if _temps_chute < 1.5:
		_exploser(point, 11.0)
	_actualiser_porte()


## Tout est reconstruit.
func relever() -> void:
	_temps_chute = -1.0
	if _ruine != null:
		_ruine.queue_free()
		_ruine = null
	if _haut != null:
		_haut.queue_free()
		_haut = null
	_construire_debout()


## J'étais chez moi quand la tour a été touchée : me voilà au pied, assommé.
func _evacuer() -> void:
	var joueur := _mon_joueur()
	if joueur == null:
		return
	var local := to_local(joueur.global_position)
	if local.y < 4.0 or not ReglesTour.dans_la_tour(local, 4.0):
		return
	joueur.global_position = to_global(ReglesTour.sortie(Vector3(0, 0, -1)))
	joueur.velocity = Vector3.ZERO
	var monde := get_tree().get_first_node_in_group("monde_partage")
	if monde != null:
		monde.call("chute_violente")


func _mon_joueur() -> Joueur:
	return quartier.joueur if quartier != null else null


## Le pied qui reste debout : cassure déchiquetée, flammes et fumée.
func _construire_ruine() -> void:
	_ruine = Node3D.new()
	add_child(_ruine)
	_bloc(_ruine, 0.0, _h)
	var hasard := RandomNumberGenerator.new()
	hasard.seed = int(_h * 100.0)
	for i in 16:
		var bord := i / 4
		var d := -6.0 + (i % 4) * 4.0
		var place := Vector3(d, _h, -7.0)
		if bord == 1:
			place = Vector3(7.0, _h, d)
		elif bord == 2:
			place = Vector3(d, _h, 7.0)
		elif bord == 3:
			place = Vector3(-7.0, _h, d)
		var eclat := Construction.boite(_ruine, Vector3(1.6, hasard.randf_range(0.8, 3.2), 1.6), place, COULEUR.darkened(0.3))
		eclat.rotation = Vector3(hasard.randf_range(-0.5, 0.5), hasard.randf_range(0.0, TAU), hasard.randf_range(-0.5, 0.5))
	for p: Vector3 in [Vector3(-3, _h, -2), Vector3(4, _h, 3), Vector3(1, _h, -5)]:
		OutilsEvenements.feu(_ruine, p, 3.0)
	var fumee := _particules(Color(0.13, 0.12, 0.13), 1.1, 24, 6.0, Vector2(2.0, 4.0), Vector3(0, 1.2, 0))
	fumee.position = Vector3(0, _h + 1.0, 0)
	_ruine.add_child(fumee)


## Des blocs cassés tout autour du morceau tombé (ils disparaissent avec la ruine).
func _semer_gravats() -> void:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = int(_h * 37.0)
	var longueur := ReglesTour.SOMMET - _h
	for i in 46:
		var bout := hasard.randf_range(0.0, longueur + 6.0)
		var large := hasard.randf_range(8.5, 14.0) * (1.0 if i % 2 == 0 else -1.0)
		var taille := Vector3(hasard.randf_range(0.6, 2.4), hasard.randf_range(0.3, 1.4), hasard.randf_range(0.6, 2.4))
		var bloc := Construction.boite(_ruine, taille, Vector3(_cote * (ReglesTour.DEMI + bout), taille.y * 0.3, large),
			COULEUR.darkened(hasard.randf_range(0.0, 0.4)) if i % 4 != 0 else OR.darkened(0.3))
		bloc.rotation = Vector3(hasard.randf_range(-0.4, 0.4), hasard.randf_range(0.0, TAU), hasard.randf_range(-0.4, 0.4))


## Le morceau du haut (sans collision : il ne doit enfermer ni écraser personne).
func _construire_haut() -> void:
	_haut = Node3D.new()
	add_child(_haut)
	var contenu := Node3D.new()
	contenu.position = -Vector3(_cote * ReglesTour.DEMI, _h, 0.0)
	_haut.add_child(contenu)
	_bloc(contenu, _h, ReglesTour.HAUTEUR, false)
	_couronne(contenu, false)


## Le haut bascule autour du bord de la cassure puis descend jusqu'au sol, couché.
func _placer_haut() -> void:
	var bascule := clampf((_temps_chute - DEBUT_BASCULE) / DUREE_BASCULE, 0.0, 1.0)
	var chute := clampf((_temps_chute - DEBUT_CHUTE) / DUREE_CHUTE, 0.0, 1.0)
	var pivot := Vector3(_cote * ReglesTour.DEMI, _h, 0.0)
	_haut.transform = Transform3D(Basis(Vector3.BACK, -_cote * bascule * bascule * PI * 0.5),
		pivot - Vector3(0, _h * chute * chute, 0))


# ----- Effets -----

## Une petite explosion (avec flammes et fumée) le temps du préchauffage : sans cela, la première chute de la tour fige
## l'image sur le web. L'appelant la supprime.
func amorcer() -> Node3D:
	var effet := _exploser(Vector3(0, 3.0, -ReglesTour.DEMI - 3.0), 1.5)
	OutilsEvenements.feu(effet, Vector3(1.5, 0.0, 0.0), 1.0)
	effet.add_child(_particules(Color(0.13, 0.12, 0.13), 1.1, 8, 2.0, Vector2(2.0, 4.0), Vector3(0, 1.2, 0)))
	return effet

func _exploser(point: Vector3, rayon: float) -> Node3D:
	var effet := Node3D.new()
	effet.position = point
	add_child(effet)
	var boule := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	boule.mesh = sphere
	var matiere := StandardMaterial3D.new()
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matiere.albedo_color = Color(1.0, 0.6, 0.12, 0.95)
	boule.material_override = matiere
	boule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boule.scale = Vector3.ONE * 0.5
	effet.add_child(boule)
	var lumiere := OmniLight3D.new()
	lumiere.light_color = Color(1.0, 0.6, 0.2)
	lumiere.light_energy = 6.0
	lumiere.omni_range = rayon * 4.0
	effet.add_child(lumiere)
	var debris := _particules(Color(0.3, 0.3, 0.36), 0.8, 50, 2.6, Vector2(12.0, 26.0), Vector3(0, -22.0, 0), true)
	effet.add_child(debris)
	var flammes := _particules(Color(1.0, 0.42, 0.05), 1.2, 40, 1.4, Vector2(5.0, 14.0), Vector3(0, 3.0, 0), true)
	effet.add_child(flammes)
	var nuage := _particules(Color(0.45, 0.43, 0.42), 1.8, 30, 4.5, Vector2(3.0, 8.0), Vector3(0, 0.8, 0), true)
	effet.add_child(nuage)
	var t := effet.create_tween()
	t.tween_property(boule, "scale", Vector3.ONE * rayon, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(lumiere, "light_energy", 0.0, 1.2)
	t.tween_property(matiere, "albedo_color", Color(0.5, 0.15, 0.05, 0.0), 0.6)
	t.tween_interval(4.0)
	t.tween_callback(effet.queue_free)
	return effet


func _particules(couleur: Color, taille: float, nombre: int, duree: float, vitesses: Vector2, gravite: Vector3,
		une_fois: bool = false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var maille := BoxMesh.new()
	maille.size = Vector3.ONE * taille
	maille.material = Construction.materiau(couleur, 0.9, 1.2 if couleur.r > 0.8 else 0.0)
	p.mesh = maille
	p.amount = nombre
	p.lifetime = duree
	p.one_shot = une_fois
	p.explosiveness = 1.0 if une_fois else 0.0
	p.direction = Vector3.UP
	p.spread = 180.0 if une_fois else 25.0
	p.initial_velocity_min = vitesses.x
	p.initial_velocity_max = vitesses.y
	p.gravity = gravite
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 3.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	return p
