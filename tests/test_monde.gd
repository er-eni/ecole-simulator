extends "res://tests/cas_de_test.gd"
## La carte partagée : décalages des parcelles, bords de la carte, lecture des messages de présence.


func apres_chaque() -> void:
	MondeJeu.regler_solo()


func test_solo_garde_l_ancienne_carte() -> void:
	MondeJeu.regler_solo()
	verifier(not MondeJeu.en_ligne, "solo : pas en ligne")
	verifier_egal(MondeJeu.route_est, Equilibrage.ROUTE_LIMITE_X, "bout de route est")
	verifier_egal(MondeJeu.route_ouest, -Equilibrage.ROUTE_LIMITE_X, "bout de route ouest")
	verifier(MondeJeu.bord_est > MondeJeu.route_est, "la haie est après le bout de route")


func test_decalages_des_parcelles() -> void:
	MondeJeu.regler_en_ligne(3)
	verifier_egal(MondeJeu.decalage(3), 0.0, "ma parcelle est au centre")
	verifier_egal(MondeJeu.decalage(4), DonneesReseau.PAS_PARCELLE, "la voisine de droite")
	verifier_egal(MondeJeu.decalage(0), -3.0 * DonneesReseau.PAS_PARCELLE, "la première, à gauche")
	# Aller-retour entre coordonnées locales et coordonnées du monde.
	verifier_egal(MondeJeu.vers_monde(12.5), 312.5, "local -> monde")
	verifier_egal(MondeJeu.vers_local(312.5), 12.5, "monde -> local")
	MondeJeu.regler_solo()


func test_bords_couvrent_toutes_les_parcelles() -> void:
	for p in DonneesReseau.NB_PARCELLES:
		MondeJeu.regler_en_ligne(p)
		var premiere := MondeJeu.decalage(0)
		var derniere := MondeJeu.decalage(DonneesReseau.NB_PARCELLES - 1)
		verifier(MondeJeu.bord_ouest < premiere - DonneesReseau.PAS_PARCELLE * 0.5, "bord ouest au-delà de la parcelle 0 (depuis %d)" % p)
		verifier(MondeJeu.bord_est > derniere + DonneesReseau.PAS_PARCELLE * 0.5, "bord est au-delà de la dernière (depuis %d)" % p)
		verifier(MondeJeu.route_ouest > MondeJeu.bord_ouest and MondeJeu.route_est < MondeJeu.bord_est, "route dans les bords")
	MondeJeu.regler_solo()


func test_lecture_des_joueurs() -> void:
	var m := {"t": "joueurs", "j": [["Alice", 1, 101.5, 0.0, 12.0, 1.25, ""], ["Bob", 2, 210, 0.1, 5, 0, "tacot"],
		["Cassé", 1], "pas un tableau", [3, 1, 1, 1, 1, 1, ""]]}
	var liste := Protocole.lire_joueurs(m)
	verifier_egal(liste.size(), 2, "les entrées invalides sont ignorées")
	verifier(liste[0]["nom"] == "Alice" and liste[0]["parcelle"] == 1 and is_equal_approx(float(liste[0]["x"]), 101.5), "première entrée")
	verifier(liste[1]["v"] == "tacot" and liste[1]["parcelle"] == 2, "deuxième entrée (en voiture)")
	verifier(Protocole.lire_joueurs({"t": "joueurs"}).is_empty(), "message sans liste")


func test_lecture_des_parcelles() -> void:
	var m := {"t": "parcelles", "liste": [{"p": 0, "nom": "Alice", "ecole": "rennes", "en_ligne": true},
		{"p": 4, "nom": "Bob", "ecole": null, "en_ligne": false}, {"p": 99, "nom": "Hors"}, {"nom": "Sans numéro"}]}
	var liste := Protocole.lire_parcelles(m)
	verifier_egal(liste.size(), 2, "numéro hors carte ou absent ignoré")
	verifier(liste[0]["ecole"] == "rennes" and liste[0]["en_ligne"] == true, "Alice")
	verifier(liste[1]["ecole"] == "" and liste[1]["en_ligne"] == false, "école inconnue -> vide")


func test_message_position() -> void:
	var m := Protocole.message_position(101.23456, 0.04, 12.0, 1.5, "tacot")
	verifier(m["t"] == "position" and m["v"] == "tacot", "type et voiture")
	verifier(is_equal_approx(float(m["x"]), 101.23), "x arrondi au centimètre")
	var json := JSON.new()
	verifier(json.parse(JSON.stringify(m)) == OK and json.data["z"] == 12.0, "aller-retour JSON")