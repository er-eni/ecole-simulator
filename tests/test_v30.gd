extends "res://tests/cas_de_test.gd"
## v0.30 : aéroport (aéronefs, parachute, chute), grandes parcelles de maison, sauvegarde v15.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()


func apres_chaque() -> void:
	for action: String in ["avancer", "reculer", "gauche", "droite", "regarder_haut", "regarder_bas", "sauter", "courir", "vol_monter", "vol_descendre"]:
		Input.action_release(action)


func test_dix_aeronefs_complets() -> void:
	verifier_egal(Equilibrage.AERONEFS.size(), 10)
	verifier_egal(Equilibrage.AERONEFS_ORDRE.size(), 10)
	verifier_egal(ModelesAeronefs.LISTE.size(), 10)
	for id: String in Equilibrage.AERONEFS_ORDRE:
		verifier(Equilibrage.AERONEFS.has(id), id)
		verifier(ModelesAeronefs.LISTE.has(id), "modèle " + id)
		verifier(DonneesAeroport.ENVERGURES.has(id) and DonneesAeroport.EMPREINTES.has(id), "mesures " + id)
		verifier(Textes.t("aero." + id) != "aero." + id, "texte " + id)
		var d: Dictionary = Equilibrage.AERONEFS[id]
		verifier(float(d["prix"]) > 0.0 and float(d["vitesse"]) > 0.0, "valeurs " + id)
		verifier(bool(d["helico"]) or float(d["decollage"]) < float(d["vitesse"]) * 0.6, "décollage atteignable " + id)


func test_prix_du_moins_au_plus_cher() -> void:
	var precedent := 0.0
	var tries: Array = Equilibrage.AERONEFS.keys()
	tries.sort_custom(func(a: String, b: String) -> bool: return Aviation.prix(a) < Aviation.prix(b))
	for id: String in tries:
		verifier(Aviation.prix(id) > precedent, "prix croissants : " + id)
		precedent = Aviation.prix(id)
	verifier_egal(tries[0], "ulm")
	verifier_egal(tries[tries.size() - 1], "gros_porteur")
	verifier_egal(Equilibrage.PARACHUTE_PRIX, 25000.0)


func test_achat_aeronef() -> void:
	var av := EtatJeu.aviation
	verifier_egal(av.refus("ulm"), "argent")
	verifier(not av.acheter("ulm"), "pas assez d'argent")
	EtatJeu.portefeuille.argent = 200000.0
	verifier(av.acheter("ulm"), "achat")
	verifier_egal(EtatJeu.portefeuille.argent, 20000.0)
	verifier_egal(av.refus("ulm"), "deja")
	verifier_egal(av.refus("tank"), "inconnu")
	verifier(not av.acheter("ulm"), "pas deux fois")
	EtatJeu.portefeuille.argent = 1.0e10   # aucun ordre imposé : le gros porteur sans rien d'autre
	verifier(av.acheter("gros_porteur"), "dans n'importe quel ordre")


func test_achat_parachute() -> void:
	var av := EtatJeu.aviation
	verifier_egal(av.refus_parachute(), "argent")
	EtatJeu.portefeuille.argent = 30000.0
	verifier(av.acheter_parachute(), "achat")
	verifier(av.parachute, "possédé")
	verifier_egal(EtatJeu.portefeuille.argent, 5000.0)
	verifier_egal(av.refus_parachute(), "deja")


func test_sauvegarde_et_renaissance_gardent_l_aviation() -> void:
	EtatJeu.portefeuille.argent = 1.0e9
	EtatJeu.aviation.acheter("avion")
	EtatJeu.aviation.acheter_parachute()
	var d := EtatJeu.vers_dictionnaire()
	EtatJeu.demarrer_partie_temporaire()
	verifier(not EtatJeu.aviation.possede("avion"), "partie neuve")
	EtatJeu.depuis_dictionnaire(d)
	verifier(EtatJeu.aviation.possede("avion") and EtatJeu.aviation.parachute, "rechargé")
	EtatJeu.portefeuille.total_gagne = 1.0e12
	verifier(EtatJeu.renaitre() > 0, "renaissance")
	verifier(EtatJeu.aviation.possede("avion") and EtatJeu.aviation.parachute, "gardé après la renaissance")


func test_donnees_invalides_ignorees() -> void:
	EtatJeu.aviation.depuis_dictionnaire({"possedes": ["ulm", "ulm", "tank", 3], "parachute": "oui"})
	verifier_egal(EtatJeu.aviation.possedes, ["ulm"] as Array[String])
	verifier(not EtatJeu.aviation.parachute, "booléen strict")


func test_migration_v14_vers_v15() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 14, "etat": {"argent": 5.0, "peche": {}}})
	verifier_egal(int(d["version"]), MigrationsSauvegarde.VERSION_ACTUELLE)
	verifier(d["etat"].has("aviation"), "section aviation ajoutée")
	verifier(d["etat"].has("peche"), "la pêche est conservée")
	var ancien := MigrationsSauvegarde.migrer({"version": 13, "etat": {}})
	verifier(ancien["etat"].has("aviation") and ancien["etat"].has("peche"), "une v13 passe par les deux")
	verifier(MigrationsSauvegarde.VERSION_ACTUELLE >= 15)


func test_aeroport_dans_la_carte() -> void:
	var demi := DonneesAeroport.PISTE_DEMI_LONGUEUR
	for coin: Vector3 in [Vector3(DonneesAeroport.PISTE_X + DonneesAeroport.PISTE_LARGEUR * 0.5, 0, demi),
			Vector3(DonneesAeroport.PISTE_X + DonneesAeroport.PISTE_LARGEUR * 0.5, 0, -demi), Vector3(DonneesAeroport.TERMINAL_X1, 0, 100)]:
		var m := DonneesAeroport.vers_monde(coin)
		verifier(Vector2(m.x, m.z).length() < DonneesReseau.RAYON_MONDE - Equilibrage.VOL_MARGE_BORD - 5.0, "tient dans le mur d'enceinte")
	verifier(DonneesAeroport.ORIGINE.x + DonneesAeroport.TERMINAL_X1 - 70.0 > DonneesReseau.RAYON_ROUTE, "au-delà de la route circulaire (à l'abri du tir et des voitures)")
	verifier(DonneesAeroport.contient(DonneesAeroport.vers_monde(Vector3(20, 0, 0))), "l'aire est dans l'aéroport")
	verifier(not DonneesAeroport.contient(Vector3.ZERO), "le centre non")
	verifier(DonneesAeroport.AVENUE_DEBUT_X >= DonneesReseau.RAYON_ROUTE, "l'avenue part de la route circulaire")


func test_stands_sans_chevauchement() -> void:
	var zs := DonneesAeroport.z_stands()
	verifier_egal(zs.size(), 10)
	var ids: Array = Equilibrage.AERONEFS_ORDRE
	for i in ids.size() - 1:
		var a: String = ids[i]
		var b: String = ids[i + 1]
		var ecart := float(zs[b]) - float(zs[a]) - (float(DonneesAeroport.ENVERGURES[a]) + float(DonneesAeroport.ENVERGURES[b])) * 0.5
		verifier(ecart >= DonneesAeroport.ECART_STANDS - 0.01, "écart entre %s et %s" % [a, b])
	for id: String in zs:
		var l := float(DonneesAeroport.ENVERGURES[id]) * 0.5
		verifier(float(zs[id]) - l >= -DonneesAeroport.APRON_DEMI_Z and float(zs[id]) + l <= DonneesAeroport.APRON_DEMI_Z, "sur l'aire : " + id)
		var long: float = DonneesAeroport.EMPREINTES[id][2]
		verifier(DonneesAeroport.X_STAND - long * 0.5 >= DonneesAeroport.APRON_X1 and DonneesAeroport.X_STAND + long * 0.5 <= DonneesAeroport.PISTE_X - DonneesAeroport.PISTE_LARGEUR * 0.5,
			"dans la longueur de l'aire : " + id)


func test_chute_ne_blesse_pas_depuis_les_maisons() -> void:
	# Vitesse d'impact d'une chute de h mètres avec g = 16 : v = sqrt(2 g h).
	var haut_palace: float = ModelesMaisons.GABARITS["palace"][2] + 1.5
	verifier(sqrt(2.0 * Joueur.GRAVITE * haut_palace) < Equilibrage.CHUTE_DEGATS_VITESSE, "tomber du toit du palace ne blesse pas")
	verifier(sqrt(2.0 * Joueur.GRAVITE * 40.0) > Equilibrage.CHUTE_DEGATS_VITESSE, "40 m sans parachute assomme")
	verifier(Equilibrage.PARACHUTE_DESCENTE < Equilibrage.CHUTE_DEGATS_VITESSE * 0.5, "le parachute amortit")


func test_modes_assomme_ont_un_texte() -> void:
	for mode: String in ["voiture", "balle", "chute"]:
		verifier(Textes.t("pvp." + mode, {"nom": "x"}) != "pvp." + mode, mode)


func _aeronef(id: String) -> Aeronef:
	var racine := Node3D.new()
	var a := Aeronef.creer(racine, id, null)
	a.pilote = true
	a.position = Vector3(0, 0.06, 0)
	a.rotation.y = -PI * 0.5
	return a


func test_avion_decolle_et_se_pose() -> void:
	var a := _aeronef("avion")
	Input.action_press("vol_monter")
	var decolle := false
	for i in 60 * 30:
		if a.vitesse > float(a.donnees["decollage"]) * 1.1:
			Input.action_press("regarder_bas", 0.5)
		a._vol_avion(1.0 / 60.0)
		if not a.au_sol:
			decolle = true
			break
	verifier(decolle, "décolle une fois la vitesse atteinte")
	verifier(a.position.x > 0.0 and a.position.x < 200.0, "décolle sur une distance raisonnable (%.0f m)" % a.position.x)
	Input.action_release("regarder_bas")
	Input.action_release("vol_monter")
	Input.action_press("vol_descendre")   # gaz coupés : ça redescend (décrochage compris) sans jamais s'écraser à vitesse douce
	var sol := false
	for i in 60 * 120:
		a._vol_avion(1.0 / 60.0)
		if a.au_sol:
			sol = true
			break
	verifier(sol, "finit par se poser")
	a.get_parent().free()


func test_avion_trop_lent_ne_decolle_pas() -> void:
	var a := _aeronef("jet_gros")
	Input.action_press("vol_monter")
	Input.action_press("regarder_bas")
	for i in 60 * 3:
		a._vol_avion(1.0 / 60.0)
	verifier(a.au_sol, "pas de décollage tant que la vitesse est trop faible")
	verifier(a.position.y < 0.2, "reste au sol")
	a.get_parent().free()


func test_helicoptere_monte_et_stationne() -> void:
	var a := _aeronef("helico")
	Input.action_press("vol_monter")
	for i in 60 * 3:
		a._vol_helico(1.0 / 60.0)
	verifier(a.position.y > 15.0, "monte à la verticale (%.1f m)" % a.position.y)
	Input.action_release("vol_monter")
	for i in 60 * 3:   # le temps de freiner la montée
		a._vol_helico(1.0 / 60.0)
	var y := a.position.y
	for i in 60 * 3:
		a._vol_helico(1.0 / 60.0)
	verifier_proche(a.position.y, y, 0.5, "stationnaire : pas de chute sans commande")
	verifier(not a.au_sol, "en l'air")
	a.get_parent().free()


func test_aeronef_reste_dans_la_carte() -> void:
	var a := _aeronef("avion")
	a.position = Vector3(0.0, 100.0, MondeJeu.centre().z + 900.0)
	a._limiter_a_la_carte()
	verifier(absf(a.position.z - MondeJeu.centre().z) <= DonneesReseau.RAYON_MONDE, "retenu par le mur d'enceinte")
	a.position.y = 5000.0
	a._limiter_a_la_carte()
	verifier_egal(a.position.y, Equilibrage.VOL_PLAFOND)
	a.get_parent().free()


func test_parcelles_agrandies() -> void:
	verifier(DonneesMaisons.LARGEUR >= 29.0 and DonneesMaisons.PROFONDEUR >= 32.0, "parcelles plus grandes")
	verifier(float(ModelesMaisons.GABARITS["palace"][0]) >= 27.0, "palace plus imposant")
	verifier(float(ModelesMaisons.GABARITS["chateau"][0]) > 20.0 and float(ModelesMaisons.GABARITS["manoir"][0]) > 24.0, "château et manoir plus larges")
