extends "res://tests/cas_de_test.gd"
## v0.8 : le quartier (Maison Beurre-Salé, Kévin, pétanque) et la migration v9.

var p: Portefeuille
var stats: Dictionary
var cartes: Cartes
var pauses: Pauses
var boul: Boulangerie
var ecole: ModeleEcole


func avant_chaque() -> void:
	p = Portefeuille.new()
	p.argent = 1_000_000.0
	stats = {}
	cartes = Cartes.new(stats)
	cartes.rng.seed = 5
	pauses = Pauses.new(stats, cartes)
	boul = Boulangerie.new(p, stats, cartes, pauses)
	ecole = ModeleEcole.new("quimper", p, stats)
	ecole.boulangerie = boul


func test_lieux_ville_par_ville() -> void:
	for ville in DonneesEcoles.ORDRE:
		verifier(DonneesQuartier.present("armurerie", ville), "armurerie à %s" % ville)
	verifier(not DonneesQuartier.present("boulangerie", "niort"))
	verifier(DonneesQuartier.ouvert("quimper") and DonneesQuartier.present("kevin", "paris"))
	verifier(not DonneesQuartier.present("salon", "bordeaux") and DonneesQuartier.present("salon", "lyon"))


func test_prix_indexes_sur_les_revenus() -> void:
	verifier_proche(Boulangerie.prix("cookie", 0.0, 5.0), 1000.0)
	verifier_proche(Boulangerie.prix("cookie", 100.0, 5.0), 12000.0)


func test_patisseries() -> void:
	var cible := ecole.satisfaction_cible()
	verifier_egal(boul.acheter("flan", 100.0, ecole), "ok")
	verifier_proche(ecole.satisfaction_cible(), cible + Equilibrage.FLAN_SATISFACTION)
	verifier_egal(boul.acheter("eclair", 100.0, ecole), "ok")
	verifier(boul.facteur_vitesse() > 1.0 and boul.facteur_maintien() < 1.0)
	verifier_egal(boul.acheter("cookie", 100.0, ecole), "ok")
	verifier_proche(boul.multiplicateur_revenus(), Equilibrage.COOKIE_REVENUS)
	verifier_egal(boul.acheter("boite", 100.0, ecole), "calme", "pas de grève, pas de boîte")
	verifier_egal(boul.acheter("flan", 100.0, ecole), "foie", "le 4e gâteau passe mal")
	verifier(pauses.intensite_nausee() > 0.9 and pauses.facteur_vitesse() < 1.0)
	boul.avancer(Equilibrage.COOKIE_DUREE_S + 0.1)
	verifier_proche(boul.multiplicateur_revenus(), 1.0)


func test_stock_et_fournee() -> void:
	verifier_egal(boul.acheter("kouign", 100.0, ecole), "ok")
	cartes.garantie_rare = false
	verifier_egal(boul.acheter("kouign", 100.0, ecole), "stock")
	boul.avancer(Equilibrage.FOURNEE_INTERVALLE_S + 0.1)
	p.argent = 5.0
	verifier_egal(boul.acheter("kouign", 100.0, ecole), "argent")


func test_kouign_carte_rare() -> void:
	stats["eleves_diplomes"] = 4.0
	cartes.proposer()
	boul.acheter("kouign", 100.0, ecole)
	for id: String in cartes.proposer():
		verifier(int(DonneesCartes.LISTE[id]["rarete"]) >= 1, "rare au moins : " + id)
	var copie := Cartes.new({})
	copie.depuis_dictionnaire(JSON.parse_string(JSON.stringify(cartes.vers_dictionnaire())))
	verifier(copie.garantie_rare, "gardée dans la sauvegarde")
	cartes.choisir(cartes.proposer()[0])
	verifier(not cartes.garantie_rare)


func test_boite_calme_la_greve() -> void:
	ecole.profs = 1
	ecole.pannes.append("cafe")
	ecole.avancer(Equilibrage.GREVE_DELAI_S + 1.0)
	verifier(ecole.greve)
	verifier_egal(boul.acheter("boite", 100.0, ecole), "ok")
	verifier(not ecole.greve)
	ecole.avancer(Equilibrage.GREVE_DELAI_S + 1.0)
	verifier(not ecole.greve, "calme garanti un moment")


func test_kevin_prend_plus_qu_il_ne_rend() -> void:
	for retrait_apres: int in [1, 3, 6, 99]:
		var k := Startup.new(p, stats)
		k.rng.seed = 21 + retrait_apres
		var n := 20000
		for i in n:
			p.argent = 10000.0
			k.investir(10000.0)
			while k.en_cours and k.tours < retrait_apres:
				k.tour()
			k.retirer()
		var retour := k.recupere_total / k.investi_total
		verifier(retour < 0.9 and (retour > 0.2 or retrait_apres > 6), "retour %.2f après %d" % [retour, retrait_apres])


func test_kevin_monuments() -> void:
	var k := Startup.new(p, stats)
	verifier(not k.investir(Equilibrage.KEVIN_MISE_MINI - 1.0))
	for i in DonneesQuartier.MONUMENTS.size() + 1:
		verifier(k.investir(5000.0))
		var avant := p.argent
		k.abandonner()
		verifier_proche(p.argent, avant, 0.001, "abandon : rien n'est rendu")
	verifier_egal(k.monuments.size(), DonneesQuartier.MONUMENTS.size())
	var copie := Startup.new(p, {})
	copie.depuis_dictionnaire(JSON.parse_string(JSON.stringify(k.vers_dictionnaire())))
	verifier_egal(copie.monuments, k.monuments)


func test_textes_du_quartier() -> void:
	for id in DonneesQuartier.PATISSERIES:
		for cle: String in ["patisserie." + id, "patisserie." + id + ".effet", "boulangerie.merci." + id]:
			verifier(Textes.TEXTES.has(cle), cle)
	for type: String in Equilibrage.KEVIN_EVENEMENTS:
		for i in int(Equilibrage.KEVIN_EVENEMENTS[type][2]):
			verifier(Textes.TEXTES.has("kevin.%s_%d" % [type, i + 1]), "%s %d" % [type, i + 1])
	for m in DonneesQuartier.MONUMENTS:
		verifier(Textes.TEXTES.has("monument." + m), m)


func test_petanque_viser() -> void:
	var partie := Petanque.new()
	partie.rng.seed = 2
	partie.boules[0]["pos"] = Vector2(1.0, 7.0)
	var v := Petanque.viser(Vector2(1.0, 6.5), false)
	verifier(partie.lancer(v.x, v.y, false))
	verifier(not partie.lancer(v.x, v.y, false), "une boule à la fois")
	partie.avancer(10.0)
	var pos: Vector2 = partie.boules[1]["pos"]
	verifier(pos.distance_to(Vector2(1.0, 6.5)) < 0.15, "pointée près de la cible : %s" % pos)


func test_petanque_tir_et_points() -> void:
	var partie := Petanque.new()
	partie.boules[0]["pos"] = Vector2(0.0, 7.0)
	partie.lancer(0.0, Petanque.viser(Vector2(0.0, 6.6), false).y, false)
	partie.avancer(10.0)
	partie.suite()
	verifier_egal(partie.tour, Petanque.MARIUS, "qui n'a pas le point joue")
	var cible: Vector2 = partie.boules[1]["pos"]
	var v := Petanque.viser(cible, true)
	partie.lancer(v.x, v.y, true)
	partie.avancer(10.0)
	verifier((partie.boules[1]["pos"] as Vector2).distance_to(cible) > 0.5, "le tir chasse la boule")


func test_petanque_partie_entiere() -> void:
	var partie := Petanque.new()
	partie.rng.seed = 9
	var coups := 0
	while not partie.terminee() and coups < 500:
		var c := partie.coup_marius()
		partie.lancer(c["angle"], c["puissance"], c["tir"])
		partie.avancer(20.0)
		coups += 1
		var r := partie.suite()
		if not r.is_empty() and not partie.terminee():
			partie.nouvelle_mene()
	verifier(partie.terminee(), "la partie se termine (%d coups)" % coups)


func test_fiche_quartier() -> void:
	var a := Aides.new()
	verifier_egal(a.prochaine({}, false, false, "rennes"), "")
	verifier_egal(a.prochaine({}, false, false, "quimper"), "quartier")


func test_migration_v8_vers_v9() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 8, "etat": {"argent": 12.0}})
	verifier(d["etat"].has("boulangerie") and d["etat"].has("startup"))
	var b := Boulangerie.new(p, stats, cartes, pauses)
	b.depuis_dictionnaire(d["etat"]["boulangerie"])
	verifier_egal(int(b.stock["flan"]), int(Equilibrage.PATISSERIES["flan"]["stock"]), "vitrine pleine")
