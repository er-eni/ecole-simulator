class_name Construction
extends RefCounted
## Outils de construction procédurale (boîtes, cylindres, matériaux partagés) pour les
## décors simples et les objets absents des packs d'assets CC0.

const COUCHE_MONDE := 1

static var _materiaux: Dictionary = {}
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
