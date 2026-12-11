extends "res://tests/cas_de_test.gd"
## v0.7 : Rush, cartes, prospect doré, pauses, casino, fiches et migration v8.

var p: Portefeuille
var stats: Dictionary
var cartes: Cartes
var rush: Rush


func avant_chaque() -> void:
	p = Portefeuille.new()
	stats = {}
	cartes = Cartes.new(stats)
	cartes.rng.seed = 7
	rush = Rush.new(stats, cartes)


func _ecole(id: String = "nantes") -> ModeleEcole:
	var m := ModeleEcole.new(id, p, stats)
	m.cartes = cartes
	m.rush = rush
	m.rng.seed = 3
	return m


func test_rush() -> void:
	rush.action()
	verifier_egal(rush.enchainees, 0, "pas de Rush avant le premier diplômé")
	stats["eleves_diplomes"] = 1.0
	for i in Equilibrage.RUSH_SEUILS[0]:
		rush.action()
	verifier_proche(rush.multiplicateur(), Equilibrage.RUSH_MULTIPLICATEURS[0])
	verifier_proche(float(stats["rushs"]), 1.0)
	rush.avancer(rush.fenetre_s() + 0.1)
	verifier_proche(rush.multiplicateur(), 1.0, 0.001, "le combo retombe")
	rush.lancer_folie()
	verifier_proche(rush.multiplicateur(), Equilibrage.DORE_FOLIE_FACTEUR)


func test_cartes() -> void:
	verifier_egal(Cartes.seuil(0), 4)
	verifier_egal(Cartes.seuil(1), 10)
	verifier_egal(Cartes.seuil(2), 18)
	verifier(not cartes.en_attente())
	stats["eleves_diplomes"] = 4.0
	var offre := cartes.proposer().duplicate()
	verifier_egal(offre.size(), 3)
	verifier(offre[0] != offre[1] and offre[1] != offre[2] and offre[0] != offre[2], "sans doublon")
	verifier_egal(cartes.proposer(), offre, "l'offre ne change pas tant qu'on n'a pas choisi")
	verifier(cartes.choisir(offre[0]))
	verifier(not cartes.en_attente() and not cartes.choisir(offre[0]), "une carte par promotion")
	var copie := Cartes.new({})
	copie.depuis_dictionnaire(JSON.parse_string(JSON.stringify(cartes.vers_dictionnaire())))
	verifier_egal(int(copie.possedees[offre[0]]), 1)
	verifier_egal(copie.choisies, 1)
	for id: String in DonneesCartes.LISTE:
		verifier(Textes.TEXTES.has("carte.%s.nom" % id) and Textes.TEXTES.has("carte.%s.desc" % id), id)


func test_cartes_augmentent_les_revenus() -> void:
	var m := _ecole()
	m.file_prospects.append(30.0)
	m.accueillir()
	var avant := m.revenu_par_seconde()
	cartes.possedees["prestige"] = 1
	verifier_proche(m.revenu_par_seconde(), avant * 1.5)


func test_prospect_dore() -> void:
	var m := _ecole()
	m.avancer(Equilibrage.DORE_INTERVALLE_S * 2.0)
	verifier_proche(m.dore_restant, 0.0, 0.001, "pas de doré au tout début")
	verifier(m.attraper_dore().is_empty())
	stats["employes_embauches"] = 1.0
	var types := {}
	for i in 40:
		m.file_prospects.clear()
		m.faire_venir_dore()
		var avant := p.argent
		var r := m.attraper_dore()
		types[r["type"]] = true
		if r["type"] == "jackpot":
			verifier(p.argent > avant, "jackpot versé")
		elif r["type"] == "pluie":
			verifier_egal(m.file_prospects.size(), Equilibrage.DORE_PLUIE)
	verifier_egal(types.size(), 3, "les trois récompenses sortent")
	m.faire_venir_dore()
	m.avancer(Equilibrage.DORE_DUREE_S + 0.1)
	verifier_proche(m.dore_restant, 0.0, 0.001, "il repart")


func test_pauses() -> void:
	var pauses := Pauses.new(stats, cartes)
	verifier(pauses.prendre("clope"))
	verifier(not pauses.prendre("clope"), "recharge")
	verifier_proche(pauses.facteur_vitesse(), 2.0)
	pauses.avancer(Equilibrage.CLOPE_DUREE_S + 0.01)
	verifier(pauses.facteur_vitesse() < 1.0 and pauses.intensite_nausee() > 0.9, "puis la nausée")
	pauses.avancer(Equilibrage.NAUSEE_DUREE_S)
	verifier_proche(pauses.facteur_vitesse(), 1.0)
	verifier(pauses.prendre("cafe"))
	verifier_proche(pauses.facteur_vitesse(), 1.3)
	pauses.avancer(Equilibrage.CAFE_DUREE_S + 0.1)
	verifier_proche(pauses.facteur_vitesse(), 1.0, 0.001, "pas de contrecoup")
	verifier(pauses.recharge("cafe") > 90.0 and pauses.recharge("clope") > 0.0)
	pauses.avancer(Equilibrage.CAFE_RECHARGE_S)
	verifier(pauses.prendre("clope") and pauses.prendre("cafe"))


func test_casino_la_maison_gagne() -> void:
	var c := Casino.new(p, stats)
	c.rng.seed = 11
	var n := 60000
	var crash := 0.0
	var plinko := 0.0
	var sous := 0.0
	var rouge := 0.0
	var mines := 0.0
	for i in n:
		crash += 2.0 if c.tirer_crash() > 2.0 else 0.0
		plinko += Casino.multiplicateur_plinko(c.tirer_plinko().count(true))
		sous += Casino.multiplicateur_rouleaux(c.tirer_rouleaux())
		rouge += Casino.multiplicateur_roulette("rouge", c.tirer_roulette())
		var m := c.tirer_mines(3)
		mines += Casino.multiplicateur_mines(3, 2) if not (m.has(0) or m.has(1)) else 0.0
	var retour := Equilibrage.CASINO_RETOUR
	verifier_proche(crash / n, retour, 0.03, "crash")
	verifier_proche(plinko / n, retour, 0.04, "plinko")
	verifier_proche(sous / n, retour, 0.12, "machine à sous")
	verifier_proche(rouge / n, 36.0 / 42.0, 0.03, "roulette")
	verifier_proche(mines / n, Equilibrage.CASINO_MINES_RETOUR, 0.03, "mines")
	verifier_proche(Casino.multiplicateur_mines(10, 12), Equilibrage.CASINO_MINES_MAX, 0.001, "gain plafonné")


func test_casino_mises() -> void:
	var c := Casino.new(p, stats)
	p.argent = 50.0
	verifier(not c.miser(51.0), "pas à crédit")
	verifier(not c.miser(0.0))
	verifier(c.miser(50.0))
	c.payer(20.0)
	verifier_proche(p.argent, 20.0)
	verifier_proche(p.total_gagne, 0.0, 0.001, "les gains du casino ne comptent pas pour l'école")
	verifier_proche(c.perte_nette(), 30.0)
	verifier(c.prendre_bonus())
	verifier(not c.prendre_bonus(), "bonus unique")


func test_fiches_une_seule_fois() -> void:
	var a := Aides.new()
	verifier_egal(a.prochaine({}, false, false), "")
	var s := {"eleves_diplomes": 3.0}
	verifier_egal(a.prochaine(s, false, false), "rush")
	a.marquer("rush")
	verifier_egal(a.prochaine(s, false, false), "pauses")
	verifier_egal(a.prochaine(s, false, true), "dore", "le doré passe devant")
	a.marquer("pauses")
	a.marquer("dore")
	verifier_egal(a.prochaine(s, false, true), "")
	a.actives = false
	verifier_egal(a.prochaine({"villes_visitees": 1.0}, true, false), "")
	for id in Aides.ORDRE:
		verifier(Textes.TEXTES.has("fiche.%s.titre" % id) and Textes.TEXTES.has("fiche.%s.texte" % id), id)


func test_migration_v7_vers_v8() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 7, "etat": {"statistiques": {"eleves_diplomes": 200.0}}})
	verifier_egal(int(d["version"]) if d.has("version") else MigrationsSauvegarde.VERSION_ACTUELLE, MigrationsSauvegarde.VERSION_ACTUELLE)
	var c := Cartes.new({"eleves_diplomes": 200.0})
	c.depuis_dictionnaire(d["etat"]["cartes"])
	var attente := 0
	while c.en_attente():
		c.choisir(c.proposer()[0])
		attente += 1
	verifier_egal(attente, 3, "trois cartes au plus pour une ancienne partie")
	var neuf := MigrationsSauvegarde.migrer({"version": 7, "etat": {}})
	verifier_egal(int(neuf["etat"]["cartes"]["choisies"]), 0)
