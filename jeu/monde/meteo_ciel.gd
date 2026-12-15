class_name MeteoCiel
extends Node3D
## Applique le temps qu'il fait (voir Meteo) : averse de gouttes qui suit la caméra quand on est dehors, et le vent, que lisent
## les aéronefs et le parachute. Le ciel, la brume et la lumière sont réglés par CycleJour d'après `actuelle`.

## Le temps courant (rafraîchi chaque seconde) et son vent dans le repère de la scène.
static var actuelle: Dictionary = Meteo.bloc(0)
static var vent_scene: Vector3 = Vector3.ZERO
## Un temps imposé (captures d'écran, essais) : vide = le vrai temps.
static var forcee: Dictionary = {}

var _pluie: CPUParticles3D
var _depuis: float = 1.0
var _dehors: bool = true


func _ready() -> void:
	name = "MeteoCiel"
	rafraichir()
	_pluie = CPUParticles3D.new()
	_pluie.amount = 900
	_pluie.lifetime = 0.9
	_pluie.local_coords = false
	_pluie.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_pluie.emission_box_extents = Vector3(30.0, 0.2, 30.0)
	_pluie.direction = Vector3(0, -1, 0)
	_pluie.spread = 2.0
	_pluie.initial_velocity_min = 22.0
	_pluie.initial_velocity_max = 26.0
	_pluie.gravity = Vector3(0, -6.0, 0)
	_pluie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var goutte := BoxMesh.new()
	goutte.size = Vector3(0.012, 0.55, 0.012)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.85, 1.0, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	goutte.material = m
	_pluie.mesh = goutte
	_pluie.emitting = false
	add_child(_pluie)


## Relit le temps et le vent.
static func rafraichir() -> void:
	actuelle = forcee if not forcee.is_empty() else Meteo.maintenant()
	var v: Vector2 = actuelle["vent"]
	vent_scene = MondeJeu.vers_local(Vector3(v.x, 0.0, v.y)) - MondeJeu.vers_local(Vector3.ZERO)


func _process(delta: float) -> void:
	_depuis += delta
	if _depuis < 1.0:
		_suivre_la_camera()
		return
	_depuis = 0.0
	rafraichir()
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var depart := camera.global_position
		var q := PhysicsRayQueryParameters3D.create(depart, depart + Vector3(0, 40.0, 0), Construction.COUCHE_MONDE)
		_dehors = get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	_pluie.emitting = float(actuelle["pluie"]) > 0.12 and _dehors
	_pluie.gravity = Vector3(vent_scene.x * 0.6, -6.0, vent_scene.z * 0.6)
	_suivre_la_camera()


func _suivre_la_camera() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_pluie.global_position = camera.global_position + Vector3(0, 12.0, 0)
