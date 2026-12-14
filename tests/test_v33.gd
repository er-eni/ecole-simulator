extends "res://tests/cas_de_test.gd"
## v0.33 : se poser sur les toits, héliport du palace, intérieurs nobles, soute de l'avion de transport et largage.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()
	MondeJeu.regler_solo()


func _monde() -> Node3D:
	var racine := Node3D.new()
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(racine)
	return racine


func test_soute_geometrie() -> void:
	verifier(Soute.a_soute("avion_gros") and not Soute.a_soute("jet_gros"), "seul l'avion de transport a une soute")
	verifier(Soute.dedans(Vector3(0, 2.0, 2.0)), "debout dans la soute")
	verifier(Soute.dedans(Vector3(0, 1.0, 8.5)), "sur la rampe")
	verifier(not Soute.dedans(Vector3(0, 0.0, 12.5)), "au bout de la rampe : dehors")
	verifier(not Soute.dedans(Vector3(0, 1.0, 12.0)), "dans le vide derrière la rampe : dehors")
	verifier(not Soute.dedans(Vector3(4.0, 2.0, 2.0)), "sur l'aile : dehors")
	verifier(not Soute.dedans(Vector3(0, 8.0, 2.0)), "au-dessus de l'appareil : dehors")


func test_pilote_auto_decolle_et_monte() -> void:
	var racine := _monde()
	var a := Aeronef.creer(racine, "avion_gros", null)
	a.poser(Vector3.ZERO, 0.0)
	a._auto = true
	var decolle := false
	var haut := 0.0
	for i in 60 * 140:
		a._vol_auto(1.0 / 60.0)
		if not a.au_sol:
			decolle = true
		haut = maxf(haut, a.position.y)
	verifier(decolle, "le pilote automatique décolle")
	verifier(haut > Aeronef.ALT_LARGAGE * 0.8, "et monte à l'altitude de largage (%.0f m)" % haut)
	verifier(not a.au_sol and a.position.y < Aeronef.ALT_LARGAGE * 1.3, "puis se stabilise sans s'écraser")
	a._auto = false
	racine.free()


func test_sans_poste_pas_de_largage() -> void:
	var racine := _monde()
	var a := Aeronef.creer(racine, "avion", null)
	verifier(not a._peut_larguer(), "un petit avion n'a pas de largage")
	var b := Aeronef.creer(racine, "avion_gros", null)
	verifier(not b._peut_larguer(), "sans joueur dans la soute, rien à larguer")
	racine.free()


func test_surface_sans_toit_est_le_sol() -> void:
	var racine := _monde()
	var a := Aeronef.creer(racine, "avion", null)
	a.poser(Vector3(500, 0, 500), 0.0)
	verifier_egal(a._chercher_sol(), Aeronef.SOL_Y, "pas de toit sous l'appareil : le sol")
	racine.free()


func test_palace_heliport_et_acces() -> void:
	verifier(InterieurMaison.acces_toit("palace") and not InterieurMaison.acces_toit("chateau"), "seul le palace donne sur le toit")
	var trou := InterieurMaison.trou_toit("palace")
	verifier(trou.position.x <= -13.4 and trou.size.x >= 1.9, "le trou de l'escalier est contre le mur de gauche")
	var racine := _monde()
	ModelesMaisons.construire(racine, "palace", true)
	var toits := racine.get_tree().get_nodes_in_group("toit_posable")
	var nb := 0
	for t: Node in toits:
		if racine.is_ancestor_of(t):
			nb += 1
	verifier(nb >= 3, "le toit-terrasse est fait de dalles posables (%d)" % nb)
	racine.free()


func test_interieurs_nobles_ont_des_cloisons() -> void:
	for id: String in InterieurNoble.NOBLES:
		var racine := _monde()
		var res := InterieurMaison.construire(racine, id, true)
		var maison := res["racine"] as Node3D
		var cloisons := maison.get_node_or_null("Cloisons")
		verifier(cloisons != null, "cloisons pour " + id)
		var corps := maison.find_children("*", "StaticBody3D", true, false)
		verifier(corps.size() > 40, "%s : murs, cloisons, meubles solides (%d)" % [id, corps.size()])
		racine.free()


func test_toit_plat_posable() -> void:
	var racine := _monde()
	ModelesMaisons.construire(racine, "moderne", true)
	var nb := 0
	for t: Node in racine.get_tree().get_nodes_in_group("toit_posable"):
		if racine.is_ancestor_of(t):
			nb += 1
	verifier(nb >= 1, "le toit plat d'une maison moderne est posable")
	racine.free()
