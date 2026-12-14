extends "res://tests/cas_de_test.gd"
## Armurerie : achats, sauvegarde et règles du tir.


func test_achat_et_choix() -> void:
	var p := Portefeuille.new()
	p.argent = 700.0
	var a := Arsenal.new(p)
	verifier(not a.choisir("sniper"), "trop cher")
	verifier(a.choisir("pistolet"))
	verifier_proche(p.argent, 100.0)
	verifier(a.choisir("pistolet"), "reprise gratuite")
	verifier_proche(p.argent, 100.0)
	var b := Arsenal.new(p)
	b.depuis_dictionnaire(a.vers_dictionnaire())
	verifier_egal(b.choisie, "pistolet")
	for id: String in Equilibrage.ARMES:
		verifier(Textes.TEXTES.has("armes." + id), id)


func test_migration_v11_vers_v12() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 11, "etat": {"argent": 5.0}})
	verifier_egal(int(d["version"]), MigrationsSauvegarde.VERSION_ACTUELLE)
	verifier(d["etat"]["arsenal"].is_empty())


func test_balle_et_personnage() -> void:
	var oeil := Vector3(0, 1.6, 20)
	verifier_proche(Balistique.distance_personnage(oeil, Vector3(1, 0, 0), Vector3(10, 0, 20)), 10.0)
	verifier(Balistique.distance_personnage(oeil, Vector3(1, 0, 0), Vector3(10, 0, 21)) == INF, "à côté")
	verifier(Balistique.distance_personnage(oeil, Vector3(-1, 0, 0), Vector3(10, 0, 20)) == INF, "dans le dos")
	verifier(Balistique.distance_personnage(oeil, Vector3(1, 0.5, 0).normalized(), Vector3(10, 0, 20)) == INF, "au-dessus")


func test_aucune_balle_dans_l_ecole() -> void:
	verifier_proche(Balistique.portee_utile(Vector3(0, 1.6, 20), Vector3(0, 0, -1), 200.0), 20.0 - Equilibrage.TIR_Z_ECOLE)
	verifier_proche(Balistique.portee_utile(Vector3(0, 1.6, 5), Vector3(0, 0, 1), 200.0), 0.0, 0.001, "depuis l'école")
	verifier_proche(Balistique.portee_utile(Vector3(0, 1.6, 20), Vector3(0, 0, 1), 45.0), 45.0)


func test_zone_libre_en_ligne() -> void:
	MondeJeu.regler_en_ligne(2)
	verifier(not Balistique.dans_l_ecole(MondeJeu.centre()), "le quartier est ouvert aux armes")
	verifier(not Balistique.dans_l_ecole(Vector3(0, 0, PlanNantes.ROUTE_Z)), "la route aussi")
	verifier(Balistique.dans_l_ecole(Vector3(0, 0, 5.0)), "ma parcelle non")
	verifier(Balistique.dans_l_ecole(MondeJeu.place_parcelle(5)), "celle d'un autre non plus")
	# Depuis le centre, la balle s'arrête au bord de la zone libre, quelle que soit la direction.
	for angle in [0.0, 1.0, 2.5, 4.0]:
		var d := Vector3(sin(angle), 0.0, cos(angle))
		verifier_proche(Balistique.portee_utile(MondeJeu.centre(), d, 1000.0), Balistique.rayon_libre(), 0.01, "portée depuis le centre")
	verifier_proche(Balistique.portee_utile(MondeJeu.centre(), Vector3(0, 0, 1), 30.0), 30.0, 0.001, "portée courte")
	verifier_proche(Balistique.portee_utile(Vector3(0, 1.6, 5.0), Vector3(0, 0, 1), 200.0), 0.0, 0.001, "depuis ma parcelle")
	MondeJeu.regler_solo()


func test_points_cible() -> void:
	verifier_egal(Balistique.points_cible(0.0), 10)
	verifier_egal(Balistique.points_cible(Equilibrage.TIR_RAYON_CIBLE_M * 0.9), 2)
	verifier_egal(Balistique.points_cible(Equilibrage.TIR_RAYON_CIBLE_M * 1.1), 0)
