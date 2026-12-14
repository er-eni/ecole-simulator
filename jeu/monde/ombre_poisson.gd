class_name OmbrePoisson
extends Node3D
## Un poisson vu à travers l'eau : une ombre qui se promène dans le lac. Sa taille annonce la prise. Quand on lui
## présente le bouchon, il s'approche, le tâte quelques fois, puis mord (c'est là qu'il faut ferrer).
## Repère : celui du lac (le centre est en (0, 0)). Le nez de l'ombre pointe vers -z.

signal touche   # un petit coup dans le bouchon
signal mord     # la vraie touche

enum Humeur {NAGE, APPROCHE, GRIGNOTE, MORD, FUITE}

## La prise qui nage là : {id, kg}.
var prise: Dictionary = {}
var humeur: Humeur = Humeur.NAGE
var longueur: float = 0.8
var rayon_nage: float = 7.0

var _appat: Vector3 = Vector3.ZERO
var _but: Vector3 = Vector3.ZERO
var _cap: float = 0.0
var _attente: float = 0.0
var _coups: int = 0
var _fondu: float = 0.0
var _phase: float = 0.0
var _queue: Node3D
var _matiere: StandardMaterial3D
var _hasard := RandomNumberGenerator.new()


static func creer(parent: Node3D, p_prise: Dictionary, p_rayon: float, graine: int) -> OmbrePoisson:
	var o := OmbrePoisson.new()
	o.prise = p_prise
	o.rayon_nage = p_rayon
	o._hasard.seed = graine
	o.longueur = taille(float(p_prise["kg"]))
	parent.add_child(o)
	o._dessiner()
	o.position = o._point_au_hasard()
	o._but = o._point_au_hasard()
	o._cap = o._hasard.randf() * TAU
	return o


## Longueur de l'ombre pour un poisson de ce poids.
static func taille(kg: float) -> float:
	return clampf(0.45 + pow(maxf(kg, 0.01), 0.33) * 0.32, 0.6, 2.2)


func _dessiner() -> void:
	_matiere = StandardMaterial3D.new()
	_matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_matiere.albedo_color = Color(0.01, 0.05, 0.1, 0.0)
	var corps := _ellipse(self, Vector3(longueur * 0.34, 0.006, longueur), Vector3.ZERO)
	corps.name = "Corps"
	_queue = Node3D.new()
	_queue.position = Vector3(0, 0, longueur * 0.45)
	add_child(_queue)
	_ellipse(_queue, Vector3(longueur * 0.3, 0.005, longueur * 0.2), Vector3(0, 0, longueur * 0.12))
	for s: float in [-1.0, 1.0]:   # nageoires
		var n := _ellipse(self, Vector3(longueur * 0.24, 0.004, longueur * 0.1), Vector3(s * longueur * 0.19, 0, -longueur * 0.08))
		n.rotation.y = -s * 0.6


func _ellipse(parent: Node3D, dimensions: Vector3, pos: Vector3) -> MeshInstance3D:
	var forme := CylinderMesh.new()
	forme.top_radius = 0.5
	forme.bottom_radius = 0.5
	forme.height = 1.0
	forme.radial_segments = 14
	forme.rings = 0
	var m := MeshInstance3D.new()
	m.mesh = forme
	m.material_override = _matiere
	m.scale = dimensions
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 70.0
	parent.add_child(m)
	return m


func _point_au_hasard() -> Vector3:
	var a := _hasard.randf() * TAU
	var r := sqrt(_hasard.randf()) * rayon_nage
	return Vector3(sin(a) * r, position.y if position.y != 0.0 else LacEcole.OMBRE_Y, cos(a) * r)


func libre() -> bool:
	return humeur == Humeur.NAGE


## Le bouchon est posé là (repère du lac) : il vient voir.
func approcher(appat: Vector3) -> void:
	_appat = Vector3(appat.x, position.y, appat.z)
	humeur = Humeur.APPROCHE


## La ligne est remontée ou le poisson effrayé : il file et disparaît.
func fuir() -> void:
	if humeur == Humeur.FUITE:
		return
	var loin := position - _appat
	loin.y = 0.0
	_cap = atan2(-loin.x, -loin.z)
	humeur = Humeur.FUITE


## La ligne s'en va sans l'avoir dérangé : il reprend sa promenade.
func oublier() -> void:
	if humeur != Humeur.FUITE:
		humeur = Humeur.NAGE
		_but = _point_au_hasard()


## Où se trouve son museau.
func museau() -> Vector3:
	return position + Vector3(-sin(_cap), 0, -cos(_cap)) * longueur * 0.5


func _process(delta: float) -> void:
	avancer(delta)


func avancer(delta: float) -> void:
	_phase += delta
	var vitesse := 0.0
	var opacite := 0.55
	match humeur:
		Humeur.NAGE:
			if position.distance_to(_but) < 0.5:
				_but = _point_au_hasard()
				_attente = _hasard.randf_range(0.0, 1.5)
			_attente -= delta
			vitesse = 0.25 if _attente > 0.0 else 0.8
			_tourner(_but, delta, 2.0)
		Humeur.APPROCHE:
			_tourner(_appat, delta, 5.0)
			var reste := position.distance_to(_appat) - longueur * 0.5
			vitesse = clampf(reste * 1.6, 0.35, 1.8)
			if reste <= 0.08:
				humeur = Humeur.GRIGNOTE
				_coups = _hasard.randi_range(0, Equilibrage.PECHE_COUPS_MAX)
				_attente = _hasard.randf_range(0.5, 1.0)
		Humeur.GRIGNOTE:
			_tourner(_appat, delta, 5.0)
			_attente -= delta
			if _attente <= 0.0:
				if _coups <= 0:
					humeur = Humeur.MORD
					mord.emit()
				else:
					_coups -= 1
					_attente = _hasard.randf_range(Equilibrage.PECHE_COUP_MIN_S, Equilibrage.PECHE_COUP_MAX_S)
					touche.emit()
		Humeur.MORD:
			_tourner(_appat, delta, 8.0)
		Humeur.FUITE:
			vitesse = 4.5
			_fondu += delta
			opacite = maxf(0.55 - _fondu * 0.7, 0.0)
			if _fondu > 0.9:
				queue_free()
	var suivant := position + Vector3(-sin(_cap), 0, -cos(_cap)) * vitesse * delta
	if Vector2(suivant.x, suivant.z).length() <= rayon_nage + 0.4:
		position = suivant
	rotation.y = _cap
	_queue.rotation.y = sin(_phase * (4.0 + vitesse * 6.0)) * 0.45
	_matiere.albedo_color.a = move_toward(_matiere.albedo_color.a, opacite, delta * 0.8)


func _tourner(vers: Vector3, delta: float, agilite: float) -> void:
	var d := vers - position
	if Vector2(d.x, d.z).length_squared() > 0.0001:
		_cap = lerp_angle(_cap, atan2(-d.x, -d.z), 1.0 - exp(-agilite * delta))
