extends "res://tests/cas_de_test.gd"
## v0.3 : agent d'entretien, manifestation étudiante, garage, villes, déblocages, revenu affiché.

var p: Portefeuille
var m: ModeleEcole


func avant_chaque() -> void:
	p = Portefeuille.new()
	m = ModeleEcole.new("nantes", p, {})
	m.rng.seed = 42
	_sans_evenements()


func _sans_evenements() -> void:
	m.minuteur_panne = 1e9
	m.minuteur_dechet = 1e9
	m.minuteur_prospect = 1e9


func test_agent_repare_et_ramasse() -> void:
	verifier(not m.ameliorer_agent(), "pas d'argent, pas d'agent")
	p.ajouter(1e6)
	verifier(m.ameliorer_agent())
	m.agent_sieste_s = 1e9
	m.pannes.append("cafe")
	m.dechets.append(3)
	for i in 40:
		m.avancer(1.0)
	verifier_egal(m.pannes.size(), 0, "panne réparée")
	verifier_egal(m.dechets.size(), 0, "déchet ramassé")
	verifier(m.ameliorer_agent() and m.ameliorer_agent(), "deux formations")
	verifier(not m.ameliorer_agent(), "niveau 3 maximum")


func test_agent_s_endort_et_se_reveille() -> void:
	p.ajouter(1e6)
	m.ameliorer_agent()
	m.agent_sieste_s = 2.0
	m.avancer(3.0)
	verifier(m.agent_endormi)
	m.pannes.append("cafe")
	for i in 40:
		m.avancer(1.0)
	verifier_egal(m.pannes.size(), 1, "endormi, il ne répare rien")
	verifier(m.reveiller_agent())
	verifier(not m.agent_endormi)


func test_manifestation_etudiante() -> void:
	DebugEcole.inscrire(m, 2)
	_sans_evenements()
	m.satisfaction = 2.0
	for i in 8:
		m.dechets.append(i)
	m.avancer(0.1)
	verifier(m.greve_eleves, "sous 5 %, ils manifestent")
	verifier_proche(m.revenu_par_seconde(), 0.0)
	m.dechets.clear()
	m.satisfaction = Equilibrage.GREVE_ELEVES_FIN + 1.0
	m.avancer(0.1)
	verifier(not m.greve_eleves, "la manifestation cesse")
	verifier(m.revenu_par_seconde() > 0.0)


func test_ville_suivante_paie_plus() -> void:
	var rennes := ModeleEcole.new("rennes", p, {})
	verifier(rennes.nb_salles() > m.nb_salles(), "école plus grande")
	verifier(rennes.multiplicateur_ville() > m.multiplicateur_ville())
	verifier_egal(DonneesEcoles.voisine("nantes", -1), "")
	verifier_egal(DonneesEcoles.voisine("nantes", 1), "rennes")
	verifier_egal(DonneesEcoles.voisine("paris", 1), "")


func test_garage() -> void:
	var g := Garage.new(p, {})
	verifier(not g.choisir("tacot"), "pas de voiture sans permis")
	p.ajouter(Equilibrage.PERMIS_PRIX + float(Equilibrage.VOITURES["tacot"]["prix"]))
	verifier(g.acheter_permis())
	verifier(g.choisir("tacot"))
	verifier(not g.choisir("ferrari"), "trop chère")
	var copie := Garage.new(p, {})
	copie.depuis_dictionnaire(g.vers_dictionnaire())
	verifier(copie.permis)
	verifier_egal(copie.active, "tacot")


func test_migration_v4_vers_v5() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 4, "etat": {"argent": 12.0}})
	verifier_egal(int(d["version"]), MigrationsSauvegarde.VERSION_ACTUELLE)
	verifier(d["etat"].has("garage"), "garage ajouté")
	verifier_proche(float(d["etat"]["argent"]), 12.0)


func test_prix_et_rentabilite_par_ville() -> void:
	var paris := ModeleEcole.new("paris", p, {})
	verifier(m.prix_confort("clim") < Equilibrage.CONFORT["clim"]["prix"], "moins cher à Nantes")
	verifier(paris.prix_confort("clim") > m.prix_confort("clim") * 10.0, "bien plus cher à Paris")
	verifier(paris.prix_agent() > m.prix_agent())
	verifier(m.rentabilite_salle(1) > m.rentabilite_salle(0), "la salle payante rapporte plus")
	verifier_egal(m.definition["salles"][1]["postes"], 9)
	verifier_egal(paris.definition["salles"][1]["postes"], 12)


func test_personnage() -> void:
	var pj := ProfilJoueur.new(p, {})
	verifier_egal(pj.capacite_cartons(), 1)
	var lent := pj.facteur_maintien()
	verifier(lent > 1.0, "lent au début")
	verifier(not pj.ameliorer("cartons"), "sans argent")
	p.ajouter(1e6)
	verifier(pj.ameliorer("cartons") and pj.ameliorer("mains"))
	verifier_egal(pj.capacite_cartons(), 2)
	verifier(pj.facteur_maintien() < lent)
	while pj.ameliorer("mains"):
		pass
	verifier_egal(pj.prix("mains"), -1.0)
	var copie := ProfilJoueur.new(p, {})
	copie.depuis_dictionnaire(pj.vers_dictionnaire())
	verifier_egal(copie.capacite_cartons(), 2)


func test_migration_v5_vers_v6_garde_chacun_dans_sa_salle() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 5, "etat": {"ecoles": {"rennes": {
		"postes_installes": [true, true, false, false, false, false, true, false, false, false, false, false, true, false, false, false, false, false],
		"eleves": [{"id": 1, "poste": 12, "xp": 5.0}], "pannes": ["poste_12", "cafe"]}}}})
	var rennes: Dictionary = d["etat"]["ecoles"]["rennes"]
	verifier_egal(rennes["postes_installes"].size(), 27)
	verifier(rennes["postes_installes"][15], "3e salle : le poste suit")
	verifier_egal(rennes["eleves"][0]["poste"], 15)
	verifier_egal(rennes["pannes"][0], "poste_15")
	verifier(d["etat"].has("profil"))


func test_post_linkedin() -> void:
	verifier_egal(m.publier_post(), 0, "pas de bureau à Nantes")
	var rennes := ModeleEcole.new("rennes", p, {})
	verifier_egal(rennes.publier_post(), 6)
	verifier_egal(rennes.file_prospects.size(), 6)
	verifier_egal(rennes.publier_post(), 0, "temps de recharge")
	var copie := ModeleEcole.new("rennes", p, {})
	copie.depuis_dictionnaire(rennes.vers_dictionnaire())
	verifier_egal(copie.file_prospects.size(), 6, "la longue file est conservée")


func test_ville_2_rapporte_beaucoup_plus() -> void:
	var rennes := ModeleEcole.new("rennes", p, {})
	verifier(rennes.multiplicateur_ville() >= m.multiplicateur_ville() * 3.0)


func test_code_de_la_route() -> void:
	var examen := ExamenCode.new(3)
	verifier_egal(examen.questions.size(), 10)
	for i in 7:
		verifier(examen.repondre(examen.position_bonne()))
	for i in 3:
		examen.repondre((examen.position_bonne() + 1) % 3)
	verifier(examen.fini() and not examen.reussi(), "7/10 : recalé")
	var bon := ExamenCode.new(4)
	for i in 10:
		bon.repondre(bon.position_bonne() if i < 8 else (bon.position_bonne() + 1) % 3)
	verifier(bon.reussi(), "8/10 : reçu")


func test_rond_point() -> void:
	verifier(Trafic.se_touchent(Vector3.ZERO, Vector3.BACK, Vector3(1.0, 0, 0), Vector3.BACK))
	verifier(not Trafic.se_touchent(Vector3.ZERO, Vector3.BACK, Vector3(2.5, 0, 0), Vector3.BACK))
	verifier(Trafic.sur_la_route(Vector3(0, 0, 44)))
	verifier(Trafic.sur_la_route(Vector3(23, 0, 0)))
	verifier(not Trafic.sur_la_route(Vector3(5, 0, 0)), "îlot")
	verifier(not Trafic.sur_la_route(Vector3(30, 0, 30)), "pelouse")
	# Entre deux voies, une voiture qui zigzague finit par toucher
	var voie: float = Equilibrage.RONDPOINT_VOIES[0][0]
	var milieu: float = (voie + float(Equilibrage.RONDPOINT_VOIES[1][0])) / 2.0
	var ecartee := Vector3(0, 0, Trafic.rayon_zigzag(voie, PI / 2.0))
	verifier(Trafic.se_touchent(Vector3(0, 0, milieu), Vector3.RIGHT, ecartee, Vector3.RIGHT), "pas de couloir sûr")
	verifier(Trafic.rayon_zigzag(voie, -PI / 2.0) - 0.95 > Equilibrage.RONDPOINT_RAYON_ILOT, "reste sur la route")
	# Sens de circulation français : du sud vers l'est
	verifier(Trafic.direction(0.0).x > 0.9)


func test_migration_v6_vers_v7() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 6, "etat": {"garage": {"permis": true}}})
	verifier(bool(d["etat"]["garage"]["code"]))


func test_deblocage_progressif() -> void:
	verifier(not Deblocages.ameliorations({}))
	verifier(not Deblocages.personnel({}))
	verifier(not Deblocages.voiture({"salles_debloquees": 1.0}))
	verifier(Deblocages.voiture({"salles_debloquees": 1.0, "agents_embauches": 1.0}))
	verifier_egal(Deblocages.nb_conforts_visibles(0), 2)


func test_petit_revenu_visible() -> void:
	verifier(FormatNombres.revenu(0.4) != FormatNombres.revenu(0.0), "0,4 €/s ne s'affiche pas comme zéro")
