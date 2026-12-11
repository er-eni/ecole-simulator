extends SceneTree
## Affiche la taille (AABB) des modèles importés, pour les placer à la bonne échelle.
## godot --headless --path . -s res://outils/mesurer_assets.gd -- dossier1 dossier2 …


func _initialize() -> void:
	for dossier in OS.get_cmdline_user_args():
		for f in DirAccess.get_files_at(dossier):
			if not f.ends_with(".glb"):
				continue
			var scene: PackedScene = load(dossier.path_join(f))
			if scene == null:
				continue
			var n := scene.instantiate()
			var boite := _aabb(n, Transform3D.IDENTITY)
			print("%-32s taille=(%.2f, %.2f, %.2f) min=(%.2f, %.2f, %.2f)" % [f, boite.size.x, boite.size.y, boite.size.z,
				boite.position.x, boite.position.y, boite.position.z])
			n.free()
	quit()


func _aabb(n: Node, t: Transform3D) -> AABB:
	var resultat := AABB()
	var premier := true
	var tn := t
	if n is Node3D:
		tn = t * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		resultat = tn * (n as MeshInstance3D).mesh.get_aabb()
		premier = false
	for c in n.get_children():
		var b := _aabb(c, tn)
		if b.size == Vector3.ZERO:
			continue
		if premier:
			resultat = b
			premier = false
		else:
			resultat = resultat.merge(b)
	return resultat
