extends Node
## Mesure des performances de la scène de jeu (V-Sync coupé) : images/s moyennes et appels de rendu.
## godot --path . --resolution 1920x1080 res://outils/perf.tscn

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Parametres.souris_distance = false   # non enregistré
	EtatJeu.demarrer_partie_temporaire()
	var m := EtatJeu.ecole()
	DebugEcole.inscrire(m, 6)
	m.confort.assign(Equilibrage.CONFORT.keys())
	var jeu: Node = (load("res://jeu/jeu.tscn") as PackedScene).instantiate()
	add_child(jeu)
	var total := 0.0
	var images := 0
	var appels := 0.0
	var vues := [[Vector3(0, 0.05, 7), 0.0], [Vector3(-3, 0.05, -3.6), 30.0], [Vector3(0, 0.05, 11), 180.0]]
	for vue: Array in vues:
		var j: Joueur = jeu.get("joueur")
		j.global_position = vue[0]
		j.rotation.y = deg_to_rad(float(vue[1]))
		for i in 60:
			await get_tree().process_frame
		var debut := Time.get_ticks_usec()
		for i in 200:
			await get_tree().process_frame
		total += (Time.get_ticks_usec() - debut) / 1e6
		images += 200
		appels += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("PERF : %.0f images/s (moyenne), %.0f appels de rendu" % [images / total, appels / vues.size()])
	get_tree().quit()
