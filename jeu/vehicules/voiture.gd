class_name Voiture
extends CharacterBody3D
## Voiture conduite à la 3e personne (arcade). L'avant du modèle regarde vers +Z.
## Hors conduite, c'est un obstacle avec une zone « Conduire ».

## Le joueur a atteint le bout de la route : sens = 1 (ville suivante) ou -1 (précédente).
signal bout_de_route(sens: int)
signal descendu

## La voiture conduite en ce moment (route, piste ou examen), pour la mini-carte.
static var conduite: Voiture
## Vue à la première personne (touche V), gardée d'une conduite à l'autre.
static var vue_premiere: bool = OS.get_cmdline_user_args().has("--vue-conducteur")
## Où est l'œil du conducteur (volant à gauche) et jusqu'où on peut tourner la tête.
const OEIL := Vector3(0.38, 1.28, 0.15)
const REGARD_LACET_MAX := 1.9
const REGARD_TANGAGE_MAX := 0.7

var id: String = "tacot"
var en_conduite: bool = false
var vitesse: float = 0.0
var camera: Camera3D
var zone: Interactif
## Réglages de l'épreuve du permis (0 = valeurs de la voiture).
var vitesse_perso: float = 0.0
var acceleration: float = Equilibrage.VOITURE_ACCELERATION
var camera_recul: float = 7.0
var camera_hauteur: float = 3.3

## Gelée (feux de départ d'une course) : la voiture reste en place, le conducteur ne peut pas descendre.
var gele: bool = false

var _ignorer_interaction: bool = false
var _visuel: Node3D
var _habitacle: Node3D
var _regard: Vector2 = Vector2.ZERO       # lacet, tangage de la tête
var _sans_souris: float = 1.0


static func creer(parent: Node3D, p_id: String, position_depart: Vector3, rotation_y: float) -> Voiture:
	var v := Voiture.new()
	v.id = p_id
	v.collision_layer = Construction.COUCHE_MONDE
	v.collision_mask = Construction.COUCHE_MONDE
	v.add_to_group("voitures_joueur")
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(1.9, 1.1, 3.6)
	forme.shape = boite
	forme.position = Vector3(0, 0.75, 0)
	v.add_child(forme)
	var visuel := Node3D.new()
	v.add_child(visuel)
	v._visuel = visuel
	apparence(visuel, p_id)
	parent.add_child(v)
	v.global_position = position_depart
	v.rotation.y = rotation_y
	v.zone = Construction.zone_interaction(v, Vector3(2.1, 1.5, 3.8), Vector3(0, 0.8, 0), Textes.t("voiture.conduire"), 0.0, visuel)
	v.camera = Camera3D.new()
	v.camera.top_level = true
	v.camera.fov = 70.0
	v.add_child(v.camera)
	return v


## Modèle de la voiture, avec pièces dépareillées et fumée pour les moins chères.
static func apparence(parent: Node3D, p_id: String) -> void:
	var d: Dictionary = Equilibrage.VOITURES[p_id]
	Modeles.vehicule(parent, str(d["modele"]), Vector3.ZERO)
	if p_id == "tacot":
		# Portières, pare-chocs et capot dépareillés
		Construction.boite(parent, Vector3(0.04, 0.55, 0.8), Vector3(0.93, 0.78, 0.25), Color(0.2, 0.65, 0.25))
		Construction.boite(parent, Vector3(0.04, 0.55, 0.7), Vector3(-0.93, 0.78, -0.55), Color(0.95, 0.75, 0.1))
		Construction.boite(parent, Vector3(1.8, 0.26, 0.14), Vector3(0, 0.5, 1.93), Color(0.85, 0.15, 0.15))
		var arriere := Construction.boite(parent, Vector3(1.8, 0.24, 0.14), Vector3(0.05, 0.46, -1.93), Color(0.15, 0.35, 0.85))
		arriere.rotation_degrees.z = 7.0   # pare-chocs qui pend
		Construction.boite(parent, Vector3(0.7, 0.04, 0.6), Vector3(-0.35, 1.14, 1.3), Color(0.55, 0.4, 0.3))
	elif p_id == "occasion":
		Construction.boite(parent, Vector3(0.04, 0.7, 0.85), Vector3(1.03, 1.0, -0.2), Color(0.85, 0.35, 0.65))
		Construction.boite(parent, Vector3(1.9, 0.28, 0.14), Vector3(0, 0.52, -2.08), Color(0.2, 0.2, 0.22))
	elif p_id == "ferrari":
		# Carrosserie rouge : on repeint la caisse (les roues gardent leur couleur)
		for n: Node in parent.find_children("body*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).material_override = Construction.materiau(Color(0.85, 0.02, 0.02), 0.2)
		Construction.boite(parent, Vector3(1.7, 0.07, 0.4), Vector3(0, 1.28, -1.65), Color(0.85, 0.02, 0.02))
		for x: float in [-0.65, 0.65]:
			Construction.boite(parent, Vector3(0.08, 0.3, 0.12), Vector3(x, 1.12, -1.65), Color(0.1, 0.1, 0.12))
	if int(d["fumee"]) > 0:
		parent.add_child(_fumee(int(d["fumee"])))


static func _fumee(nombre: int) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.position = Vector3(-0.55, 0.45, -2.0)
	f.amount = nombre
	f.lifetime = 1.8
	var m := SphereMesh.new()
	m.radius = 0.1
	m.height = 0.2
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.25, 0.27, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	f.mesh = m
	f.direction = Vector3(0, 0.5, -1)
	f.spread = 25.0
	f.gravity = Vector3(0, 0.7, 0)
	f.initial_velocity_min = 0.4
	f.initial_velocity_max = 1.0
	f.scale_amount_min = 0.8
	f.scale_amount_max = 2.4
	return f


func vitesse_max() -> float:
	return vitesse_perso if vitesse_perso > 0.0 else float(Equilibrage.VOITURES[id]["vitesse"])


func demarrer_conduite() -> void:
	en_conduite = true
	conduite = self
	_ignorer_interaction = true   # la touche qui a ouvert la portière ne doit pas la refermer
	zone.actif = false
	_regard = Vector2.ZERO
	_appliquer_vue()
	_placer_camera(1.0)
	camera.make_current()


func arreter_conduite() -> void:
	en_conduite = false
	if conduite == self:
		conduite = null
	vitesse = 0.0
	zone.actif = true
	if _visuel != null:
		_visuel.visible = true
	if _habitacle != null:
		_habitacle.visible = false
	descendu.emit()


func _exit_tree() -> void:
	if conduite == self:
		conduite = null


## La voiture conduite, ou null.
static func en_cours() -> Voiture:
	return conduite if is_instance_valid(conduite) and conduite.en_conduite else null


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	var gaz := 0.0
	var volant := 0.0
	if en_conduite and not gele:
		gaz = Input.get_axis("reculer", "avancer")
		volant = Input.get_axis("droite", "gauche")
		if volant == 0.0:
			volant = Input.get_axis("regarder_droite", "regarder_gauche")
	var cible := gaz * vitesse_max() * (1.0 if gaz >= 0.0 else 0.4)
	var taux := acceleration if absf(cible) > absf(vitesse) and signf(cible) != -signf(vitesse) \
		else Equilibrage.VOITURE_FREINAGE
	vitesse = move_toward(vitesse, cible, taux * delta)
	if absf(vitesse) > 0.3:
		rotation.y += volant * deg_to_rad(Equilibrage.VOITURE_BRAQUAGE_DEG_S) * clampf(vitesse / 6.0, -1.0, 1.0) * delta
	var avant := global_transform.basis.z
	velocity.x = avant.x * vitesse
	velocity.z = avant.z * vitesse
	move_and_slide()
	if is_on_wall():
		vitesse = move_toward(vitesse, 0.0, 40.0 * delta)
	if en_conduite and (global_position.x > MondeJeu.route_est or global_position.x < MondeJeu.route_ouest):
		var sens := 1 if global_position.x > 0.0 else -1
		global_position.x = MondeJeu.route_est if sens > 0 else MondeJeu.route_ouest
		bout_de_route.emit(sens)


func _unhandled_input(event: InputEvent) -> void:
	if not en_conduite:
		return
	if event.is_action_pressed("vue"):
		vue_premiere = not vue_premiere
		_regard = Vector2.ZERO
		_appliquer_vue()
		_placer_camera(1.0)
		get_viewport().set_input_as_handled()
	elif vue_premiere and event is InputEventMouseMotion and Input.mouse_mode == Parametres.mode_souris_jeu():
		var m := event as InputEventMouseMotion
		var k := 0.0025 * Parametres.sensibilite_souris
		var sens_y := -1.0 if Parametres.inverser_y else 1.0
		_regard.x = clampf(_regard.x - m.screen_relative.x * k, -REGARD_LACET_MAX, REGARD_LACET_MAX)
		_regard.y = clampf(_regard.y - m.screen_relative.y * k * sens_y, -REGARD_TANGAGE_MAX, REGARD_TANGAGE_MAX)
		_sans_souris = 0.0


## Première personne : la carrosserie disparaît (on est dedans) au profit d'un tableau de bord, d'un volant et d'un toit.
func _appliquer_vue() -> void:
	if _visuel != null:
		_visuel.visible = not vue_premiere
	if vue_premiere and _habitacle == null:
		_habitacle = _construire_habitacle()
	if _habitacle != null:
		_habitacle.visible = vue_premiere
	camera.fov = 78.0 if vue_premiere else 70.0
	camera.near = 0.05 if vue_premiere else 0.1


func _construire_habitacle() -> Node3D:
	var h := Node3D.new()
	add_child(h)
	var sombre := Color(0.1, 0.1, 0.13)
	Construction.boite(h, Vector3(1.7, 0.16, 0.5), Vector3(0, 0.86, 0.85), sombre)                  # tableau de bord
	Construction.boite(h, Vector3(1.5, 0.05, 1.5), Vector3(0, 0.9, 1.8), Color(0.2, 0.2, 0.25))  # capot
	Construction.boite(h, Vector3(1.8, 0.06, 1.7), Vector3(0, 1.8, -0.15), Color(0.17, 0.17, 0.2)) # pavillon
	for x: float in [-0.92, 0.92]:
		Construction.boite(h, Vector3(0.07, 0.8, 0.09), Vector3(x, 1.35, 0.7), sombre).rotation.x = -0.45   # montants avant
	var volant := MeshInstance3D.new()
	var tore := TorusMesh.new()
	tore.inner_radius = 0.13
	tore.outer_radius = 0.19
	tore.rings = 12
	tore.ring_segments = 6
	volant.mesh = tore
	volant.material_override = Construction.materiau(Color(0.05, 0.05, 0.06))
	volant.position = Vector3(OEIL.x, 0.98, 0.62)
	volant.rotation = Vector3(deg_to_rad(-62.0), 0, 0)
	h.add_child(volant)
	volant.name = "Volant"
	Construction.boite(h, Vector3(0.18, 0.07, 0.03), Vector3(0, 1.6, 0.75), sombre)                # rétroviseur
	# Bas de portes et rétroviseurs extérieurs.
	for s: float in [-1.0, 1.0]:
		Construction.boite(h, Vector3(0.07, 0.22, 1.3), Vector3(s * 0.95, 0.85, 0.2), Color(0.14, 0.14, 0.18))
		Construction.boite(h, Vector3(0.08, 0.1, 0.16), Vector3(s * 1.08, 1.22, 0.92), sombre)                  # rétroviseur extérieur
	# Compteur sur le haut du tableau de bord : un cadran à plat et une aiguille qui suit la vitesse.
	Construction.cylindre(h, 0.13, 0.012, Vector3(-0.38, 0.945, 1.0), Color(0.82, 0.84, 0.88))
	var aiguille := Node3D.new()
	aiguille.name = "Aiguille"
	aiguille.position = Vector3(-0.38, 0.955, 1.0)
	h.add_child(aiguille)
	Construction.boite(aiguille, Vector3(0.012, 0.006, 0.11), Vector3(0, 0, 0.05), Color(0.9, 0.15, 0.1), 0.6)
	return h


func _process(delta: float) -> void:
	if not en_conduite:
		return
	_sans_souris += delta
	if _sans_souris > 0.8:
		_regard = _regard.move_toward(Vector2.ZERO, 2.2 * delta)   # la tête revient devant
	_placer_camera(1.0 - exp(-6.0 * delta))
	if _ignorer_interaction:
		_ignorer_interaction = Input.is_action_pressed("interagir") or Input.is_action_pressed("action_principale")
	elif Input.is_action_just_pressed("interagir") and absf(vitesse) < 3.0 and not gele:
		arreter_conduite()


func _placer_camera(poids: float) -> void:
	if vue_premiere:
		_placer_camera_conducteur()
		return
	var avant := global_transform.basis.z
	var voulu := global_position - avant * camera_recul + Vector3(0, camera_hauteur, 0)
	camera.global_position = camera.global_position.lerp(voulu, poids)
	camera.look_at(global_position + Vector3(0, 1.1, 0) + avant * 1.5)


## Première personne : l'œil du conducteur, la tête libre de tourner un peu (souris), qui revient devant.
func _placer_camera_conducteur() -> void:
	var base := global_transform.basis * Basis(Vector3.UP, PI) * Basis(Vector3.UP, _regard.x) * Basis(Vector3.RIGHT, _regard.y)
	camera.global_transform = Transform3D(base, global_transform * OEIL)
	# Le volant suit les touches.
	if _habitacle != null:
		var volant := _habitacle.get_node_or_null("Volant") as Node3D
		if volant != null:
			var braquage := Input.get_axis("droite", "gauche") if not gele else 0.0
			volant.rotation.z = lerpf(volant.rotation.z, braquage * 0.9, 0.2)
		var aiguille := _habitacle.get_node_or_null("Aiguille") as Node3D
		if aiguille != null:
			var part := clampf(absf(vitesse) / maxf(vitesse_max(), 1.0), 0.0, 1.0)
			aiguille.rotation.y = lerpf(aiguille.rotation.y, deg_to_rad(-130.0) + part * deg_to_rad(260.0), 0.2)
