extends "res://tests/cas_de_test.gd"
## v0.10 : technicien qui installe, écrasements, Burger Bazar, basket, salon de l'auto.

var p: Portefeuille
var m: ModeleEcole


func avant_chaque() -> void:
	p = Portefeuille.new()
	p.argent = 10_000_000.0
	m = ModeleEcole.new("nantes", p, {})
	m.rng.seed = 42
	m.minuteur_panne = 1e9
	m.minuteur_dechet = 1e9
	m.minuteur_prospect = 1e9


func _installes() -> int:
	return m.postes_installes.count(true)


func _agent_pendant_une_minute(niveau: int) -> void:
	while m.agent_niveau < niveau:
		m.ameliorer_agent()
	m.agent_sieste_s = 1e9
	m.cartons = 1
	for i in 60:
		m.avancer(1.0)


func test_agent_niveau_2_laisse_les_cartons() -> void:
	var avant := _installes()
	_agent_pendant_une_minute(2)
	verifier_egal(_installes(), avant)
	verifier_egal(m.cartons, 1)


func test_agent_niveau_3_installe_les_cartons() -> void:
	var avant := _installes()
	_agent_pendant_une_minute(Equilibrage.AGENT_NIVEAU_INSTALLATION)
	verifier_egal(_installes(), avant + 1)
	verifier_egal(m.cartons, 0)


func test_agent_ne_prend_pas_le_carton_du_joueur() -> void:
	m.cartons_portes = 1
	var avant := _installes()
	_agent_pendant_une_minute(3)
	verifier_egal(_installes(), avant)


func test_choc_dans_l_emprise_de_la_voiture() -> void:
	var avant := Vector3(1, 0, 0)
	verifier(Choc.touche(Vector3.ZERO, avant, Vector3(1.0, 0, 0)))
	verifier(not Choc.touche(Vector3.ZERO, avant, Vector3(6.0, 0, 0)))
	verifier(not Choc.touche(Vector3.ZERO, avant, Vector3(0, 0, 3.0)))


func test_burger_et_menu_complet() -> void:
	var b := Burger.new()
	b.rng.seed = 3
	var temps := b.temps
	verifier_egal(b.poser("tomate"), "faux", "le steak va en premier")
	verifier_proche(b.temps, temps - Equilibrage.BURGER_PENALITE_S)
	var reponse := ""
	for id in b.commande.duplicate():
		reponse = b.poser(id)
	verifier_egal(reponse, "servi")
	var f := FastFood.new()
	verifier_proche(f.terminer(2), 2 * Equilibrage.MENU_PAR_BURGER_S)
	verifier_proche(f.multiplicateur_revenus(), Equilibrage.MENU_REVENUS)
	verifier(not f.pret())
	f.avancer(Equilibrage.BURGER_RECHARGE_S + 1.0)
	verifier(f.pret())
	verifier_proche(f.multiplicateur_revenus(), 1.0)


func test_cacahuetes_dans_l_ecole() -> void:
	var avant := m.dechets.size()
	var n := m.salir(2)
	verifier_egal(m.dechets.size(), avant + n)
	verifier(n > 0)


func test_basket() -> void:
	var b := Basket.new()
	for i in Equilibrage.BASKET_SERIE_FEU:
		verifier(b.lancer(Vector2.ZERO)["panier"])
	verifier(b.en_feu())
	verifier(int(b.lancer(Vector2(0.1, -0.1))["points"]) >= 4, "doublé en feu")
	verifier(not b.lancer(Vector2(1.0, 0))["panier"])
	verifier(not b.en_feu())


func test_basket_le_cercle_passe_sur_le_panier() -> void:
	# En visant le panier, le tremblement laisse régulièrement une fenêtre de tir.
	var b := Basket.new()
	var verts := 0
	for i in 600:
		b.avancer(1.0 / 60.0)
		if Basket.dans_le_panier(b.tremblement()):
			verts += 1
	verifier(verts > 150 and verts < 550, "ni impossible ni automatique (%d/600)" % verts)


func test_flan_donne_la_nausee() -> void:
	var pauses := Pauses.new({})
	var boulangerie := Boulangerie.new(p, {}, Cartes.new({}), pauses)
	verifier_egal(boulangerie.acheter("flan", 10.0, m), "ok")
	verifier_proche(pauses.nausee_s, Equilibrage.FLAN_NAUSEE_S)
	pauses.avancer(Equilibrage.FLAN_NAUSEE_S + 0.1)
	verifier_proche(pauses.intensite_nausee(), 0.0)


func test_commandes_de_burgers_lisibles() -> void:
	var b := Burger.new()
	b.rng.seed = 7
	for i in 50:
		b.nouvelle_commande()
		verifier(b.commande[0] == "steak" and b.commande.size() >= 3 and b.commande.size() <= 4)
		for k in range(1, b.commande.size()):
			verifier(b.commande[k] != b.commande[k - 1] and Burger.INGREDIENTS.has(b.commande[k]))


func test_circuit_dans_les_limites() -> void:
	var trace := Circuit.tracer()
	var longueur := 0.0
	for i in trace.size():
		longueur += trace[i].distance_to(trace[(i + 1) % trace.size()])
		verifier(absf(trace[i].x) + Circuit.LARGEUR * 0.5 < Equilibrage.ROUTE_LIMITE_X - 4.0)
	verifier(longueur > 180.0 and longueur < 420.0, "mini circuit (%d m)" % int(longueur))
	var portes := Circuit.portes()
	for i in portes.size():
		verifier(portes[i].distance_to(portes[(i + 1) % portes.size()]) > Chrono.RAYON_PORTE * 2.0)

func test_piste_chronometree() -> void:
	var c := Chrono.new([Vector3(0, 0, 0), Vector3(20, 0, 0), Vector3(20, 0, 20)])
	verifier_egal(c.avancer(0.1, Vector3(0, 0, 0)), "depart")
	verifier_egal(c.avancer(1.0, Vector3(20, 0, 20)), "", "porte sautée")
	verifier_egal(c.avancer(1.0, Vector3(20, 0, 0)), "porte")
	verifier_egal(c.avancer(1.0, Vector3(20, 0, 20)), "porte")
	verifier_egal(c.avancer(1.0, Vector3(0, 0, 0)), "arrivee")
	verifier_proche(c.temps, 4.0)


func test_voitures_du_salon_et_bonus() -> void:
	var g := Garage.new(p)
	g.permis = true
	verifier_proche(g.multiplicateur(), 1.0)
	verifier(g.choisir("kart") and g.choisir("course"))
	verifier_proche(g.multiplicateur(), 1.0 + 2 * Equilibrage.BONUS_PAR_VOITURE)


func test_migration_depuis_v9() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 9, "etat": {}})
	verifier_egal(int(d["version"]), MigrationsSauvegarde.VERSION_ACTUELLE)
	verifier(d["etat"].has("fast_food") and not d["etat"].has("armurerie"))


func test_migration_v11_rembourse_les_armes() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 10, "etat": {"argent": 100.0,
		"armurerie": {"armes": ["glock", "ak47"]}, "statistiques": {"record_tir": 12.0}}})
	verifier_proche(float(d["etat"]["argent"]), 17100.0)
	verifier(not d["etat"].has("armurerie") and not d["etat"]["statistiques"].has("record_tir"))
