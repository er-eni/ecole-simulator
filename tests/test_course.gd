extends "res://tests/cas_de_test.gd"
## Course à plusieurs : prime du podium, grille, lecture des messages du serveur.


func test_prime_du_podium() -> void:
	var base := roundf(maxf(Equilibrage.COURSE_PRIME_MINI, 10.0 * Equilibrage.COURSE_PRIME_S))
	verifier_egal(CourseEnLigne.prime(1, 4, 10.0), base * 3.0, "le vainqueur touche le triple")
	verifier_egal(CourseEnLigne.prime(2, 4, 10.0), base * 2.0, "le deuxième le double")
	verifier_egal(CourseEnLigne.prime(3, 4, 10.0), base, "le troisième la base")
	verifier_egal(CourseEnLigne.prime(4, 4, 10.0), 0.0, "pas de prime après le podium")
	verifier_egal(CourseEnLigne.prime(0, 4, 10.0), 0.0, "pas arrivé : rien")
	verifier_egal(CourseEnLigne.prime(1, Equilibrage.COURSE_PILOTES_PRIME_MINI - 1, 10.0), 0.0, "trop peu d'arrivés : rien")
	verifier_egal(CourseEnLigne.prime(1, 3, 0.0), Equilibrage.COURSE_PRIME_MINI * 3.0, "au moins la prime minimale")


func test_grille_de_depart() -> void:
	var vues: Dictionary = {}
	for i in DonneesReseau.NB_PARCELLES:
		var p := CourseEnLigne.place_grille(i)
		verifier(p.x <= -9.0 + 0.001, "derrière la ligne (hors de la porte de départ)")
		verifier(absf(p.y) < Circuit.LARGEUR * 0.5 - 1.5, "dans la largeur de la piste")
		vues[p] = true
	verifier_egal(vues.size(), DonneesReseau.NB_PARCELLES, "chaque pilote a sa place")
	verifier(Chrono.RAYON_PORTE < 9.0, "la grille ne déclenche pas le chrono")


func test_lecture_des_messages_de_course() -> void:
	var pos := Protocole.lire_course_pos({"t": "course_pos", "j": [["Alice", 1.5, -2.0, 0.3, "kart"], ["Bob", "x", 0, 0, "kart"], ["Cl", 1, 2], 7]})
	verifier_egal(pos.size(), 1, "seule la ligne valide est gardée")
	verifier_egal(pos[0]["nom"], "Alice", "nom")
	verifier(is_equal_approx(float(pos[0]["x"]), 1.5) and is_equal_approx(float(pos[0]["z"]), -2.0), "coordonnées")
	verifier_egal(Protocole.lire_course_pos({"j": "pas une liste"}).size(), 0, "liste invalide")
	var cl := Protocole.lire_classement([{"nom": "Bob", "rang": 1, "temps": 41500}, {"nom": "Alice", "rang": 0, "temps": null}, 5])
	verifier_egal(cl.size(), 2, "ligne invalide ignorée")
	verifier(is_equal_approx(float(cl[0]["temps"]), 41.5), "millisecondes -> secondes")
	verifier_egal(cl[1]["rang"], 0, "pas arrivé")
	var moi := CourseEnLigne.rang_de(cl, "Bob")
	verifier_egal(moi["rang"], 1, "mon rang")
	verifier_egal(moi["arrives"], 1, "un seul arrivé")
	verifier_egal(Protocole.lire_noms(["a", 3, "b"]).size(), 2, "noms : on garde les textes")
	var m := Protocole.message_course_pos(1.2345, -3.0, 0.5, "kart")
	verifier_egal(m["t"], "course_pos", "type")
	verifier(is_equal_approx(float(m["x"]), 1.23), "position arrondie")


func test_course_proposee_en_ligne_seulement() -> void:
	MondeJeu.regler_solo()
	verifier(not ChoixCircuit.destinations().has("course"), "solo : pas de course à plusieurs")
	MondeJeu.regler_en_ligne(0)
	verifier(ChoixCircuit.destinations().has("course"), "en ligne : course proposée")
	MondeJeu.regler_solo()