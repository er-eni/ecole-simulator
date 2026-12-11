extends "res://tests/cas_de_test.gd"
## v0.21 : passants partagés, joueur contre joueur, grand circuit et meilleurs temps, niveaux de détail.


func avant_chaque() -> void:
	MondeJeu.regler_solo()


func apres_chaque() -> void:
	MondeJeu.regler_solo()


# ----- Passants partagés -----

func test_parcours_des_passants_identique_pour_tous_et_sur_la_route() -> void:
	var marge := DonneesReseau.PNJ_BALANCEMENT_M + 0.01
	for numero in DonneesReseau.PNJ_NOMBRE:
		for t: float in [0.0, 17.3, 1000.0, 1.7e9 + 42.0]:
			var a := ParcoursPnj.position(numero, t)
			verifier(a == ParcoursPnj.position(numero, t), "même heure, même endroit")
			var rayon := Vector2(a.x, a.z).length()
			verifier(absf(rayon - DonneesReseau.RAYON_ROUTE) <= marge, "le passant %d reste sur la route et ses trottoirs (%.2f)" % [numero, rayon])
		# Il marche à une vitesse humaine.
		var d := ParcoursPnj.position(numero, 500.0).distance_to(ParcoursPnj.position(numero, 501.0))
		verifier(d > 0.3 and d < Equilibrage.PNJ_VITESSE_MARCHE * 1.6, "vitesse du passant %d : %.2f m/s" % [numero, d])
	verifier(ParcoursPnj.position(0, 0.0) != ParcoursPnj.position(1, 0.0), "chacun son parcours")
	verifier(ParcoursPnj.position(3, 0.0) != ParcoursPnj.position(3, 60.0), "ils avancent")
	for numero in DonneesReseau.PNJ_NOMBRE:
		verifier(Modeles.PERSONNAGES.has(ParcoursPnj.modele(numero)), "modèle valide")


func test_lecture_etat_des_passants() -> void:
	var etat := Protocole.lire_pnj_etat({"t": "pnj_etat", "heure": 1.7e12, "morts": [[3, 1.7e12 - 5000.0], [99, 1.0], ["x", 2], [4], 7]})
	verifier_egal((etat["morts"] as Dictionary).size(), 1, "seul le passant valide est gardé")
	verifier((etat["morts"] as Dictionary).has(3), "le n° 3")
	verifier_egal(float(etat["heure"]), 1.7e12, "heure du serveur")
	verifier_egal(Protocole.lire_pnj_etat({"morts": "?"})["morts"], {}, "liste invalide")
	verifier_egal(Protocole.lire_pnj_mort({"id": 5, "ts": 123.0, "par": "Alice"})["id"], 5, "mort valide")
	verifier(Protocole.lire_pnj_mort({"id": 500, "ts": 1.0}).is_empty(), "n° hors limites")
	verifier(Protocole.lire_pnj_mort({"id": 1}).is_empty(), "sans date")
	verifier_egal(Protocole.message_pnj_ecrase(7), {"t": "pnj_ecrase", "id": 7}, "message d'envoi")


func test_regles_des_passants_identiques_au_serveur() -> void:
	var source := FileAccess.get_file_as_string("res://serveur/src/pnj.js")
	verifier(source.contains("PNJ_NOMBRE = %d;" % DonneesReseau.PNJ_NOMBRE), "nombre de passants")
	verifier(source.contains("PNJ_MORT_MS = %d_000;" % int(Equilibrage.ECRASE_DUREE_S)), "durée à terre")


# ----- Joueur contre joueur -----

func test_lecture_de_l_assommage() -> void:
	var c := Protocole.lire_pvp_assomme({"t": "pvp_assomme", "par": "Bob", "mode": "voiture", "duree_ms": 4800})
	verifier_egal(c["par"], "Bob", "qui")
	verifier_egal(c["mode"], "voiture", "comment")
	verifier_proche(float(c["duree_s"]), 4.8, 0.001, "durée")
	var long := Protocole.lire_pvp_assomme({"par": "Bob", "mode": "balle", "duree_ms": 600000})
	verifier_proche(float(long["duree_s"]), DonneesReseau.PVP_ASSOMME_S, 0.001, "le serveur ne peut pas m'assommer plus longtemps que prévu")
	verifier(Protocole.lire_pvp_assomme({"par": "Bob", "mode": "poing"}).is_empty(), "mode inconnu")
	verifier(Protocole.lire_pvp_assomme({"mode": "balle"}).is_empty(), "sans nom")
	verifier_egal(Protocole.message_pvp_touche("Bob", "balle"), {"t": "pvp_touche", "cible": "Bob", "mode": "balle"}, "message")


func test_protection_et_drapeaux_des_joueurs() -> void:
	var liste := Protocole.lire_joueurs({"j": [["Bob", 1, 1.0, 0.0, 2.0, 0.5, "", 3], ["Eve", 2, 0.0, 0.0, 0.0, 0.0, ""]]})
	verifier_egal(liste.size(), 2, "les deux formats (avec et sans drapeaux) sont lus")
	verifier_egal(int(liste[0]["e"]), 3, "assommé et protégé")
	verifier((int(liste[0]["e"]) & Protocole.ETAT_ASSOMME) != 0 and (int(liste[0]["e"]) & Protocole.ETAT_PROTEGE) != 0, "drapeaux")
	verifier_egal(int(liste[1]["e"]), 0, "sans drapeaux : rien")
	verifier_proche(Protocole.lire_pvp_protege({"duree_ms": 9500}), 9.5, 0.001, "protection à l'arrivée")
	verifier_proche(Protocole.lire_pvp_protege({"duree_ms": 999999}), DonneesReseau.PVP_PROTECTION_S, 0.001, "bornée")
	verifier_proche(Protocole.lire_pvp_protege({"duree_ms": "x"}), 0.0, 0.001, "invalide")
	var coup := Protocole.lire_pvp_assomme({"par": "Bob", "mode": "balle", "duree_ms": 5000, "protege_ms": 15000})
	verifier_proche(float(coup["protege_s"]), 15.0, 0.001, "protégé aussi pendant le réveil")


func test_regles_pvp_identiques_au_serveur() -> void:
	var source := FileAccess.get_file_as_string("res://serveur/src/pvp.js")
	verifier(source.contains("ASSOMME_MS = %d_000;" % int(DonneesReseau.PVP_ASSOMME_S)), "durée de l'assommage")
	verifier(source.contains("PORTEE_VOITURE_M = %d;" % int(DonneesReseau.PVP_PORTEE_VOITURE_M)), "portée de la voiture")
	verifier(source.contains("PROTECTION_MS = %d_000;" % int(DonneesReseau.PVP_PROTECTION_S)), "durée de la protection")
	verifier(source.contains("RAYON_LIBRE_M = %d;" % int(Balistique.rayon_libre())), "zone libre : la route et ses trottoirs")
	verifier(DonneesReseau.PVP_PORTEE_VOITURE_M > Equilibrage.ECRASE_DEMI_LONGUEUR * 2.0, "la portée couvre la voiture")


func test_ecran_assomme_se_construit() -> void:
	var ecran := EcranAssomme.new()
	ecran.montrer("Bob", "voiture", 5.0)
	verifier(ecran.get_child_count() >= 2, "fond et textes")
	ecran.free()


# ----- Circuits -----

func _longueur(trace: Array[Vector3]) -> float:
	var total := 0.0
	for i in trace.size():
		total += trace[i].distance_to(trace[(i + 1) % trace.size()])
	return total


func test_grand_circuit_propre_et_plus_grand() -> void:
	var petit := Circuit.tracer("piste")
	var grand := Circuit.tracer("grand")
	verifier_egal(grand.size(), DonneesCircuits.controle("grand").size() * Circuit.SUBDIVISIONS, "points du tracé")
	verifier(_longueur(grand) > _longueur(petit) * 2.0, "au moins deux fois plus long (%.0f m contre %.0f m)" % [_longueur(grand), _longueur(petit)])
	# Deux parties éloignées du tracé ne se touchent jamais (route + murets d'un côté et de l'autre).
	var ecart_min := INF
	for i in grand.size():
		for j in range(i + 1, grand.size()):
			if mini(j - i, grand.size() - (j - i)) < 12:
				continue
			ecart_min = minf(ecart_min, grand[i].distance_to(grand[j]))
	verifier(ecart_min > Circuit.LARGEUR * 2.5, "le circuit ne se recoupe pas (écart minimal %.1f m)" % ecart_min)
	# Départ au milieu d'une ligne droite, vers l'est comme sur la piste d'essai.
	var depart := grand[Circuit.INDICE_DEPART]
	var suite := grand[Circuit.INDICE_DEPART + 1]
	verifier(suite.x > depart.x and absf(suite.z - depart.z) < 0.5, "ligne de départ en ligne droite, vers +x")
	# La grille de départ tient sur la ligne droite.
	verifier(depart.x - 40.0 > grand[0].x - 20.0, "assez de place derrière la ligne")
	var portes := Circuit.portes("grand")
	verifier_egal(portes.size(), 4, "quatre portes")
	for i in portes.size():
		verifier(portes[i].distance_to(portes[(i + 1) % 4]) > Chrono.RAYON_PORTE * 3.0, "portes bien séparées")
	# Les points sont dans la dalle.
	var dalle := DonneesCircuits.dalle("grand")
	var centre := DonneesCircuits.centre_dalle("grand")
	for p: Vector3 in grand:
		verifier(absf(p.x - centre.x) < dalle.x * 0.5 - 12.0 and absf(p.z - centre.z) < dalle.z * 0.5 - 12.0, "dans la dalle")


func test_circuits_proposes() -> void:
	verifier_egal(DonneesCircuits.disponibles(), ["piste"], "solo : la piste d'essai seulement")
	MondeJeu.regler_en_ligne(0)
	verifier_egal(DonneesCircuits.disponibles(), ["piste", "grand"], "en ligne : les deux")
	var d := ChoixCircuit.destinations()
	for attendu: String in ["piste", "grand", "rondpoint", "course", "course_grand"]:
		verifier(d.has(attendu), "destination " + attendu)
	verifier_egal(ChoixCircuit.circuit_de("course_grand"), "grand", "course sur le grand circuit")
	verifier_egal(ChoixCircuit.circuit_de("course"), "piste", "course sur la piste")
	verifier_egal(ChoixCircuit.circuit_de("piste"), "piste", "piste")
	verifier_egal(ChoixCircuit.circuit_de("rondpoint"), "", "le rond-point n'est pas un circuit")


func test_circuits_identiques_au_serveur() -> void:
	var source := FileAccess.get_file_as_string("res://serveur/src/circuits.js")
	for id in DonneesCircuits.IDS:
		var attendu := "%s: { tempsMinTourMs: %d_000 }" % [id, int(DonneesCircuits.temps_min_s(id))]
		verifier(source.contains(attendu), "le serveur a « %s »" % attendu)
	verifier(source.contains("RECORDS_AFFICHES = %d;" % DonneesReseau.RECORDS_AFFICHES), "4 meilleurs temps")
	var circuit := Circuit.new()
	verifier(circuit.id_circuit == "piste", "piste par défaut")
	circuit.free()


func test_lecture_des_records() -> void:
	var m := Protocole.lire_records({"t": "records", "circuit": "grand", "liste": [{"nom": "Alice", "temps": 64.25},
		{"nom": 5, "temps": 1.0}, {"nom": "Bob", "temps": "x"}, {"nom": "Cl", "temps": 70.0}, {"nom": "D", "temps": 71.0},
		{"nom": "E", "temps": 72.0}, {"nom": "F", "temps": 73.0}]})
	verifier_egal(m["circuit"], "grand", "circuit")
	verifier_egal((m["liste"] as Array).size(), DonneesReseau.RECORDS_AFFICHES, "au plus 4 lignes, lignes invalides ignorées")
	verifier_egal(m["liste"][0]["nom"], "Alice", "le premier")
	verifier(Protocole.lire_records({"circuit": "inconnu", "liste": []}).is_empty(), "circuit inconnu")
	verifier_egal(Protocole.message_record("piste", 28.456), {"t": "record_envoi", "circuit": "piste", "temps": 28.46}, "message")
	verifier_egal(Protocole.message_course_rejoindre("grand"), {"t": "course_rejoindre", "circuit": "grand"}, "salle du grand circuit")


func test_texte_du_tableau_des_records() -> void:
	var texte := TableauRecords.texte("piste", {"piste": [{"nom": "Alice", "temps": 28.4}, {"nom": "Bob", "temps": 30.0}]})
	verifier(texte.contains("1. Alice") and texte.contains("28.40") and texte.contains("2. Bob"), "lignes classées")
	verifier_egal(texte.count("\n"), 2, "titre + 2 lignes")
	verifier_egal(TableauRecords.texte("piste"), "", "hors ligne : pas de tableau")
	MondeJeu.regler_en_ligne(0)
	verifier(TableauRecords.texte("grand").contains(Textes.t("records.vide")), "en ligne, sans temps : on invite à jouer")


# ----- Optimisation -----

func test_niveaux_de_detail_ordonnes() -> void:
	verifier(Equilibrage.PNJ_LOD_OMBRE_M < Equilibrage.PNJ_LOD_ANIMATION_M, "l'ombre part avant l'animation")
	verifier(Equilibrage.PNJ_LOD_ANIMATION_M < Equilibrage.PNJ_LOD_MASQUE_M, "l'animation part avant le masquage")
	verifier(Equilibrage.PNJ_LOD_INTERVALLE_S > 0.0, "recalcul espacé")