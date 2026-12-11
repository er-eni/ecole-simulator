extends "res://tests/cas_de_test.gd"
## Modèle logique de l'école : les 6 tâches, diplômes, satisfaction, personnel, sérialisation.

var p: Portefeuille
var m: ModeleEcole


func avant_chaque() -> void:
	p = Portefeuille.new()
	m = ModeleEcole.new("nantes", p, {})
	m.rng.seed = 42


## Fait arriver n prospects immédiatement.
func _prospects(n: int) -> void:
	for i in n:
		m.file_prospects.append(Equilibrage.PROSPECT_PATIENCE_S)


func test_etat_initial() -> void:
	verifier_egal(m.nb_postes_total(), 15)
	verifier_egal(m.nb_postes_installes(), 2)
	verifier_egal(m.places_totales(), 2)
	verifier_egal(m.salles_debloquees, [true, false] as Array[bool])
	verifier_egal(m.nb_eleves(), 0)


func test_arrivee_des_prospects() -> void:
	m.minuteur_prospect = 1.0
	m.avancer(1.5 / m.multiplicateur_arrivee())
	verifier_egal(m.file_prospects.size(), 1, "un prospect arrive")
	for i in 100:
		m.avancer(1.0)
	verifier(m.file_prospects.size() <= Equilibrage.PROSPECT_FILE_MAX, "file limitée")


func test_prospect_impatient_repart() -> void:
	_prospects(1)
	m.minuteur_prospect = 9999.0
	m.avancer(Equilibrage.PROSPECT_PATIENCE_S + 1.0)
	verifier_egal(m.file_prospects.size(), 0)
	verifier_proche(float(m.stats.get("prospects_perdus", 0.0)), 1.0)


func test_accueil() -> void:
	verifier_egal(m.accueillir(), "aucun_prospect")
	_prospects(3)
	verifier_egal(m.accueillir(), "ok")
	verifier_egal(m.accueillir(), "ok")
	verifier_egal(m.accueillir(), "places_pleines", "2 postes seulement")
	verifier_egal(m.nb_eleves(), 2)
	verifier_egal(m.file_prospects.size(), 1, "le 3e attend toujours")


func test_frais_de_scolarite() -> void:
	_prospects(2)
	m.accueillir()
	m.accueillir()
	m.satisfaction = 100.0
	var attendu := 2.0 * Equilibrage.FRAIS_SCOLARITE_PAR_ELEVE_S * Equilibrage.SATISFACTION_MULT_MAX
	verifier_proche(m.revenu_par_seconde(), attendu)


func test_commande_livraison_installation() -> void:
	p.argent = 1000.0
	var prix := m.prix_poste()
	verifier(m.commander_poste(), "commande")
	verifier_proche(p.argent, 1000.0 - prix)
	verifier(m.prix_poste() > prix, "le prix augmente")
	verifier_egal(m.cartons, 0)
	m.avancer(Equilibrage.LIVRAISON_DELAI_S + 0.1)
	verifier_egal(m.cartons, 1, "carton livré")
	verifier(not m.installer_carton(0), "emplacement déjà équipé")
	verifier(not m.installer_carton(8), "salle 2 verrouillée")
	verifier(m.installer_carton(2), "installation")
	verifier_egal(m.places_totales(), 3)
	verifier(not m.installer_carton(3), "plus de carton")


func test_commandes_limitees_aux_emplacements() -> void:
	p.argent = 1e9
	var n := 0
	while m.commander_poste():
		n += 1
	verifier_egal(n, 4, "6 emplacements - 2 postes déjà installés")
	verifier(m.debloquer_salle(1), "déblocage salle 2")
	verifier(m.commander_poste(), "nouveaux emplacements disponibles")


func test_deblocage_salle_payant() -> void:
	p.argent = 10.0
	verifier(not m.debloquer_salle(1), "trop cher")
	p.argent = m.prix_salle(1)
	verifier(m.debloquer_salle(1))
	verifier_proche(p.argent, 0.0)
	verifier(not m.debloquer_salle(1), "déjà ouverte")


func test_cours_et_diplome() -> void:
	_prospects(1)
	m.accueillir()
	verifier_egal(m.lancer_session(1), "aucun_eleve")
	verifier_egal(m.lancer_session(0), "ok")
	verifier_egal(m.lancer_session(0), "deja")
	m.minuteur_panne = 1e9
	var argent_avant := p.argent
	# Une session : XP passive + session pendant toute sa durée.
	m.avancer(m.duree_session())
	var xp_attendue := (Equilibrage.XP_PASSIF_S + Equilibrage.XP_SESSION_S) * m.duree_session()
	verifier_proche(float(m.eleves.values()[0]["xp"]), xp_attendue, 0.01)
	verifier(not m.session_active(0), "session terminée")
	# Sessions enchaînées jusqu'au diplôme (pas de 1 s, au plus 50 sessions).
	m.minuteur_dechet = 1e9
	for i in int(m.duree_session()) * 50:
		if m.nb_eleves() == 0:
			break
		m.lancer_session(0)
		m.avancer(1.0)
	verifier_egal(m.nb_eleves(), 0, "diplômé, place libérée")
	verifier_egal(m.diplomes, 1)
	verifier(p.argent - argent_avant >= Equilibrage.PRIME_DIPLOME, "prime de diplôme versée")
	verifier_proche(m.reputation, Equilibrage.REPUTATION_PAR_DIPLOME)


func test_panne_bloque_xp_et_reparation() -> void:
	_prospects(1)
	m.accueillir()
	var poste := int(m.eleves.values()[0]["poste"])
	m.pannes.append("poste_%d" % poste)
	m.minuteur_panne = 1e9
	m.avancer(10.0)
	verifier_proche(float(m.eleves.values()[0]["xp"]), 0.0, 0.0001, "pas d'XP sur un PC en panne")
	verifier(m.reparer("poste_%d" % poste))
	verifier(not m.reparer("poste_%d" % poste), "déjà réparé")
	m.avancer(10.0)
	verifier(float(m.eleves.values()[0]["xp"]) > 0.0)


func test_pannes_et_dechets_apparaissent() -> void:
	_prospects(2)
	m.accueillir()
	m.accueillir()
	for i in 600:
		m.avancer(1.0)
		m.file_prospects.clear()
	verifier(m.pannes.size() > 0 and m.pannes.size() <= Equilibrage.PANNE_MAX, "pannes bornées")
	verifier(m.dechets.size() > 0 and m.dechets.size() <= Equilibrage.DECHET_MAX, "déchets bornés")
	verifier(m.satisfaction < Equilibrage.SATISFACTION_BASE, "la satisfaction baisse")


func test_menage_et_satisfaction() -> void:
	m.dechets.assign([1, 2, 3])
	verifier_proche(m.satisfaction_cible(), Equilibrage.SATISFACTION_BASE - 3.0 * Equilibrage.SATISFACTION_PENALITE_DECHET)
	verifier(m.ramasser(2))
	verifier(not m.ramasser(2))
	verifier_egal(m.dechets.size(), 2)
	m.satisfaction = 0.0
	verifier_proche(m.multiplicateur_satisfaction(), Equilibrage.SATISFACTION_MULT_MIN)
	m.satisfaction = 100.0
	verifier_proche(m.multiplicateur_satisfaction(), Equilibrage.SATISFACTION_MULT_MAX)


func test_pas_de_telephone_a_nantes() -> void:
	verifier(not m.telephone_pret())
	verifier_proche(m.signer_contrat(), 0.0)


func test_telephone() -> void:
	m = ModeleEcole.new("rennes", p, {})
	verifier(m.telephone_pret())
	var attendu := m.prime_contrat()
	var prime := m.signer_contrat()
	verifier_proche(prime, attendu)
	verifier_proche(p.argent, prime)
	verifier(not m.telephone_pret(), "recharge")
	verifier_proche(m.signer_contrat(), 0.0)
	m.avancer(Equilibrage.TELEPHONE_RECHARGE_S + 0.1)
	verifier(m.telephone_pret())
	m.appel_rate()
	verifier(not m.telephone_pret(), "petite attente après un échec")


func test_secretaire_accueille_seule() -> void:
	p.argent = 0.0
	verifier(not m.embaucher("secretaire"), "trop cher")
	p.argent = m.prix_employe("secretaire")
	verifier(m.embaucher("secretaire"))
	verifier(not m.embaucher("secretaire"), "déjà embauchée")
	verifier(not m.embaucher("inconnu"))
	_prospects(2)
	m.minuteur_prospect = 1e9
	m.avancer(1.5)
	verifier_egal(m.nb_eleves(), 1, "première action après 1 s")
	m.avancer(Equilibrage.EMPLOYES["secretaire"]["intervalle_s"] + 0.1)
	verifier_egal(m.nb_eleves(), 2)


func test_aller_retour_serialisation() -> void:
	p.argent = 5000.0
	m.debloquer_salle(1)
	_prospects(3)
	m.accueillir()
	m.accueillir()
	m.commander_poste()
	m.pannes.append("cafe")
	m.dechets.append(4)
	m.embaucher("secretaire")
	m.reputation = 7.5
	var texte := JSON.stringify(m.vers_dictionnaire())
	var m2 := ModeleEcole.new("nantes", Portefeuille.new(), {})
	m2.depuis_dictionnaire(JSON.parse_string(texte))
	verifier_egal(m2.nb_eleves(), 2)
	verifier_egal(m2.salles_debloquees, [true, true] as Array[bool])
	verifier_egal(m2.file_prospects.size(), 1)
	verifier_egal(m2.livraisons.size(), 1)
	verifier_egal(m2.pannes, ["cafe"] as Array[String])
	verifier_egal(m2.dechets, [4] as Array[int])
	verifier(m2.a_employe("secretaire"))
	verifier_proche(m2.reputation, 7.5)
	verifier_egal(m2.postes_commandes, 1)


func test_chargement_donnees_invalides() -> void:
	m.depuis_dictionnaire({
		"eleves": [{"id": 1, "poste": 99, "xp": 5}, {"id": 2, "poste": 0, "xp": 1e9}, "n'importe quoi",
			{"id": 3, "poste": 0, "xp": 1}],
		"pannes": [3, "cafe", "cafe"],
		"dechets": [-1, 2, 999],
		"satisfaction": 500,
		"employes": {"pirate": {"niveau": 9}},
		"cartons": -4,
	})
	verifier_egal(m.nb_eleves(), 1, "poste invalide ou déjà occupé ignoré")
	verifier_proche(float(m.eleves[2]["xp"]), Equilibrage.XP_DIPLOME, 0.001, "XP bornée")
	verifier_egal(m.pannes, ["cafe"] as Array[String])
	verifier_egal(m.dechets, [2] as Array[int])
	verifier_proche(m.satisfaction, 100.0)
	verifier(m.employes.is_empty())
	verifier_egal(m.cartons, 0)

func test_ameliorer_la_duree_des_cours() -> void:
	verifier_proche(m.duree_session(), 10.0, 0.001, "10 s au départ")
	verifier(not m.ameliorer_cours(), "pas d'argent")
	p.argent = 1e9
	var avant := m.duree_session()
	while m.ameliorer_cours():
		verifier(m.duree_session() > avant, "chaque niveau allonge le cours")
		avant = m.duree_session()
	verifier_proche(m.prix_amelioration_cours(), -1.0, 0.001, "niveau max")
	_prospects(1)
	m.accueillir()
	m.lancer_session(0)
	verifier_proche(m.sessions[0], m.duree_session())


func test_confort_augmente_la_satisfaction_et_les_prospects() -> void:
	verifier_proche(m.satisfaction, Equilibrage.SATISFACTION_BASE)
	var arrivee := m.multiplicateur_arrivee()
	p.argent = 1e9
	for c: String in Equilibrage.CONFORT:
		verifier(m.acheter_confort(c), c)
		verifier(not m.acheter_confort(c), "déjà acheté")
	verifier_proche(m.satisfaction_cible(), 100.0)
	m.avancer(60.0)
	verifier(m.multiplicateur_arrivee() > arrivee * 2.0, "bien plus de prospects")


func test_paliers_opco() -> void:
	m = ModeleEcole.new("rennes", p, {})
	m.rng.seed = 42
	verifier_egal(m.palier_max, 0)
	verifier_proche(m.signer_contrat(1), 0.0, 0.001, "palier verrouillé")
	m.satisfaction = 76.0
	m.confort.assign(Equilibrage.CONFORT.keys())
	m.avancer(0.01)
	verifier_egal(m.palier_max, 2)
	m.confort.clear()
	m.avancer(60.0)
	verifier_egal(m.palier_max, 2, "un palier débloqué le reste")
	var attendu := m.prime_contrat(0) * float(Equilibrage.CONTRATS[2]["multiplicateur"])
	verifier_proche(m.signer_contrat(2), attendu)
	for c: Dictionary in Equilibrage.CONTRATS:
		verifier(int(c["touches"]) <= 8, "8 touches au maximum")


func test_prof_donne_les_cours() -> void:
	_prospects(1)
	m.accueillir()
	p.argent = 1e9
	verifier(m.embaucher_prof())
	verifier(not m.embaucher_prof(), "salle 2 fermée")
	m.minuteur_panne = 1e9
	m.avancer(0.1)
	verifier(m.session_active(0), "le prof lance le cours seul")
	m.debloquer_salle(1)
	verifier(m.embaucher_prof())
	verifier_proche(m.prix_prof(), -1.0, 0.001, "un prof par salle")


func test_greve_si_cafe_en_panne() -> void:
	_prospects(1)
	m.accueillir()
	m.minuteur_panne = 1e9
	m.pannes.append("cafe")
	m.avancer(Equilibrage.GREVE_DELAI_S + 1.0)
	verifier(not m.greve, "pas de grève sans prof")
	p.argent = 1e9
	m.embaucher_prof()
	m.avancer(0.1)
	verifier(m.session_active(0))
	m.avancer(Equilibrage.GREVE_DELAI_S)
	verifier(m.greve, "grève après le délai")
	verifier(not m.session_active(0), "cours interrompu")
	verifier_egal(m.lancer_session(0), "greve")
	var copie := ModeleEcole.new("nantes", Portefeuille.new(), {})
	copie.depuis_dictionnaire(JSON.parse_string(JSON.stringify(m.vers_dictionnaire())))
	verifier(copie.greve and copie.profs == 1, "grève conservée au chargement")
	verifier(m.reparer("cafe"))
	verifier(not m.greve, "fin de grève dès la réparation")
	verifier_egal(m.lancer_session(0), "ok")
