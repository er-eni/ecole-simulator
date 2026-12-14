class_name Construction
extends RefCounted
## Outils de construction procédurale (boîtes, cylindres, matériaux partagés) pour les
## décors simples et les objets absents des packs d'assets CC0.

const COUCHE_MONDE := 1
## Dessus de toit où un aéronef peut se poser : couche physique 5 (en plus de COUCHE_MONDE pour qu'on puisse y marcher).
const COUCHE_TOIT := 16

const _SHADER_VERRE := preload("res://jeu/verre.gdshader")
const _SHADER_VERRE_PLEIN := preload("res://jeu/verre_plein.gdshader")

static var _materiaux: Dictionary = {}
static var _verres: Dictionary = {}
## Maillages partagés par dimensions : le moteur regroupe alors les objets identiques.
static var _maillages: Dictionary = {}


## Matériau standard partagé (mis en cache par couleur/rugosité/émission).
static func materiau(couleur: Color, rugosite: float = 0.85, emission: float = 0.0) -> StandardMaterial3D:
	var cle := "%s_%.2f_%.2f" % [couleur.to_html(), rugosite, emission]
	if _materiaux.has(cle):
		return _materiaux[cle]
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.roughness = rugosite
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = couleur
		m.emission_energy_multiplier = emission
	_materiaux[cle] = m
	return m


## Verre partagé : transparent, ou « plein » (vitre posée sur un mur, qui simule une pièce derrière).
static func materiau_verre(plein: bool = false) -> ShaderMaterial:
	if not _verres.has(plein):
		var m := ShaderMaterial.new()
		m.shader = _SHADER_VERRE_PLEIN if plein else _SHADER_VERRE
		# Avant les textes et les effets transparents : une enseigne derrière une vitre reste lisible.
		m.render_priority = -1
		m.set_shader_parameter("ciel_haut", Ambiance.CIEL_HAUT)
		m.set_shader_parameter("horizon", Ambiance.CIEL_HORIZON)
		_verres[plein] = m
	return _verres[plein]


## Les reflets des vitres suivent le ciel de l'heure (voir CycleJour).
static func eclairer_verres(ciel_haut: Color, horizon: Color, clarte: float) -> void:
	for plein: bool in [false, true]:
		var m := materiau_verre(plein)
		m.set_shader_parameter("ciel_haut", ciel_haut)
		m.set_shader_parameter("horizon", horizon)
		m.set_shader_parameter("clarte", clarte)


## Une vitre (boîte fine sans collision, sans ombre : le soleil passe).
static func vitre(parent: Node3D, taille: Vector3, position: Vector3, plein: bool = false) -> MeshInstance3D:
	var mi := boite(parent, taille, position, Color.WHITE)
	mi.material_override = materiau_verre(plein)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Mur visuel percé, dans le repère de « parent » : de x1 à x2, de y1 à y2, épaisseur sur z. « trous » : rectangles
## (x, y, largeur, hauteur) entièrement dans le mur et qui ne se chevauchent pas en x. La collision reste à l'appelant.
static func mur_perce(parent: Node3D, x1: float, x2: float, y1: float, y2: float, epaisseur: float,
		trous: Array[Rect2], couleur: Color, z: float = 0.0) -> void:
	var tries := trous.duplicate()
	tries.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
	var curseur := x1
	for t: Rect2 in tries:
		_pan(parent, curseur, t.position.x, y1, y2, epaisseur, couleur, z)
		_pan(parent, t.position.x, t.end.x, y1, t.position.y, epaisseur, couleur, z)
		_pan(parent, t.position.x, t.end.x, t.end.y, y2, epaisseur, couleur, z)
		curseur = t.end.x
	_pan(parent, curseur, x2, y1, y2, epaisseur, couleur, z)


static func _pan(parent: Node3D, x1: float, x2: float, y1: float, y2: float, epaisseur: float, couleur: Color, z: float) -> void:
	if x2 - x1 > 0.005 and y2 - y1 > 0.005:
		boite(parent, Vector3(x2 - x1, y2 - y1, epaisseur), Vector3((x1 + x2) * 0.5, (y1 + y2) * 0.5, z), couleur)


## Vitre, cadre et meneau dans une ouverture de mur_perce.
static func fenetre(parent: Node3D, trou: Rect2, epaisseur: float, cadre: Color) -> void:
	var c := trou.get_center()
	vitre(parent, Vector3(trou.size.x, trou.size.y, 0.03), Vector3(c.x, c.y, 0))
	var p := epaisseur + 0.04
	for x: float in [trou.position.x, trou.end.x]:
		boite(parent, Vector3(0.08, trou.size.y + 0.08, p), Vector3(x, c.y, 0), cadre)
	for y: float in [trou.position.y, trou.end.y]:
		boite(parent, Vector3(trou.size.x + 0.08, 0.08, p), Vector3(c.x, y, 0), cadre)
	boite(parent, Vector3(0.05, trou.size.y, 0.06), Vector3(c.x, c.y, 0), cadre)


## Boîte visuelle sans collision. « position » = centre de la boîte.
static func boite(parent: Node3D, taille: Vector3, position: Vector3, couleur: Color,
		emission: float = 0.0, nom: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cle := "b%s" % taille
	if not _maillages.has(cle):
		var bm := BoxMesh.new()
		bm.size = taille
		_maillages[cle] = bm
	mi.mesh = _maillages[cle]
	# Les petits objets ne projettent pas d'ombre (coût sans effet visible).
	if maxf(taille.x, maxf(taille.y, taille.z)) < 0.5:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = materiau(couleur, 0.85, emission)
	mi.position = position
	if nom != "":
		mi.name = nom
	parent.add_child(mi)
	return mi


## Cylindre visuel (pieds de table, plantes…).
static func cylindre(parent: Node3D, rayon: float, hauteur: float, position: Vector3, couleur: Color,
		rayon_haut: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = rayon
	cm.top_radius = rayon if rayon_haut < 0.0 else rayon_haut
	cm.height = hauteur
	cm.radial_segments = 12
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = materiau(couleur)
	mi.position = position
	parent.add_child(mi)
	return mi


## Sphère visuelle.
static func sphere(parent: Node3D, rayon: float, position: Vector3, couleur: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rayon
	sm.height = rayon * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = materiau(couleur)
	mi.position = position
	parent.add_child(mi)
	return mi


## Collision en boîte sur la couche « monde » (murs, mobilier).
static func collision_boite(parent: Node3D, taille: Vector3, position: Vector3) -> StaticBody3D:
	var corps := StaticBody3D.new()
	corps.collision_layer = COUCHE_MONDE
	corps.collision_mask = 0
	corps.position = position
	var forme := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = taille
	forme.shape = bs
	corps.add_child(forme)
	parent.add_child(corps)
	return corps


## Dalle de toit solide sur laquelle on marche et où un aéronef peut se poser (rayon de l'aéronef sur COUCHE_TOIT).
static func toit_posable(parent: Node3D, taille: Vector3, position: Vector3, couleur: Color) -> MeshInstance3D:
	var corps := collision_boite(parent, taille, position)
	corps.collision_layer = COUCHE_MONDE | COUCHE_TOIT
	corps.add_to_group("toit_posable")
	return boite(parent, taille, position, couleur)


## Boîte visuelle + collision.
static func boite_solide(parent: Node3D, taille: Vector3, position: Vector3, couleur: Color) -> MeshInstance3D:
	collision_boite(parent, taille, position)
	return boite(parent, taille, position, couleur)


## Zone d'interaction (légèrement plus grande que l'objet pour être facile à viser).
static func zone_interaction(parent: Node3D, taille: Vector3, position: Vector3, texte: String,
		duree: float = 0.0, visuel: Node3D = null) -> Interactif:
	var z := Interactif.new()
	z.texte_action = texte
	z.duree_maintien = duree
	z.visuel = visuel
	z.position = position
	var forme := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = taille + Vector3.ONE * 0.1
	forme.shape = bs
	z.add_child(forme)
	parent.add_child(z)
	return z
