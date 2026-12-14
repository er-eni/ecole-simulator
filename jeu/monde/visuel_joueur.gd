class_name VisuelJoueur
extends RefCounted
## Ce qu'on voit d'un autre joueur quand il est assommé (couché sur le dos, des étoiles tournent au-dessus de sa tête)
## ou protégé (bulle bleue qui pulse). Le dictionnaire « d » est celui de MondePartage (racine, perso, voiture…).


## L'objet d'un autre joueur, accroché à son personnage (« parent » regarde vers -z). Null s'il n'en a pas.
static func objet(parent: Node3D, id: String) -> Node3D:
	var n := Node3D.new()
	if Equilibrage.ARMES.has(id):
		n.position = Vector3(0.4, 0.74, -0.46)
		n.scale = Vector3.ONE * 1.8   # bien visible, même de loin
		Armurerie.modele_arme(n, id)
	elif id == "canne":
		n.position = Vector3(0.32, 0.82, -0.2)
		PorteCanne.modele(n)
	elif Equilibrage.MOBILITES.has(id):
		n.position = ObjetsEnMain.place_monture(id)
		BoutiqueMobilite.modele(n, id)
	else:
		n.free()
		return null
	parent.add_child(n)
	return n


## Règle l'état visuel d'un joueur distant d'après les drapeaux du serveur (Protocole.ETAT_*).
static func regler(d: Dictionary, drapeaux: int) -> void:
	_assomme(d, (drapeaux & Protocole.ETAT_ASSOMME) != 0)
	_protege(d, (drapeaux & Protocole.ETAT_PROTEGE) != 0)
	# Un joueur à terre lâche ce qu'il tenait.
	var tenu: Variant = d.get("objet_visuel")
	if tenu is Node3D and is_instance_valid(tenu):
		(tenu as Node3D).visible = not bool(d.get("assomme", false))


## À appeler à chaque image : les étoiles tournent, la bulle respire.
static func animer(d: Dictionary, temps: float) -> void:
	var etoiles: Variant = d.get("etoiles")
	if etoiles is Node3D and is_instance_valid(etoiles):
		(etoiles as Node3D).rotation.y = temps * 3.2
		(etoiles as Node3D).position.y = 0.78 + sin(temps * 5.0) * 0.05
	var bulle: Variant = d.get("bulle")
	if bulle is Node3D and is_instance_valid(bulle):
		var base: float = 1.8 if str(d["id_voiture"]) != "" else 1.0
		(bulle as Node3D).scale = Vector3.ONE * base * (1.0 + sin(temps * 4.0) * 0.04)


static func _assomme(d: Dictionary, actif: bool) -> void:
	if bool(d.get("assomme", false)) == actif:
		return
	d["assomme"] = actif
	var perso := d["perso"] as Personnage
	var modele := perso.modele
	# Couché sur le dos : le modèle bascule en arrière, un petit rebond à la chute.
	var tw := modele.create_tween()
	if actif:
		perso.animation_repos = "idle"
		tw.tween_property(modele, "rotation_degrees:x", -90.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(modele, "position:y", 0.2, 0.4)
		var etoiles := Node3D.new()
		etoiles.position = Vector3(0.0, 0.78, -1.45)   # au-dessus de la tête (le joueur est couché, la tête vers l'arrière)
		perso.add_child(etoiles)
		for i in 4:
			var a := TAU * float(i) / 4.0
			var etoile := Label3D.new()
			etoile.text = "★"
			etoile.font = StyleJeu.police_noire
			etoile.font_size = 90
			etoile.pixel_size = 0.004
			etoile.modulate = Color(1.0, 0.88, 0.2)
			etoile.outline_size = 8
			etoile.outline_modulate = Color(0.5, 0.3, 0.0)
			etoile.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			etoile.no_depth_test = true
			etoile.position = Vector3(cos(a), 0.0, sin(a)) * 0.45
			etoiles.add_child(etoile)
		d["etoiles"] = etoiles
	else:
		tw.tween_property(modele, "rotation_degrees:x", 0.0, 0.3)
		tw.parallel().tween_property(modele, "position:y", 0.0, 0.3)
		var etoiles: Variant = d.get("etoiles")
		if etoiles is Node and is_instance_valid(etoiles):
			(etoiles as Node).queue_free()
		d.erase("etoiles")


static func _protege(d: Dictionary, actif: bool) -> void:
	if bool(d.get("protege", false)) == actif:
		return
	d["protege"] = actif
	if actif:
		var bulle := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.15
		sphere.height = 2.3
		sphere.radial_segments = 20
		sphere.rings = 10
		bulle.mesh = sphere
		var matiere := StandardMaterial3D.new()
		matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		matiere.albedo_color = Color(0.4, 0.8, 1.0, 0.2)
		matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
		bulle.material_override = matiere
		bulle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bulle.position = Vector3(0.0, 0.95, 0.0)
		(d["racine"] as Node3D).add_child(bulle)
		d["bulle"] = bulle
	else:
		var bulle: Variant = d.get("bulle")
		if bulle is Node and is_instance_valid(bulle):
			(bulle as Node).queue_free()
		d.erase("bulle")