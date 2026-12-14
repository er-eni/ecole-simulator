extends "res://tests/cas_de_test.gd"
## v0.22 : le centre à deux routes qui se croisent, le casino, la roulette.


func test_centre_les_lieux_bordent_les_routes() -> void:
	var rayon_place := MondeRond.RAYON_PLACE
	for lieu: String in DonneesCentre.LIEUX:
		var e := DonneesCentre.emplacement(lieu)
		var pos: Vector3 = e["pos"]
		var decalage := Vector2(pos.x - DonneesReseau.CENTRE_QUARTIER.x, pos.z - DonneesReseau.CENTRE_QUARTIER.y)
		# Hors de la chaussée et des trottoirs des deux routes (qui passent par le centre)
		verifier(absf(decalage.y) >= DonneesCentre.FACADE, "%s : pas sur la route est-ouest" % lieu)
		verifier(absf(decalage.x) >= DonneesCentre.FACADE + 4.0, "%s : pas sur la route nord-sud" % lieu)
		verifier(decalage.length() <= rayon_place, "%s : dans la place du centre" % lieu)
		# Les façades regardent la route : lacet 0 au nord de la route, PI au sud, -PI/2 à l'ouest de la route nord-sud
		var lacet: float = e["lacet"]
		if is_equal_approx(lacet, -PI * 0.5):
			verifier(decalage.x < 0.0, "%s : à l'ouest, façade vers l'est" % lieu)
		elif lacet == 0.0:
			verifier(decalage.y > 0.0, "%s : au nord, façade vers le sud" % lieu)
		else:
			verifier(decalage.y < 0.0, "%s : au sud, façade vers le nord" % lieu)


func test_centre_les_bras_rejoignent_la_route_circulaire() -> void:
	verifier(DonneesCentre.LONGUEUR_BRAS <= DonneesReseau.RAYON_ROUTE, "les bras ne dépassent pas la route circulaire")
	verifier(DonneesCentre.LONGUEUR_BRAS >= DonneesReseau.RAYON_ROUTE - DonneesReseau.LARGEUR_ROUTE * 0.5 - 6.0, "et la rejoignent")
	verifier(DonneesCentre.LARGEUR_ROUTE + 2.0 * DonneesCentre.LARGEUR_TROTTOIR < DonneesCentre.FACADE * 2.0, "façades hors des trottoirs")


func test_emplacements_solo_inchanges() -> void:
	MondeJeu.regler_solo()
	var q := Quartier.new()
	verifier_egal(q.emplacement("boulangerie", Quartier.BOULANGERIE)["pos"], Quartier.BOULANGERIE, "solo : la boulangerie reste en face de l'école")
	verifier_egal(q.emplacement("casino", Vector3.ZERO)["lacet"], 0.0, "solo : pas de lacet")
	MondeJeu.regler_en_ligne(3)
	var e := q.emplacement("kevin", Quartier.KEVIN)
	verifier(e["pos"] != Quartier.KEVIN, "en ligne : Kévin est au bord des routes du centre")
	MondeJeu.regler_solo()
	q.free()


func test_roulette_la_bille_se_pose_dans_la_case_tiree() -> void:
	var vue := RouletteVue.new()
	vue.lancer(17, 3.0)
	verifier(vue.en_cours(), "la roulette tourne")
	var pas := TAU / Casino.CASES_ROULETTE
	var avant := vue.angle_bille_relatif()
	verifier(avant > (17.0 + 0.5) * pas + TAU * 3.0, "au départ la bille a encore plusieurs tours à faire")
	for i in 100:
		vue.avancer(0.05)
	verifier(not vue.en_cours(), "fin du lancer")
	verifier_proche(vue.angle_bille_relatif(), (17.0 + 0.5) * pas, 0.0001, "la bille est dans la case tirée")
	verifier_egal(vue.historique, [17] as Array[int], "le numéro rejoint l'historique")
	vue.free()


func test_casino_tables() -> void:
	verifier(CasinoSite.JEUX.size() == 5, "pas de nouveau jeu : crash, mines, plinko, sous, roulette")
	for jeu in CasinoSite.JEUX:
		verifier(Textes.t("casino." + jeu) != "casino." + jeu, "texte du jeu %s" % jeu)
	verifier(Equilibrage.CASINO_ROULETTE_DUREE_S > 1.0, "le lancer de la roulette se voit")