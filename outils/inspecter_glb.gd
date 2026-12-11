extends SceneTree
## Affiche l'arborescence d'un GLB et ses animations (aide au développement).
## godot --headless --path . -s res://outils/inspecter_glb.gd -- res://chemin.glb


func _initialize() -> void:
	for chemin in OS.get_cmdline_user_args():
		var scene := load(chemin) as PackedScene
		var racine := scene.instantiate()
		print("== ", chemin)
		_afficher(racine, 0)
		for ap: Node in racine.find_children("*", "AnimationPlayer", true, false):
			print("  animations (", racine.get_path_to(ap), ") : ", (ap as AnimationPlayer).get_animation_list())
		racine.free()
	quit()


func _afficher(n: Node, niveau: int) -> void:
	var info := ""
	if n is Node3D:
		info = " pos=%s rot=%s scale=%s" % [(n as Node3D).position, (n as Node3D).rotation_degrees, (n as Node3D).scale]
	print("  ".repeat(niveau + 1), n.name, " <", n.get_class(), ">", info)
	if niveau < 4:
		for c in n.get_children():
			_afficher(c, niveau + 1)
