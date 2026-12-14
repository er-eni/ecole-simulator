extends "res://tests/cas_de_test.gd"
## v0.27 : renaissance (cartes gardées, découverte reprise à zéro, nouveaux boosts), Amazon Prime, mini-carte en
## voiture, onglet « Mes boosts » et visite des écoles des autres.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()


func test_niveaux_ouverts_par_renaissance() -> void:
	var r := Renaissance.new()
	r.points = 100
	verifier(not r.acheter("frais"), "rien avant la 1re renaissance")
	r.nombre = 1
	verifier_egal(r.niveau_ouvert("frais"), 2)
	verifier_egal(r.niveau_ouvert("vitesse"), 0)
	verifier(r.acheter("frais") and r.acheter("frais"))
	verifier(not r.acheter("frais"), "3e niveau à la 2e renaissance")
	verifier_egal(r.renaissance_requise("frais"), 2)
	verifier_egal(r.renaissance_requise("vitesse"), 3)
	r.nombre = 20
	for id: String in DonneesRenaissance.ORDRE:
		verifier_egal(r.niveau_ouvert(id), int(DonneesRenaissance.BOOSTS[id]["niveau_max"]), id)
		verifier_egal(DonneesRenaissance.BOOSTS[id]["prix"].size(), int(DonneesRenaissance.BOOSTS[id]["niveau_max"]), "prix " + id)
		verifier(Textes.TEXTES.has("renaissance.%s.nom" % id) and Textes.TEXTES.has("renaissance.%s.desc" % id), "textes " + id)


func test_la_decouverte_repart_de_zero() -> void:
	for cle: String in Deblocages.PAR_VIE:
		EtatJeu.statistiques[cle] = 50.0
	verifier(Deblocages.personnel(EtatJeu.statistiques))
	EtatJeu.portefeuille.total_gagne = Equilibrage.RENAISSANCE_SEUIL
	verifier(EtatJeu.renaitre() > 0)
	var s := EtatJeu.statistiques
	verifier(not Deblocages.ameliorations(s) and not Deblocages.personnel(s), "onglets à redécouvrir")
	verifier(not Deblocages.agent(s) and not Deblocages.profs(s) and not Deblocages.voiture(s))
	verifier_egal(float(s["eleves_diplomes"]), 50.0, "les totaux ne sont pas effacés")
	s["eleves_diplomes"] = 51.0
	verifier(Deblocages.personnel(s), "un diplômé de cette vie rouvre le personnel")


func test_boosts_dans_l_ecole_et_postes_offerts() -> void:
	EtatJeu.renaissance.nombre = 5
	EtatJeu.renaissance.boosts.merge({"primes": 2, "arrivees": 1, "vitesse": 1, "postes": 1}, true)
	verifier_proche(EtatJeu.ecole().bonus("primes"), 0.3, 0.0001)
	verifier_proche(EtatJeu.ecole().bonus("arrivees"), 0.1, 0.0001)
	verifier_proche(EtatJeu.ecole().bonus("frais"), 0.0, 0.0001, "les frais passent par le multiplicateur")
	var au_depart := EtatJeu.ecole().postes_installes.count(true)
	EtatJeu.portefeuille.total_gagne = Renaissance.seuil(5)
	verifier(EtatJeu.renaitre() > 0)
	verifier_egal(EtatJeu.ecole().postes_installes.count(true), au_depart + 2)


func test_amazon_prime_livre_deux_fois_plus_vite() -> void:
	var m := EtatJeu.ecole()
	verifier_proche(m.delai_livraison(), Equilibrage.LIVRAISON_DELAI_S, 0.001)
	EtatJeu.portefeuille.argent = 1.0e6
	verifier(EtatJeu.profil.ameliorer("prime"))
	verifier(not EtatJeu.profil.ameliorer("prime"), "un seul niveau")
	verifier_proche(m.delai_livraison(), Equilibrage.LIVRAISON_DELAI_S / 2.0, 0.001)
	verifier(m.commander_poste())
	verifier_proche(float(m.livraisons[0]), Equilibrage.LIVRAISON_DELAI_S / 2.0, 0.001)
	EtatJeu.portefeuille.total_gagne = Equilibrage.RENAISSANCE_SEUIL
	EtatJeu.renaitre()
	verifier_egal(EtatJeu.profil.niveau("prime"), 1, "gardé à la renaissance")


func test_bilan_des_boosts() -> void:
	verifier(_bilan().contains(Textes.t("boosts.aucun")), "rien au départ")
	EtatJeu.cartes.possedees["tarifs"] = 2
	EtatJeu.profil.niveaux["prime"] = 1
	var texte := _bilan()
	verifier(texte.contains(BilanBoosts.ligne_effet("frais", EtatJeu.cartes.bonus("frais"))), "cartes listées")
	verifier(texte.contains(Textes.t("boosts.prime")), "prime listée")
	verifier(BilanBoosts.revenus_permanents() > 1.0)
	for carte: String in DonneesCartes.LISTE:
		var effet := str(DonneesCartes.LISTE[carte]["effet"])
		verifier(BilanBoosts.EFFETS.has(effet), "effet affiché : " + effet)
		verifier(Textes.TEXTES.has("boosts.effet." + effet), "texte : " + effet)


func test_la_mini_carte_suit_la_voiture_conduite() -> void:
	var hote := _hote()
	var v := Voiture.creer(hote, "tacot", Vector3(3, 0, 4), 0.0)
	verifier(Voiture.en_cours() == null)
	v.demarrer_conduite()
	verifier(Voiture.en_cours() == v)
	v.arreter_conduite()
	verifier(Voiture.en_cours() == null)
	v.demarrer_conduite()
	hote.free()
	verifier(Voiture.en_cours() == null, "voiture détruite (piste quittée)")


func test_protocole_visite_tolere_tout() -> void:
	var v := Protocole.lire_visite({"p": "x", "etat": 12})
	verifier_egal(v["p"], -1)
	verifier_egal(v["etat"], {})
	verifier_egal(Protocole.lire_visite({"p": 3.0, "etat": {"profs": 1}})["p"], 3)


func test_ecole_visitee_complete_sans_toucher_a_la_mienne() -> void:
	MondeJeu.regler_en_ligne(0)
	var salles_chez_moi := PlanNantes.SALLES.size()
	for ville: String in DonneesEcoles.ORDRE:
		PlanNantes.configurer(DonneesEcoles.definition("nantes")["salles"], bool(DonneesEcoles.definition("nantes")["bureau"]))
		salles_chez_moi = PlanNantes.SALLES.size()
		var hote := _hote()
		hote.rotation.y = 1.3
		hote.position = Vector3(50, 0, -20)
		var e := EcoleVisitee.new()
		e.preparer({"ecole": ville, "theme": "inconnu", "etat": {"postes_installes": [true, true, true], "profs": 1,
			"salles_debloquees": [true], "eleves": [{"id": 1, "poste": 0, "xp": 10.0}, {"id": 2, "poste": 99999, "xp": 1.0}],
			"agent_niveau": 1, "employes": {"secretaire": {"niveau": 1}}, "confort": ["inconnu"], "sessions": [12.0]}})
		hote.add_child(e)
		verifier_egal(e.modele.nb_eleves(), 1, "élève impossible ignoré (" + ville + ")")
		var actives := 0
		for z: Node in e.find_children("*", "Area3D", true, false):
			if z is Interactif and (z as Interactif).actif:
				actives += 1
		verifier_egal(actives, 0, "rien à actionner chez les autres (" + ville + ")")
		verifier_egal(PlanNantes.SALLES.size(), salles_chez_moi, "mon plan est rétabli (" + ville + ")")
		verifier(e.find_children("*", "WorldEnvironment", true, false).is_empty(), "pas de second ciel")
		hote.free()
	MondeJeu.regler_solo()


## Toutes les lignes de l'onglet « Mes boosts », à la suite.
func _bilan() -> String:
	var lignes: Array[String] = []
	for s: Dictionary in BilanBoosts.sections():
		for l: String in s["lignes"]:
			lignes.append(l)
	return "\n".join(lignes)


## Un nœud provisoire dans la scène des tests (les personnages se placent en coordonnées du monde).
func _hote() -> Node3D:
	var n := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(n)
	return n
