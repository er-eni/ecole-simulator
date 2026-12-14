class_name ApercuMaison
extends SubViewportContainer
## La « photo » du catalogue du constructeur : la vraie maison, vue en 3D dans un petit écran, qui tourne
## lentement sur sa pelouse. Un monde 3D à part (les maisons du jeu ne sont pas touchées).

const TAILLE := Vector2i(400, 280)
const VITESSE_TOUR := 0.45
const FOV := 35.0

var _vue: SubViewport
var _pivot: Node3D
var _camera: Camera3D
var _id: String = ""


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(TAILLE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_vue = SubViewport.new()
	_vue.own_world_3d = true
	_vue.size = TAILLE
	_vue.msaa_3d = Viewport.MSAA_2X
	_vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vue)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.8, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 1.0)
	env.ambient_light_energy = 0.5
	var monde := WorldEnvironment.new()
	monde.environment = env
	_vue.add_child(monde)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-48.0, -35.0, 0.0)
	soleil.light_energy = 0.9
	soleil.shadow_enabled = true
	_vue.add_child(soleil)
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.far = 400.0
	_vue.add_child(_camera)
	_pivot = Node3D.new()
	_vue.add_child(_pivot)
	if _id != "":
		montrer(_id)


func _process(delta: float) -> void:
	if _pivot != null:
		_pivot.rotation.y = fmod(_pivot.rotation.y + delta * VITESSE_TOUR, TAU)


## Fait tourner la maison « id » devant l'objectif (sans effet si c'est déjà elle).
func montrer(id: String) -> void:
	if id == _id and _pivot != null and _pivot.get_child_count() > 0:
		return
	_id = id
	if _pivot == null or not ModelesMaisons.GABARITS.has(id):
		return
	for enfant in _pivot.get_children():
		enfant.queue_free()
		_pivot.remove_child(enfant)
	_pivot.rotation.y = 0.0
	var maison := ModelesMaisons.construire(_pivot, id, false)
	# On mesure la vraie maison (jardin, tours, toit…) pour la centrer sur le pivot et cadrer toute la vue.
	var boite := _boite(maison)
	var centre := boite.get_center()
	maison.position = Vector3(-centre.x, 0.0, -centre.z)
	var rayon := 0.5 * sqrt(boite.size.x * boite.size.x + boite.size.z * boite.size.z) + 0.5
	var ht := boite.end.y
	var pelouse := MeshInstance3D.new()
	var disque := CylinderMesh.new()
	disque.top_radius = rayon * 1.55
	disque.bottom_radius = rayon * 1.55
	disque.height = 0.4
	disque.radial_segments = 40
	pelouse.mesh = disque
	pelouse.material_override = Construction.materiau(Palette.PLANTE.darkened(0.1))
	pelouse.position = Vector3(0.0, -0.21, 0.0)
	_pivot.add_child(pelouse)
	# Caméra : assez loin pour voir toute la maison sous tous les angles.
	var distance := maxf(rayon * 2.4, ht * 2.7 + rayon * 0.6)
	var hauteur_visee := ht * 0.42
	var inclinaison := deg_to_rad(20.0)
	_camera.position = Vector3(0.0, hauteur_visee + sin(inclinaison) * distance, cos(inclinaison) * distance)
	_camera.look_at_from_position(_camera.position, Vector3(0.0, hauteur_visee, 0.0), Vector3.UP)
	_pivot.rotation.y = deg_to_rad(-25.0)


## Boîte englobante (dans le repère du pivot) de tous les volumes de la maison.
func _boite(racine: Node3D) -> AABB:
	var boite := AABB()
	var premier := true
	var pile: Array[Node] = [racine]
	while not pile.is_empty():
		var n: Node = pile.pop_back()
		pile.append_array(n.get_children())
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var b: AABB = _pivot.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
			boite = b if premier else boite.merge(b)
			premier = false
	return boite
