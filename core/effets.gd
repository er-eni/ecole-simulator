class_name Effets
extends RefCounted
## Effets visuels « arcade » réutilisables : rebonds, chiffres flottants, éclats.
## Tout le retour au joueur passe par le visuel (pas de son, cf. GDD §0).

static var _materiaux_eclats: Dictionary = {}


## Petit « squash & stretch » sur un nœud visuel (jamais sur un corps physique).
static func rebond(noeud: Node3D, force: float = 0.22) -> void:
	if not is_instance_valid(noeud):
		return
	if not noeud.has_meta("echelle_origine"):
		noeud.set_meta("echelle_origine", noeud.scale)
	var origine: Vector3 = noeud.get_meta("echelle_origine")
	if noeud.has_meta("tween_rebond"):
		var ancien: Tween = noeud.get_meta("tween_rebond")
		if ancien != null and ancien.is_valid():
			ancien.kill()
	var tw := noeud.create_tween()
	noeud.set_meta("tween_rebond", tw)
	tw.tween_property(noeud, "scale", origine * Vector3(1.0 + force, 1.0 - force, 1.0 + force), 0.06)
	tw.tween_property(noeud, "scale", origine * Vector3(1.0 - force * 0.5, 1.0 + force * 0.7, 1.0 - force * 0.5), 0.08)
	tw.tween_property(noeud, "scale", origine, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Apparition « pop » d'un objet (échelle 0 -> 1 avec dépassement).
static func apparition(noeud: Node3D, duree: float = 0.4) -> void:
	var cible := noeud.scale
	noeud.scale = Vector3.ONE * 0.01
	var tw := noeud.create_tween()
	tw.tween_property(noeud, "scale", cible, duree).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Chiffre flottant qui jaillit et s'efface (« +50 € », « +1 élève »).
static func nombre_flottant(parent: Node, position: Vector3, texte: String, couleur: Color, taille: int = 72) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var l := Label3D.new()
	l.text = texte
	l.font = StyleJeu.police_noire
	l.font_size = taille
	l.outline_size = 22
	l.modulate = couleur
	l.outline_modulate = Color(0.08, 0.06, 0.12, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.pixel_size = 0.0035
	l.render_priority = 10
	l.outline_render_priority = 9
	parent.add_child(l)
	l.global_position = position
	l.scale = Vector3.ONE * 0.2
	var arrivee := position + Vector3(randf_range(-0.25, 0.25), 1.0, randf_range(-0.1, 0.1))
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "global_position", arrivee, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.75)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.35).set_delay(0.75)
	tw.chain().tween_callback(l.queue_free)


## Gerbe de petits cubes colorés (pièces, confettis).
static func eclats(parent: Node, position: Vector3, couleur: Color, nombre: int = 18) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = nombre
	p.lifetime = 0.9
	p.mesh = _maillage_eclat(couleur)
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0.0, -11.0, 0.0)
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	parent.add_child(p)
	p.global_position = position
	p.emitting = true
	p.finished.connect(p.queue_free)


static func _maillage_eclat(couleur: Color) -> BoxMesh:
	var cle := couleur.to_html()
	if _materiaux_eclats.has(cle):
		return _materiaux_eclats[cle]
	var m := BoxMesh.new()
	m.size = Vector3(0.07, 0.07, 0.02)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	mat.emission_enabled = true
	mat.emission = couleur
	mat.emission_energy_multiplier = 0.5
	m.material = mat
	_materiaux_eclats[cle] = m
	return m
