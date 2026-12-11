extends "res://tests/cas_de_test.gd"
## La carte du jeu : solo (une rue droite) et en ligne (carte ronde, ma parcelle toujours à l'origine).


func test_solo_par_defaut() -> void:
	MondeJeu.regler_solo()
	verifier(not MondeJeu.en_ligne, "solo : pas en ligne")
	verifier_egal(MondeJeu.route_est, Equilibrage.ROUTE_LIMITE_X, "bout de route est")
	verifier_egal(MondeJeu.route_ouest, -Equilibrage.ROUTE_LIMITE_X, "bout de route ouest")
	verifier(MondeJeu.bord_est > MondeJeu.route_est, "la haie est après le bout de route")
	verifier((MondeJeu.vers_monde(Vector3(3, 1, 4)) - Vector3(3, 1, 4)).length() < 0.001, "solo : repère inchangé")


func test_ma_parcelle_est_a_l_origine() -> void:
	for p in DonneesReseau.NB_PARCELLES:
		MondeJeu.regler_en_ligne(p)
		verifier(MondeJeu.en_ligne, "en ligne")
		verifier(MondeJeu.place_parcelle(p).length() < 0.001, "ma parcelle %d est à l'origine" % p)
		verifier_proche(MondeJeu.lacet_parcelle(p), 0.0, 0.0001, "ma parcelle n'est pas tournée")
	MondeJeu.regler_solo()


func test_parcelles_sur_un_cercle() -> void:
	for moi in [0, 3, 7]:
		MondeJeu.regler_en_ligne(moi)
		for p in DonneesReseau.NB_PARCELLES:
			var d := MondeJeu.distance_centre(MondeJeu.place_parcelle(p))
			verifier_proche(d, DonneesReseau.RAYON_PARCELLES, 0.001, "parcelle %d à la distance du cercle (depuis %d)" % [p, moi])
		# Deux parcelles voisines sont à égale distance, quelle que soit celle d'où l'on regarde.
		var voisine := MondeJeu.place_parcelle((moi + 1) % DonneesReseau.NB_PARCELLES)
		var autre_cote := MondeJeu.place_parcelle((moi + DonneesReseau.NB_PARCELLES - 1) % DonneesReseau.NB_PARCELLES)
		verifier_proche(voisine.length(), autre_cote.length(), 0.001, "voisines à égale distance (depuis %d)" % moi)
		verifier(voisine.length() > 60.0, "assez de place entre deux écoles (depuis %d)" % moi)
	MondeJeu.regler_solo()


func test_aller_retour_monde_local() -> void:
	for moi in [0, 4, 9]:
		MondeJeu.regler_en_ligne(moi)
		for point: Vector3 in [Vector3(0, 0, 0), Vector3(12.5, 1.0, 14.0), Vector3(-30, 0, 90), Vector3(5, 2, 160)]:
			var retour := MondeJeu.vers_local(MondeJeu.vers_monde(point))
			verifier((retour - point).length() < 0.001, "aller-retour %s depuis %d" % [str(point), moi])
		verifier_proche(MondeJeu.cap_vers_local(MondeJeu.cap_vers_monde(0.7)), 0.7, 0.0001, "aller-retour du cap")
	MondeJeu.regler_solo()


func test_le_centre_du_monde_est_le_meme_pour_tous() -> void:
	# Le centre du monde (le quartier) est en (0, 0) dans le monde, vu de n'importe quelle parcelle.
	for moi in DonneesReseau.NB_PARCELLES:
		MondeJeu.regler_en_ligne(moi)
		var centre := MondeJeu.vers_monde(MondeJeu.centre())
		verifier(Vector2(centre.x, centre.z).length() < 0.001, "centre du monde (depuis %d)" % moi)
	MondeJeu.regler_solo()


func test_un_joueur_vu_par_deux_parcelles() -> void:
	# Un point du monde est vu au même endroit relatif au centre : sa distance au centre est la même pour tous.
	var point := Vector3(30, 0, -20)
	var reference := Vector2(point.x, point.z).length()
	for moi in DonneesReseau.NB_PARCELLES:
		MondeJeu.regler_en_ligne(moi)
		verifier_proche(MondeJeu.distance_centre(MondeJeu.vers_local(point)), reference, 0.001, "distance au centre (depuis %d)" % moi)
	MondeJeu.regler_solo()


func test_la_route_circulaire_passe_devant_l_ecole() -> void:
	verifier_proche(DonneesReseau.RAYON_PARCELLES - DonneesReseau.RAYON_ROUTE, PlanNantes.ROUTE_Z, 0.001, "route à 14 m de l'école")
	verifier(DonneesReseau.RAYON_MONDE > DonneesReseau.RAYON_PARCELLES + 40.0, "le mur est au-delà des écoles")