extends "res://tests/cas_de_test.gd"
## v0.26 : progression linéaire, secrétaire formable, renaissances.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()


func test_renaissance_garde_les_cartes() -> void:
	EtatJeu.portefeuille.total_gagne = 1.0e12
	EtatJeu.statistiques["eleves_diplomes"] = 30.0
	EtatJeu.cartes.possedees["tarifs"] = 2
	EtatJeu.cartes.choisies = 3
	verifier(EtatJeu.renaitre() > 0, "renaissance")
	verifier_egal(int(EtatJeu.cartes.possedees.get("tarifs", 0)), 2, "cartes gardées")
	verifier_egal(EtatJeu.cartes.choisies, 3, "le seuil de la prochaine carte aussi")
	verifier(EtatJeu.cartes.bonus("frais") > 0.0, "leur bonus reste actif")


func test_prix_de_montee_couvrent_toutes_les_villes() -> void:
	for ville: String in DonneesEcoles.ORDRE.slice(1):
		verifier(Equilibrage.MONTEE_PRIX.has(ville), "prix de montée pour " + ville)


func test_secretaire_formation() -> void:
	var m := EtatJeu.ecole()
	EtatJeu.portefeuille.argent = 1.0e9
	verifier(not m.former_employe("secretaire"), "pas embauchée : rien à former")
	m.embaucher("secretaire")
	var v1 := m.vitesse_employe("secretaire")
	for i in Equilibrage.EMPLOYES_FORMATION_PRIX.size():
		verifier(m.former_employe("secretaire"), "formation %d" % (i + 1))
	verifier(not m.former_employe("secretaire"), "niveau maximum")
	verifier_egal(m.prix_formation_employe("secretaire"), -1.0)
	verifier(m.vitesse_employe("secretaire") > 5.0 * v1, "bien plus rapide")


func test_secretaire_formee_accueille_plus_vite() -> void:
	var m := EtatJeu.ecole()
	EtatJeu.portefeuille.argent = 1.0e9
	m.embaucher("secretaire")
	for i in m.postes_installes.size():
		m.postes_installes[i] = true
	for i in 4:
		m.former_employe("secretaire")
	m.employes["secretaire"]["minuteur"] = 0.1
	for i in 6:
		m.file_prospects.append(100.0)
	m.avancer(0.2)
	var avant := m.nb_eleves()
	m.avancer(Equilibrage.EMPLOYES["secretaire"]["intervalle_s"] / Equilibrage.EMPLOYES_VITESSES[4] + 0.05)
	verifier(m.nb_eleves() > avant, "un élève de plus au rythme du niveau 5")


func test_points_de_renaissance() -> void:
	verifier_egal(Renaissance.points_pour(Equilibrage.RENAISSANCE_SEUIL - 1.0), 0)
	verifier_egal(Renaissance.points_pour(Equilibrage.RENAISSANCE_SEUIL), 1)
	verifier_egal(Renaissance.points_pour(Equilibrage.RENAISSANCE_SEUIL * 27.0), 3)
	verifier_egal(Renaissance.points_pour(1.0e15), Equilibrage.RENAISSANCE_POINTS_MAX, "plafonné")
	verifier_egal(Renaissance.points_pour(Equilibrage.RENAISSANCE_SEUIL, 1), 0, "il faut gagner plus la 2e fois")
	verifier_egal(Renaissance.points_pour(Equilibrage.RENAISSANCE_SEUIL * 2.0, 1), 1)


func test_boosts_et_serialisation() -> void:
	var r := Renaissance.new()
	verifier_egal(r.renaitre(10.0), 0, "pas assez gagné")
	verifier_egal(r.renaitre(Equilibrage.RENAISSANCE_SEUIL * 27.0), 3)
	verifier(r.acheter("frais"), "boost à 1 point")
	verifier(r.acheter("frais"), "2e niveau à 1 point")
	verifier(not r.acheter("frais"), "plus de points")
	verifier(not r.acheter("inconnu"))
	verifier_proche(r.multiplicateur(), (1.0 + 0.02 * 3.0) * 1.2, 0.0001)
	var copie := Renaissance.new()
	copie.depuis_dictionnaire(JSON.parse_string(JSON.stringify(r.vers_dictionnaire())))
	verifier_egal(copie.niveau("frais"), 2)
	verifier_egal(copie.points, 1, "3 points - 2 dépensés")
	copie.depuis_dictionnaire({"boosts": {"frais": 999, "triche": 3}, "points": -5})
	verifier_egal(copie.niveau("frais"), 20, "niveau borné")
	verifier_egal(copie.niveau("triche"), 0, "boost inconnu ignoré")
	verifier_egal(copie.points, 0)


func test_renaissance_remet_a_zero_et_garde_les_acquis() -> void:
	verifier_egal(EtatJeu.renaitre(), 0, "rien à gagner au départ")
	EtatJeu.garage.voitures.append("tacot")
	EtatJeu.portefeuille.argent = 123456.0
	EtatJeu.portefeuille.total_gagne = Equilibrage.RENAISSANCE_SEUIL * 8.0
	EtatJeu.ecole_actuelle = "niort"
	var gain := EtatJeu.renaitre()
	verifier_egal(gain, 2)
	verifier_egal(EtatJeu.ecole_actuelle, "nantes")
	verifier_egal(EtatJeu.argent, Equilibrage.ARGENT_DEPART)
	verifier(EtatJeu.garage.voitures.has("tacot"), "garage conservé")
	verifier_egal(EtatJeu.renaissance.points, 2)
	verifier(EtatJeu.renaissance.multiplicateur() > 1.0, "bonus permanent")
	EtatJeu.renaissance.points = 10
	verifier(not EtatJeu.renaissance.acheter("secretaire"), "fermée avant la 2e renaissance")
	EtatJeu.renaissance.nombre = 2
	verifier(EtatJeu.renaissance.acheter("secretaire"))
	EtatJeu.portefeuille.total_gagne = Renaissance.seuil(2)
	EtatJeu.renaitre()
	verifier(EtatJeu.ecoles["nantes"].a_employe("secretaire"), "secrétaire fidèle")


func test_remise_sur_la_montee() -> void:
	var plein := MonteeNiveau.prix("niort")
	EtatJeu.renaissance.boosts["montee"] = 2
	verifier_egal(MonteeNiveau.prix("niort"), roundf(plein * 0.8))


func test_migration_v12_vers_v13() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 12, "etat": {"argent": 5.0}})
	verifier_egal(int(d["version"]), MigrationsSauvegarde.VERSION_ACTUELLE)
	verifier(d["etat"].has("renaissance"), "section renaissance ajoutée")
