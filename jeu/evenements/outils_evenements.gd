class_name OutilsEvenements
extends RefCounted
## Petits morceaux communs aux scènes des contrats du téléphone : feu, drapeaux, véhicules repeints, traits de balle.

const COULEUR_FEU := Color(1.0, 0.55, 0.1)


## Repeint la carrosserie d'un véhicule du kit (les roues et vitres gardent leur couleur).
static func peindre(visuel: Node3D, couleur: Color) -> void:
	for n: Node in visuel.find_children("body*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = Construction.materiau(couleur, 0.35)


## Direction (lacet) pour regarder de « a » vers « b » : les modèles regardent vers +z.
static func cap_vers(a: Vector3, b: Vector3) -> float:
	return atan2(b.x - a.x, b.z - a.z)


## Un feu : flammes, lueur qui vacille. Renvoie le nœud (à libérer pour l'éteindre).
static func feu(parent: Node3D, position: Vector3, echelle: float = 1.0) -> Node3D:
	var racine := Node3D.new()
	racine.position = position
	parent.add_child(racine)
	var flammes := CPUParticles3D.new()
	flammes.amount = 18
	flammes.lifetime = 0.9
	flammes.direction = Vector3.UP
	flammes.spread = 18.0
	flammes.initial_velocity_min = 1.0 * echelle
	flammes.initial_velocity_max = 2.2 * echelle
	flammes.gravity = Vector3(0, 1.2, 0)
	flammes.scale_amount_min = 0.5 * echelle
	flammes.scale_amount_max = 1.0 * echelle
	var maille := SphereMesh.new()
	maille.radius = 0.24
	maille.height = 0.48
	maille.radial_segments = 6
	maille.rings = 3
	maille.material = Construction.materiau(Color(1.0, 0.38, 0.05), 0.9, 1.4)
	flammes.mesh = maille
	flammes.color_ramp = _degrade_feu()
	flammes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	racine.add_child(flammes)
	var fumee := CPUParticles3D.new()
	fumee.amount = 5
	fumee.lifetime = 1.8
	fumee.position.y = 0.9 * echelle
	fumee.direction = Vector3.UP
	fumee.spread = 12.0
	fumee.initial_velocity_min = 1.2
	fumee.initial_velocity_max = 1.8
	fumee.gravity = Vector3(0.3, 0.6, 0)
	var maille_fumee := SphereMesh.new()
	maille_fumee.radius = 0.18
	maille_fumee.height = 0.36
	maille_fumee.radial_segments = 6
	maille_fumee.rings = 3
	maille_fumee.material = Construction.materiau(Color(0.28, 0.28, 0.3, 0.55), 1.0)
	fumee.mesh = maille_fumee
	fumee.scale_amount_min = 0.6
	fumee.scale_amount_max = 1.6
	fumee.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	racine.add_child(fumee)
	var lueur := OmniLight3D.new()
	lueur.light_color = COULEUR_FEU
	lueur.light_energy = 1.4
	lueur.omni_range = 6.0
	lueur.position.y = 0.8 * echelle
	lueur.shadow_enabled = false
	racine.add_child(lueur)
	var tw := lueur.create_tween().set_loops()
	tw.tween_property(lueur, "light_energy", 0.7, 0.18)
	tw.tween_property(lueur, "light_energy", 1.5, 0.22)
	return racine


static func _degrade_feu() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.2, 1.0))
	g.set_color(1, Color(0.9, 0.15, 0.05, 0.0))
	return g


## Un drapeau sur sa hampe : tissu de « couleur », motif « motif » (étoile, bande, rond, ou "") et texte facultatif.
static func drapeau(parent: Node3D, position: Vector3, couleur: Color, motif: String, texte: String = "", lacet: float = 0.0) -> Node3D:
	var racine := Node3D.new()
	racine.position = position
	racine.rotation.y = lacet
	parent.add_child(racine)
	Construction.cylindre(racine, 0.05, 4.4, Vector3(0, 2.2, 0), Color(0.75, 0.75, 0.78))
	var toile := Node3D.new()
	toile.position = Vector3(0.0, 3.55, 0.0)
	toile.scale = Vector3.ONE * 1.5
	racine.add_child(toile)
	Construction.boite(toile, Vector3(1.5, 0.95, 0.03), Vector3(0.78, 0, 0), couleur)
	match motif:
		"etoile":
			Construction.boite(toile, Vector3(0.42, 0.42, 0.04), Vector3(0.78, 0, 0), Color(1.0, 0.85, 0.15))
			var diagonale := Construction.boite(toile, Vector3(0.42, 0.42, 0.045), Vector3(0.78, 0, 0), Color(1.0, 0.85, 0.15))
			diagonale.rotation.z = PI * 0.25
		"bande":
			Construction.boite(toile, Vector3(1.5, 0.28, 0.04), Vector3(0.78, 0, 0), Color(0.05, 0.05, 0.07))
		"rond":
			var rond := Construction.cylindre(toile, 0.3, 0.04, Vector3(0.78, 0, 0), Color(1, 1, 1))
			rond.rotation.x = PI * 0.5
		"croix":
			for angle: float in [PI * 0.25, -PI * 0.25]:
				Construction.boite(toile, Vector3(0.9, 0.16, 0.04), Vector3(0.78, 0, 0), Color(1.0, 1.0, 1.0)).rotation.z = angle
	if texte != "":
		var l := Label3D.new()
		l.text = texte
		l.font = StyleJeu.police_noire
		l.font_size = 40
		l.pixel_size = 0.004
		l.modulate = Color(1, 1, 1)
		l.outline_size = 8
		l.outline_modulate = Color(0.05, 0.05, 0.08)
		l.position = Vector3(0.78, -0.62, 0.03)
		toile.add_child(l)
	# Le drapeau flotte doucement.
	var tw := toile.create_tween().set_loops()
	tw.tween_property(toile, "rotation:y", 0.18, 1.1 + randf() * 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(toile, "rotation:y", -0.12, 1.1 + randf() * 0.5).set_trans(Tween.TRANS_SINE)
	return racine


## Une pancarte sur deux piquets.
static func banderole(parent: Node3D, position: Vector3, largeur: float, texte: String, couleur: Color, lacet: float = 0.0) -> Node3D:
	var racine := Node3D.new()
	racine.position = position
	racine.rotation.y = lacet
	parent.add_child(racine)
	for x: float in [-largeur * 0.5, largeur * 0.5]:
		Construction.cylindre(racine, 0.05, 2.2, Vector3(x, 1.1, 0), Color(0.5, 0.35, 0.2))
	Construction.boite(racine, Vector3(largeur, 0.8, 0.05), Vector3(0, 1.8, 0), couleur)
	var l := Label3D.new()
	l.text = texte
	l.font = StyleJeu.police_noire
	l.font_size = 52
	l.pixel_size = 0.0045
	l.outline_size = 10
	l.outline_modulate = Color(0.05, 0.05, 0.08)
	l.position = Vector3(0, 1.8, 0.04)
	racine.add_child(l)
	return racine


## Un trait lumineux entre deux points (balle), qui disparaît vite. Pas de son dans le jeu : tout passe par le visuel.
static func trait_de_balle(parent: Node, depart: Vector3, arrivee: Vector3) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var longueur := depart.distance_to(arrivee)
	if longueur < 0.3:
		return
	var t := Construction.boite(parent as Node3D, Vector3(0.02, 0.02, longueur), Vector3.ZERO, Color(1.0, 0.8, 0.3), 3.0)
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.look_at_from_position((depart + arrivee) * 0.5, arrivee)
	parent.get_tree().create_timer(0.07).timeout.connect(t.queue_free)


## Un personnage qui tombe : animation de chute, puis il disparaît.
static func faire_tomber(p: Personnage, delai: float = 3.0) -> void:
	if not is_instance_valid(p):
		return
	p.arreter()
	p.masquer_bulle()
	p.animation_repos = "die"
	p.animation_automatique()
	if p.animations != null and p.animations.has_animation("die"):
		p.animations.play("die")
	else:
		p.rotation.x = -PI * 0.5
	p.get_tree().create_timer(delai).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())
