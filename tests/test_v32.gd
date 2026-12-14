extends "res://tests/cas_de_test.gd"
## v0.31 et v0.33 : pilotage façon Arma 3, véhicules sortis depuis le menu et vus par les autres.

const ACTIONS := ["avancer", "reculer", "gauche", "droite", "regarder_haut", "regarder_bas", "sauter", "courir",
	"vol_monter", "vol_descendre", "palonnier_gauche", "palonnier_droit"]


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()
	MondeJeu.regler_solo()


func apres_chaque() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)


func _monde() -> Node3D:
	var racine := Node3D.new()
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(racine)
	return racine


func _avion(racine: Node3D, id: String) -> Aeronef:
	var a := Aeronef.creer(racine, id, null)
	a.poser(Vector3.ZERO, 0.0)
	a.pilote = true
	return a


func _voler(a: Aeronef, secondes: float) -> void:
	for i in int(secondes * 60.0):
		if bool(a.donnees["helico"]):
			a._vol_helico(1.0 / 60.0)
		else:
			a._vol_avion(1.0 / 60.0)


func test_manette_des_gaz_reste_en_place() -> void:
	var racine := _monde()
	var a := _avion(racine, "avion")
	Input.action_press("vol_monter")
	_voler(a, 1.0)
	Input.action_release("vol_monter")
	var gaz := a.gaz
	verifier(gaz > 0.4 and gaz < 0.8, "la manette monte progressivement")
	var v := a.vitesse
	_voler(a, 2.0)
	verifier_egal(a.gaz, gaz, "elle reste où on la met")
	verifier(a.vitesse > v, "et l'avion continue d'accélérer")
	racine.free()


func test_virage_par_inclinaison_et_volets() -> void:
	var racine := _monde()
	var a := _avion(racine, "avion")
	a.position.y = 80.0
	a.au_sol = false
	a.gaz = 0.8
	a.vitesse = float(a.donnees["vitesse"]) * 0.8
	Input.action_press("droite")
	_voler(a, 1.0)
	verifier(a.rotation.z < -0.3, "incliné à droite")
	verifier(a.rotation.y < -0.05, "et il tourne à droite")
	Input.action_release("droite")
	var avant := a.vitesse_decollage()
	a.volets = true
	verifier(a.vitesse_decollage() < avant, "volets : on décolle et on se pose moins vite")
	racine.free()


func test_decrochage_puis_derive_sans_pilote() -> void:
	var racine := _monde()
	var a := _avion(racine, "avion")
	a.position.y = 150.0
	a.au_sol = false
	a.vitesse = float(a.donnees["decollage"]) * 0.3
	_voler(a, 1.5)
	verifier(a.position.y < 150.0, "trop lent : il s'enfonce")
	verifier(a.rotation.x < -0.2, "le nez tombe")
	a.pilote = false
	for i in 1200:
		a._physics_process(1.0 / 60.0)
	verifier(a.au_sol, "sans pilote il redescend")
	verifier(is_equal_approx(a.position.y, Aeronef.SOL_Y), "et reste posé")
	racine.free()


func test_helicoptere_pas_de_cote_et_arrondi() -> void:
	var racine := _monde()
	var a := _avion(racine, "helico")
	Input.action_press("vol_monter")
	_voler(a, 4.0)
	Input.action_release("vol_monter")
	verifier(a.position.y > 15.0, "il monte")
	_voler(a, 2.5)
	Input.action_press("droite")
	_voler(a, 0.5)
	Input.action_release("droite")
	_voler(a, 1.0)
	verifier(a.position.x > 2.0, "incliné à droite, il glisse vers la droite")
	a._stationnaire = true
	_voler(a, 8.0)
	verifier(a._vel_h.length() < 1.0, "le stationnaire automatique l'arrête (%.1f m/s)" % a._vel_h.length())
	Input.action_press("vol_descendre")
	for i in 1500:
		a._vol_helico(1.0 / 60.0)
		if a.au_sol:
			break
	verifier(a.au_sol and a.pilote, "posé sans s'écraser, même en tenant la descente")
	racine.free()


func test_helicoptere_garde_son_assiette_et_son_elan() -> void:
	var racine := _monde()
	var a := _avion(racine, "helico")
	a.position.y = 200.0
	a.au_sol = false
	Input.action_press("avancer")
	_voler(a, 0.8)
	Input.action_release("avancer")
	var tangage := a.rotation.x
	verifier(tangage < -0.2, "manche poussé : le nez bascule en avant")
	_voler(a, 2.0)
	verifier(a.rotation.x < tangage * 0.7, "manche lâché : il reste penché")
	verifier(a.vitesse > 8.0, "et il prend de la vitesse (%.1f m/s)" % a.vitesse)
	verifier_proche(a.position.y, 200.0, 6.0, "en tenant à peu près son altitude")
	var elan := a.vitesse
	Input.action_press("reculer")
	_voler(a, 1.6)
	Input.action_release("reculer")
	_voler(a, 1.5)
	verifier(a.vitesse < elan, "on cabre pour freiner")
	racine.free()


func test_helicoptere_palonnier_et_mise_en_route() -> void:
	var racine := _monde()
	var a := _avion(racine, "helico")
	a._demarrage = Equilibrage.HELICO_DEMARRAGE_S
	Input.action_press("vol_monter")
	_voler(a, 1.0)
	verifier(a.au_sol, "le rotor doit d'abord se lancer")
	_voler(a, 3.0)
	verifier(not a.au_sol, "puis il décolle")
	Input.action_release("vol_monter")
	Input.action_press("palonnier_droit")
	_voler(a, 1.0)
	Input.action_release("palonnier_droit")
	verifier(a.rotation.y < -0.5, "palonnier droit : il pivote à droite")
	verifier(a._vel_h.length() < 1.0, "sans avancer")
	racine.free()


func test_palonnier_de_l_avion() -> void:
	var racine := _monde()
	var a := _avion(racine, "avion")
	a.position.y = 150.0
	a.au_sol = false
	a.gaz = 0.8
	a._regime = 0.8
	a.vitesse = float(a.donnees["vitesse"]) * 0.8
	Input.action_press("palonnier_droit")
	_voler(a, 1.0)
	Input.action_release("palonnier_droit")
	verifier(a.rotation.y < -0.15, "le palonnier fait tourner le nez à droite")
	racine.free()

func test_flotte_un_exemplaire_par_modele_vu_a_l_arret() -> void:
	var racine := _monde()
	var joueur: Joueur = (load("res://jeu/joueur/joueur.tscn") as PackedScene).instantiate()
	racine.add_child(joueur)
	var flotte := Flotte.new()
	flotte.joueur = joueur
	racine.add_child(flotte)
	verifier_egal(flotte.faire_venir("ulm"), "vehicules.indisponible", "pas acheté")
	EtatJeu.aviation.possedes.append("ulm")
	EtatJeu.aviation.possedes.append("jet_petit")
	var a := flotte.sortir_aeronef("ulm", Vector3(10, 0, 0), 1.0)
	flotte.sortir_aeronef("jet_petit", Vector3(40, 0, 0), 0.0)
	verifier(flotte.sortir_aeronef("ulm", Vector3(12, 0, 0), 1.0) == a, "un seul exemplaire : il est déplacé")
	verifier_egal(flotte.garees().size(), 2)
	a.pilote = true
	verifier_egal(flotte.garees().size(), 1, "celui que je pilote est montré avec moi")
	a.pilote = false
	a.ecraser()
	verifier(not flotte.est_sorti("ulm"), "détruit : on pourra le ressortir")
	flotte.ranger("jet_petit")
	verifier_egal(flotte.garees().size(), 0)
	racine.free()


func test_quatre_vehicules_dehors_au_maximum() -> void:
	var racine := _monde()
	var joueur: Joueur = (load("res://jeu/joueur/joueur.tscn") as PackedScene).instantiate()
	racine.add_child(joueur)
	var flotte := Flotte.new()
	flotte.joueur = joueur
	racine.add_child(flotte)
	var modeles: Array[String] = ["ulm", "avion", "helico", "chasseur", "jet_petit"]
	for i in Equilibrage.VEHICULES_SORTIS_MAX:
		flotte.sortir_aeronef(modeles[i], Vector3(30.0 * i, 0, 0), 0.0)
	verifier_egal(flotte.nombre_sortis(), Equilibrage.VEHICULES_SORTIS_MAX)
	EtatJeu.aviation.possedes.append("jet_petit")
	verifier_egal(flotte.faire_venir("jet_petit"), "vehicules.plein")
	verifier(flotte.sortir_sur_piste("jet_petit") == null, "ni par la piste de l'aéroport")
	verifier(flotte.a_de_la_place("ulm"), "celui qui est déjà dehors peut être rappelé")
	flotte.ranger("ulm")
	verifier(flotte.a_de_la_place("jet_petit"), "une place libérée")
	racine.free()


func test_message_des_vehicules() -> void:
	var m := Protocole.message_vehicules([{"v": "air_ulm", "pos": Vector3(1, 2, 3), "cap": 0.5}])
	verifier_egal(m["t"], "vehicules")
	var recu := Protocole.lire_vehicules({"j": [["Alice", m["l"]], ["Bob", [["inconnu", 0, 0, 0, 0], ["air_rien", 0, 0, 0, 0], 3]], 7]})
	verifier_egal((recu["Alice"] as Array).size(), 1)
	verifier_egal(recu["Alice"][0]["pos"], Vector3(1, 2, 3))
	verifier_egal((recu["Bob"] as Array).size(), 0, "modèles inconnus ignorés")


func test_peche_ombres_et_touches() -> void:
	var racine := _monde()
	var lac := LacEcole.construire(racine, 1)
	verifier_egal(lac.ombres.size(), Equilibrage.PECHE_OMBRES)
	verifier(OmbrePoisson.taille(100.0) > OmbrePoisson.taille(0.05), "gros poisson, grosse ombre")
	var o: OmbrePoisson = lac.ombres[0]
	verifier(DonneesPoissons.POISSONS.has(str(o.prise["id"])))
	verifier(lac.ombre_proche(lac.to_global(o.position), 0.5) == o, "le bouchon devant son nez l'attire")
	var coups := {"touche": 0, "mord": 0}
	o.touche.connect(func() -> void: coups["touche"] += 1)
	o.mord.connect(func() -> void: coups["mord"] += 1)
	o.approcher(Vector3(0, 0, 0))
	for i in 1800:
		o.avancer(1.0 / 60.0)
		if coups["mord"] > 0:
			break
	verifier_egal(int(coups["mord"]), 1, "il finit par mordre")
	verifier(int(coups["touche"]) <= Equilibrage.PECHE_COUPS_MAX)
	verifier(Vector2(o.position.x, o.position.z).length() < lac.rayon)
	o.fuir()
	verifier(not o.libre(), "effrayé : il ne revient pas")
	lac.retirer_ombre(o)
	verifier_egal(lac.ombres.size(), Equilibrage.PECHE_OMBRES - 1)
	for id: String in DonneesPoissons.ids():
		verifier(Textes.t("peche.blague." + id) != "peche.blague." + id, id)
	racine.free()


func test_fusion_garde_les_toits() -> void:
	# Une boîte (indexée) et un toit (sans index) de même couleur : aucun triangle ne doit se perdre.
	var racine := Node3D.new()
	Construction.boite(racine, Vector3.ONE, Vector3.ZERO, Color.RED)
	ModelesMaisons._prisme(racine, Vector3(0, 2, 0), 4.0, 4.0, 1.0, Color.RED)
	var attendu := 0
	for piece: Node in racine.get_children():
		attendu += (piece as MeshInstance3D).mesh.get_faces().size()
	FusionDecor.fusionner(racine)
	verifier_egal(racine.get_child_count(), 1)
	verifier_egal((racine.get_child(0) as MeshInstance3D).mesh.get_faces().size(), attendu)
	racine.free()


func test_menu_des_vehicules() -> void:
	var menu := MenuVehicules.new()
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(menu)
	verifier_egal(menu.possedes().size(), 0)
	EtatJeu.aviation.possedes.append("helico")
	EtatJeu.garage.voitures.append("tacot")
	menu.ouvrir()
	verifier(MenuVehicules.ouvert)
	verifier_egal(menu.possedes(), ["tacot", "helico"] as Array[String])
	menu.fermer()
	verifier(not MenuVehicules.ouvert)
	menu.free()

func test_boucle_complete_et_vol_dos() -> void:
	var racine := _monde()
	var a := _avion(racine, "avion")
	a.position.y = 400.0
	a.au_sol = false
	a.gaz = 1.0
	a._regime = 1.0
	a.vitesse = float(a.donnees["vitesse"]) * 0.9
	Input.action_press("regarder_bas")
	var avant_max := 0.0
	var dos := false
	for i in 60 * 14:
		a.manche = Vector2.ZERO
		a._vol_avion(1.0 / 60.0)
		a.position.y = 400.0 + clampf(a.position.y - 400.0, -300.0, 300.0)
		dos = dos or a.transform.basis.y.y < -0.5
		avant_max = maxf(avant_max, a.transform.basis.y.y)
	Input.action_release("regarder_bas")
	verifier(dos, "tirer à fond fait passer l'appareil sur le dos (boucle)")
	verifier(is_equal_approx(a.transform.basis.determinant(), 1.0) or absf(a.transform.basis.determinant() - 1.0) < 0.001, "l'assiette reste une rotation valide")
	racine.free()


func test_tonneau_complet() -> void:
	var racine := _monde()
	var a := _avion(racine, "avion")
	a.position.y = 400.0
	a.au_sol = false
	a.gaz = 0.8
	a._regime = 0.8
	a.vitesse = float(a.donnees["vitesse"]) * 0.8
	Input.action_press("droite")
	var dos := false
	var retour := false
	for i in 60 * 8:
		a._vol_avion(1.0 / 60.0)
		a.position.y = 400.0
		if a.transform.basis.y.y < -0.8:
			dos = true
		if dos and a.transform.basis.y.y > 0.8:
			retour = true
	Input.action_release("droite")
	verifier(dos and retour, "le roulis est libre : tonneau complet, sans butée à 77°")
	racine.free()


func test_vue_conducteur_en_voiture() -> void:
	var racine := _monde()
	var v := Voiture.creer(racine, "tacot", Vector3.ZERO, 0.0)
	var cam := Camera3D.new()
	racine.add_child(cam)
	v.camera = cam
	Voiture.vue_premiere = true
	v.demarrer_conduite()
	verifier(not v._visuel.visible, "en première personne la carrosserie est masquée")
	verifier(v._habitacle != null and v._habitacle.visible, "et l'habitacle est affiché")
	var oeil := v.global_transform * Voiture.OEIL
	verifier(cam.global_position.distance_to(oeil) < 0.01, "la caméra est à l'œil du conducteur")
	verifier((-cam.global_basis.z).dot(v.global_transform.basis.z) > 0.99, "et regarde devant")
	Voiture.vue_premiere = false
	v._appliquer_vue()
	verifier(v._visuel.visible and not v._habitacle.visible, "retour à la vue extérieure")
	Voiture.vue_premiere = true
	v._appliquer_vue()
	v.arreter_conduite()
	verifier(v._visuel.visible, "en descendant on revoit sa voiture")
	Voiture.vue_premiere = false
	racine.free()


func test_touche_v_unique() -> void:
	var nb := 0
	for action: String in Parametres.TOUCHES_DEFAUT:
		for t: Dictionary in Parametres.TOUCHES_DEFAUT[action]:
			if t.get("physique", -1) == KEY_V or t.get("touche", -1) == KEY_V:
				nb += 1
	verifier_egal(nb, 1, "la touche V n'est prise que par la vue")


func test_cockpit_3d_suit_les_commandes() -> void:
	var racine := _monde()
	var a := _avion(racine, "avion")
	Aeronef.vue_cockpit = true
	a._placer_camera(1.0)
	verifier(a._cockpit != null and a._cockpit.visible, "le cockpit est construit et visible en vue cockpit")
	verifier(not a._visuel.visible, "on ne voit plus l'extérieur de son appareil")
	a._cockpit.actualiser(Vector2(0, 1), 1.0, 0.0, 1.0)
	verifier(a._cockpit._manche.rotation.x > 0.3, "le manche suit le tirer-pousser")
	a._cockpit.actualiser(Vector2(1, 0), 0.0, 0.0, 1.0)
	verifier(a._cockpit._manche.rotation.z < -0.3, "et le roulis")
	Aeronef.vue_cockpit = false
	a._placer_camera(1.0)
	verifier(not a._cockpit.visible and a._visuel.visible, "vue extérieure : cockpit masqué")
	for id: String in Equilibrage.AERONEFS:
		var b := _avion(racine, id)
		Aeronef.vue_cockpit = true
		b._placer_camera(1.0)
		verifier(b._cockpit != null, "cockpit pour " + id)
		Aeronef.vue_cockpit = false
	racine.free()
