class_name DecorPauses
extends RefCounted
## Salle de pause : la cigarette qui fume dans son cendrier (table basse) et la tasse de café
## fumante (sur le bar, près de la machine). Renvoie pour chacun {"racine", "zone"}.

## Positions pour un recul nul : on ajoute PlanNantes.HZ (l'accueil recule à partir de la 2e ville).
const POSITION_CENDRIER := Vector3(7.2, 0.0, 5.8)
const POSITION_TASSE := Vector3(11.15, 0.0, 5.3)


static func construire(parent: Node3D) -> Dictionary:
	return {"clope": _cendrier(parent), "cafe": _tasse(parent)}


static func _cendrier(parent: Node3D) -> Dictionary:
	var racine := Node3D.new()
	racine.position = POSITION_CENDRIER + Vector3(0, Modeles.taille_meuble("tableCoffee").y, PlanNantes.HZ)
	parent.add_child(racine)
	var visuel := Node3D.new()
	racine.add_child(visuel)
	Construction.cylindre(visuel, 0.1, 0.035, Vector3(0, 0.018, 0), Palette.METAL, 0.13)
	Construction.cylindre(visuel, 0.085, 0.006, Vector3(0, 0.038, 0), Color(0.25, 0.25, 0.27))
	# La cigarette, posée en travers du bord : filtre, papier, bout rouge
	var clope := Node3D.new()
	clope.position = Vector3(0.05, 0.07, 0.0)
	clope.rotation_degrees = Vector3(0, 25, 12)
	visuel.add_child(clope)
	Construction.boite(clope, Vector3(0.06, 0.022, 0.022), Vector3(0.07, 0, 0), Color(0.86, 0.55, 0.25))
	Construction.boite(clope, Vector3(0.12, 0.02, 0.02), Vector3(-0.02, 0, 0), Color(0.97, 0.97, 0.95))
	Construction.boite(clope, Vector3(0.018, 0.021, 0.021), Vector3(-0.089, 0, 0), Color(1.0, 0.35, 0.1), 3.0)
	_fumee(visuel, Vector3(-0.035, 0.085, 0.03), Color(0.85, 0.85, 0.88, 0.55))
	return {"racine": racine, "zone": Construction.zone_interaction(racine, Vector3(0.45, 0.3, 0.45),
		Vector3(0, 0.1, 0), Textes.t("action.clope"), 0.0, visuel)}


static func _tasse(parent: Node3D) -> Dictionary:
	var racine := Node3D.new()
	racine.position = POSITION_TASSE + Vector3(0, Modeles.taille_meuble("kitchenBar").y, PlanNantes.HZ)
	parent.add_child(racine)
	var visuel := Node3D.new()
	racine.add_child(visuel)
	Construction.cylindre(visuel, 0.12, 0.012, Vector3(0, 0.006, 0), Color.WHITE)
	Construction.cylindre(visuel, 0.055, 0.13, Vector3(0, 0.077, 0), Palette.DANGER, 0.07)
	Construction.cylindre(visuel, 0.058, 0.006, Vector3(0, 0.144, 0), Color(0.28, 0.16, 0.09))
	Construction.boite(visuel, Vector3(0.03, 0.07, 0.016), Vector3(0, 0.08, 0.085), Palette.DANGER)
	_fumee(visuel, Vector3(0, 0.17, 0), Color(1.0, 1.0, 1.0, 0.4))
	return {"racine": racine, "zone": Construction.zone_interaction(racine, Vector3(0.4, 0.35, 0.4),
		Vector3(0, 0.12, 0), Textes.t("action.cafe"), 0.0, visuel)}


static func _fumee(parent: Node3D, position: Vector3, couleur: Color) -> void:
	var f := CPUParticles3D.new()
	f.position = position
	f.amount = 10
	f.lifetime = 1.4
	var m := SphereMesh.new()
	m.radius = 0.012
	m.height = 0.024
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	f.mesh = m
	f.direction = Vector3.UP
	f.spread = 12.0
	f.gravity = Vector3(0, 0.08, 0)
	f.initial_velocity_min = 0.08
	f.initial_velocity_max = 0.16
	f.scale_amount_min = 0.7
	f.scale_amount_max = 1.8
	parent.add_child(f)
