class_name Explosion
extends RefCounted
## Une explosion (boule de feu, éclat de lumière, débris, flammes et fumée) qui disparaît toute seule. Sert à la tour
## du casino et aux véhicules qui se percutent.


static func creer(parent: Node3D, point: Vector3, rayon: float) -> Node3D:
	var effet := Node3D.new()
	effet.position = point
	parent.add_child(effet)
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
	effet.add_child(particules(Color(0.3, 0.3, 0.36), 0.8, 50, 2.6, Vector2(12.0, 26.0), Vector3(0, -22.0, 0), true))
	effet.add_child(particules(Color(1.0, 0.42, 0.05), 1.2, 40, 1.4, Vector2(5.0, 14.0), Vector3(0, 3.0, 0), true))
	effet.add_child(particules(Color(0.45, 0.43, 0.42), 1.8, 30, 4.5, Vector2(3.0, 8.0), Vector3(0, 0.8, 0), true))
	var t := effet.create_tween()
	t.tween_property(boule, "scale", Vector3.ONE * rayon, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(lumiere, "light_energy", 0.0, 1.2)
	t.tween_property(matiere, "albedo_color", Color(0.5, 0.15, 0.05, 0.0), 0.6)
	t.tween_interval(4.0)
	t.tween_callback(effet.queue_free)
	return effet


static func particules(couleur: Color, taille: float, nombre: int, duree: float, vitesses: Vector2, gravite: Vector3,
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
