extends "res://tests/cas_de_test.gd"
## v0.34 : hélicoptère de voltige, véhicules des autres solides, chocs qui explosent, soute d'un autre joueur.

const ACTIONS := ["avancer", "reculer", "gauche", "droite", "vol_monter", "vol_descendre", "palonnier_gauche", "palonnier_droit"]
const PAS := 1.0 / 60.0


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()
	MondeJeu.regler_solo()
	Compte.vehicules = {}
	Compte.protege_fin_s = 0.0


func apres_chaque() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)
	Compte.vehicules = {}


func _racine() -> Node3D:
	var racine := Node3D.new()
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(racine)
	return racine


## La carte partagée avec mon joueur et ma flotte, comme en ligne.
func _carte(racine: Node3D) -> Dictionary:
	var joueur: Joueur = (load("res://jeu/joueur/joueur.tscn") as PackedScene).instantiate()
	racine.add_child(joueur)
	joueur.global_position = Vector3(300, 0, 300)
	var flotte := Flotte.new()
	flotte.joueur = joueur
	racine.add_child(flotte)
	var ecole := Node3D.new()
	racine.add_child(ecole)
	var monde := MondePartage.new()
	monde.joueur = joueur
	monde.ecole = ecole
	racine.add_child(monde)
	return {"joueur": joueur, "flotte": flotte, "monde": monde}


## Un véhicule laissé par Camille à cet endroit (dans la scène).
func _garer_chez_camille(monde: MondePartage, v: String, point: Vector3) -> Node3D:
	Compte.vehicules = {"Camille": [{"v": v, "pos": MondeJeu.vers_monde(point), "cap": MondeJeu.cap_vers_monde(0.0)}]}
	monde._sur_vehicules()
	return monde._garees["Camille"]["vehicules"][0]["noeud"]


func _image(c: Dictionary) -> void:
	((c["monde"] as MondePartage)._collisions)._physics_process(PAS)


func test_boites_qui_se_touchent() -> void:
	var ici := Transform3D.IDENTITY
	var a := ChocsVehicules.boites("tacot", ici)
	verifier(ChocsVehicules.touche(a, ChocsVehicules.boites("tacot", ici.translated(Vector3(1.5, 0, 0)))), "côte à côte, ça se touche")
	verifier(not ChocsVehicules.touche(a, ChocsVehicules.boites("tacot", ici.translated(Vector3(2.5, 0, 0)))), "à 2,5 m, non")
	var travers := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(2.5, 0, 0))
	verifier(ChocsVehicules.touche(a, ChocsVehicules.boites("tacot", travers)), "de travers, il est plus long")
	var avion := ChocsVehicules.boites("air_avion", ici)
	verifier(ChocsVehicules.touche(avion, ChocsVehicules.boites("air_avion", ici.translated(Vector3(9.5, 0, 0)))), "bout d'aile contre bout d'aile")
	verifier(not ChocsVehicules.touche(avion, ChocsVehicules.boites("air_avion", ici.translated(Vector3(12.0, 0, 0)))))
	verifier(not ChocsVehicules.touche(avion, ChocsVehicules.boites("air_avion", ici.translated(Vector3(0, 6.0, 0)))), "l'un au-dessus de l'autre")
	verifier(ChocsVehicules.explose(Vector3(20, 0, 0), Vector3.ZERO))
	verifier(not ChocsVehicules.explose(Vector3(20, 0, 0), Vector3(18, 0, 0)), "en formation, pas de choc violent")


func test_le_vehicule_d_un_autre_est_solide() -> void:
	var racine := _racine()
	var c := _carte(racine)
	_garer_chez_camille(c["monde"], "tacot", Vector3(100, 0, 100))
	var corps: StaticBody3D = c["monde"]._garees["Camille"]["vehicules"][0]["corps"][0]
	_image(c)
	verifier_egal(corps.collision_layer, Construction.COUCHE_MONDE, "on bute dessus")
	corps.collision_layer = 0
	(c["joueur"] as Joueur).global_position = Vector3(100, 0, 100)
	_image(c)
	verifier_egal(corps.collision_layer, 0, "apparu sur moi : il ne m'enferme pas")
	(c["joueur"] as Joueur).global_position = Vector3(110, 0, 100)
	_image(c)
	verifier_egal(corps.collision_layer, Construction.COUCHE_MONDE)
	racine.free()


func test_choc_violent_les_deux_explosent() -> void:
	var racine := _racine()
	var c := _carte(racine)
	var flotte: Flotte = c["flotte"]
	EtatJeu.aviation.possedes.append("helico")
	_garer_chez_camille(c["monde"], "air_avion", Vector3(100, 0, 100))
	var helico := flotte.sortir_aeronef("helico", Vector3(120, 0, 100), 0.0)
	helico.monter()
	_image(c)
	for i in 120:   # 30 m/s droit sur l'avion
		if not helico.pilote:
			break
		helico.global_position.x -= 0.5
		_image(c)
	verifier(not flotte.aeronefs.has("helico"), "mon appareil est détruit")
	verifier(Aeronef.actif == null)
	verifier((c["monde"] as MondePartage).est_assomme(), "et me voilà sonné")
	racine.free()


func test_contact_doux_on_bute_sans_casse() -> void:
	var racine := _racine()
	var c := _carte(racine)
	var flotte: Flotte = c["flotte"]
	var lui := _garer_chez_camille(c["monde"], "air_avion", Vector3(100, 0, 100))
	var helico := flotte.sortir_aeronef("helico", Vector3(112, 0, 100), 0.0)
	helico.monter()
	_image(c)
	for i in 600:   # 3 m/s : on roule contre lui
		helico.global_position.x -= 0.05
		_image(c)
	verifier(flotte.aeronefs.has("helico") and helico.pilote, "rien de cassé")
	verifier(helico.global_position.x - lui.global_position.x > 4.0, "on n'est pas passé à travers (%.1f m)" % (helico.global_position.x - lui.global_position.x))
	helico.descendre()
	racine.free()


func test_message_d_explosion_detruit_mon_vehicule_gare() -> void:
	var racine := _racine()
	var c := _carte(racine)
	var flotte: Flotte = c["flotte"]
	flotte.sortir_aeronef("helico", Vector3(120, 0, 100), 0.0)
	flotte.sortir_voiture("tacot", Vector3(90, 0, 90), 0.0)
	Compte.explosion_recue.emit({"x": 0.0, "y": 0.0, "z": 0.0, "de": "Camille", "a": "Dominique", "v": "air_helico"})
	verifier(flotte.aeronefs.has("helico"), "l'explosion des autres ne touche pas les miens")
	Compte.explosion_recue.emit({"x": 0.0, "y": 0.0, "z": 0.0, "de": "Camille", "a": Compte.nom, "v": "air_helico"})
	Compte.explosion_recue.emit({"x": 0.0, "y": 0.0, "z": 0.0, "de": "Camille", "a": Compte.nom, "v": "tacot"})
	verifier(not flotte.aeronefs.has("helico"))
	verifier(not flotte.voitures.has("tacot"))
	racine.free()


func test_on_monte_dans_la_soute_d_un_autre_et_il_nous_emporte() -> void:
	var racine := _racine()
	var c := _carte(racine)
	var monde: MondePartage = c["monde"]
	var joueur: Joueur = c["joueur"]
	var cargo := _garer_chez_camille(monde, "air_avion_gros", Vector3(100, 0, 100))
	joueur.global_position = cargo.global_transform * Vector3(0, Soute.PLANCHER_Y + 0.02, 1.0)
	monde._collisions._emporter()
	verifier_egal(monde._collisions.porteur, "Camille")
	cargo.global_position += Vector3(2, 3, -4)
	monde._collisions._emporter()
	var rel := cargo.global_transform.affine_inverse() * joueur.global_position
	verifier_proche(rel.z, 1.0, 0.01, "il m'emporte")
	verifier(Soute.dedans(rel))
	var place := monde._collisions.place_a_bord()
	verifier_egal(place[0], "Camille")
	verifier_proche(float(place[3]), 1.0, 0.01)
	joueur.global_position += Vector3(20, 0, 0)
	monde._collisions._emporter()
	verifier_egal(monde._collisions.porteur, "", "sorti de la soute")
	verifier(monde._collisions.place_a_bord().is_empty())
	racine.free()


func test_messages_des_chocs_et_de_la_soute() -> void:
	var m := Protocole.message_position(1, 2, 3, 0, "", "", ["Camille", 0.5, 1.5, 2.0])
	verifier_egal(m["a"], ["Camille", 0.5, 1.5, 2.0])
	verifier(not Protocole.message_position(1, 2, 3, 0, "").has("a"))
	var j := Protocole.lire_joueurs({"j": [["A", 0, 1, 2, 3, 0, "", 0, "", ["B", 1, 2, 3]], ["C", 1, 1, 2, 3, 0, "", 0, "", "n'importe quoi"]]})
	verifier_egal(j[0]["a"], ["B", 1.0, 2.0, 3.0])
	verifier_egal(j[1]["a"], [])
	verifier_egal(Protocole.message_choc("Camille", "tacot", Vector3(1, 2, 3))["t"], "choc")
	verifier(Protocole.lire_explosion({"x": 1, "y": 2, "z": "3", "de": "a", "a": "b", "v": "c"}).is_empty())
	verifier_egal(Protocole.lire_explosion({"x": 1, "y": 2, "z": 3, "de": "a", "a": "b", "v": "c"})["v"], "c")


# ----- L'hélicoptère de voltige -----

func _voltige(racine: Node3D, hauteur: float = 200.0) -> Aeronef:
	var a := Aeronef.creer(racine, "helico_voltige", null)
	a.poser(Vector3.ZERO, 0.0)
	a.pilote = true
	a.position.y = hauteur
	a.au_sol = hauteur <= 0.0
	return a


func _voler(a: Aeronef, secondes: float) -> void:
	for i in int(secondes * 60.0):
		a._vol_helico(PAS)


func test_voltige_plus_chere_et_entierement_libre() -> void:
	verifier(Aviation.prix("helico_voltige") > Aviation.prix("helico") * 5.0, "bien plus chère")
	var racine := _racine()
	var a := _voltige(racine)
	var sur_le_dos := false
	Input.action_press("droite")
	for i in 90:
		a._vol_helico(PAS)
		sur_le_dos = sur_le_dos or a.transform.basis.y.y < -0.8
	Input.action_release("droite")
	verifier(sur_le_dos, "le tonneau passe")
	var a2 := _voltige(racine)
	Input.action_press("reculer")
	var boucle := false
	for i in 150:
		a2._vol_helico(PAS)
		boucle = boucle or a2.transform.basis.y.y < -0.8
	Input.action_release("reculer")
	verifier(boucle, "la boucle aussi")
	racine.free()


func test_voltige_garde_son_assiette_puis_se_redresse() -> void:
	var racine := _racine()
	var a := _voltige(racine)
	Input.action_press("droite")
	_voler(a, 0.3)
	Input.action_release("droite")
	_voler(a, 0.4)
	var penche := a.transform.basis.y.y
	verifier(penche < 0.8, "il reste penché, manche lâché (%.2f)" % penche)
	_voler(a, 1.0)
	verifier_proche(a.transform.basis.y.y, penche, 0.05)
	a._stationnaire = true
	_voler(a, 6.0)
	verifier(a.transform.basis.y.y > 0.93, "le stationnaire le redresse")
	verifier(a._vel_h.length() < 1.5, "et l'arrête (%.1f m/s)" % a._vel_h.length())
	racine.free()


func test_voltige_decolle_avance_et_se_pose() -> void:
	var racine := _racine()
	var a := _voltige(racine, 0.0)
	Input.action_press("vol_monter")
	_voler(a, 3.0)
	Input.action_release("vol_monter")
	verifier(a.position.y > 20.0, "il grimpe bien plus vite (%.0f m)" % a.position.y)
	_voler(a, 3.0)
	var y := a.position.y
	_voler(a, 2.0)
	verifier_proche(a.position.y, y, 3.0, "à plat et manche lâché, il tient son altitude")
	Input.action_press("vol_descendre")
	for i in 1500:
		a._vol_helico(PAS)
		if a.au_sol:
			break
	verifier(a.au_sol and a.pilote, "posé sans casse")
	racine.free()
