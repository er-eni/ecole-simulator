extends "res://tests/cas_de_test.gd"
## v0.28 : lac et pêche (débloqués par la renaissance), touches des montures, objets en main visibles par les autres,
## salon étudiant au bord de la route.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()


func test_canne_et_ameliorations() -> void:
	var peche := EtatJeu.peche
	verifier(not peche.possede_canne())
	verifier_egal(peche.prix_suivant(), 4000000.0, "la canne coûte 4 M€")
	verifier(not peche.acheter(), "pas sans argent")
	EtatJeu.portefeuille.ajouter(1.0e9)
	verifier(peche.acheter() and peche.possede_canne() and peche.niveau() == 0)
	var avant := Peche.chance("legendaire", 0)
	verifier_proche(avant, 0.01, 0.001, "1 % de légendaire avec la canne de base")
	while peche.prix_suivant() > 0.0:
		var n := peche.niveau()
		verifier(peche.acheter())
		verifier(Peche.chance("legendaire", peche.niveau()) > Peche.chance("legendaire", n), "chaque niveau aide")
	verifier_egal(peche.niveau(), Peche.niveau_max())
	verifier(Peche.chance("legendaire", peche.niveau()) > 0.06, "au maximum, plus de 6 %")
	verifier(not peche.acheter())


func test_prises_et_carnet() -> void:
	var peche := EtatJeu.peche
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 7
	var raretes: Dictionary = {}
	for i in 3000:
		var prise := peche.pecher(hasard)
		var d: Dictionary = DonneesPoissons.POISSONS[prise["id"]]
		verifier(float(prise["kg"]) >= float(d["kg"][0]) - 0.001 and float(prise["kg"]) <= float(d["kg"][1]) + 0.001)
		raretes[d["rarete"]] = int(raretes.get(d["rarete"], 0)) + 1
	verifier(int(raretes["commun"]) > int(raretes["peu_commun"]) and int(raretes["peu_commun"]) > int(raretes["rare"]))
	verifier(int(raretes["rare"]) > int(raretes["legendaire"]) and int(raretes["legendaire"]) > 0)
	verifier_egal(peche.especes_trouvees(), DonneesPoissons.POISSONS.size(), "tout finit par mordre")
	for id: String in DonneesPoissons.ids():
		verifier(Textes.TEXTES.has("poisson." + id), "nom de " + id)
	var record := float(peche.prises["gardon"]["kg"])
	verifier(not peche.enregistrer("gardon", 0.01)["nouveau"])
	verifier_egal(float(peche.prises["gardon"]["kg"]), record, "le record reste")
	var copie := Peche.new(EtatJeu.portefeuille)
	copie.depuis_dictionnaire(peche.vers_dictionnaire())
	verifier_egal(copie.prises.size(), peche.prises.size())
	copie.depuis_dictionnaire({"canne": "x", "prises": {"requin": {"n": 1, "kg": 2}, "gardon": 3}})
	verifier(copie.canne == 0 and copie.prises.is_empty(), "données douteuses ignorées")


func test_la_renaissance_garde_la_canne_et_le_carnet() -> void:
	EtatJeu.peche.canne = 3
	EtatJeu.peche.enregistrer("carpe", 4.0)
	EtatJeu.portefeuille.total_gagne = Equilibrage.RENAISSANCE_SEUIL
	verifier(EtatJeu.renaitre() > 0)
	verifier_egal(EtatJeu.peche.canne, 3)
	verifier(EtatJeu.peche.prises.has("carpe"))


func test_migration_v13_ajoute_la_peche() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 13, "etat": {}})
	verifier_egal(d["version"], MigrationsSauvegarde.VERSION_ACTUELLE)
	verifier(d["etat"].has("peche"))


func test_le_lac_est_un_boost_de_renaissance() -> void:
	var r := EtatJeu.renaissance
	r.points = 5
	verifier(not r.lac_debloque() and not r.acheter("lac"), "rien avant de renaître")
	r.nombre = 1
	verifier(r.acheter("lac") and r.lac_debloque())
	verifier_egal(r.points, 4)
	verifier_egal(DonneesRenaissance.ORDRE[0], "lac", "en tête de la liste")


func test_le_lac_tient_derriere_chaque_ecole() -> void:
	var rayon := Equilibrage.PECHE_LAC_RAYON_M
	for ville: String in DonneesEcoles.ORDRE:
		var nb: int = (DonneesEcoles.definition(ville)["salles"] as Array).size()
		var c := LacEcole.centre_local(nb)
		var fond := PlanNantes.recul(nb) - PlanNantes.LARGEUR_COULOIR - PlanNantes.PROFONDEUR_SALLE
		verifier(c.z + rayon < fond - 2.0, "%s : le lac ne touche pas le bâtiment" % ville)
		# La parcelle est à 160 m du centre, le mur à 232 m : la berge la plus lointaine reste dedans.
		verifier(DonneesReseau.RAYON_PARCELLES - (c.z - rayon) < DonneesReseau.RAYON_MONDE - 2.0, "%s : avant le mur" % ville)
		var parent := Node3D.new()
		EtatJeu.add_child(parent)
		var lac := LacEcole.construire(parent, nb)
		verifier(lac.dans_l_eau(lac.global_position) and lac.pres_du_bord(lac.global_position))
		verifier(not lac.dans_l_eau(lac.global_position + Vector3(rayon + 1.0, 0, 0)))
		parent.free()


func test_montures_choisies_par_touche() -> void:
	for action: String in ["arme", "mains", "monture_trottinette", "monture_chariot", "canne", "mobilite"]:
		verifier(InputMap.has_action(action), action)
	var m := EtatJeu.mobilite
	m.choisir("chariot")
	verifier_egal(m.actif, "", "pas acheté : rien")
	m.possedes.assign(["trottinette", "chariot"])
	m.choisir("chariot")
	verifier_egal(m.actif, "chariot")
	m.choisir("trottinette")
	verifier_egal(m.actif, "trottinette")
	m.choisir("trottinette")
	verifier_egal(m.actif, "", "la même touche range")


func test_les_autres_voient_ce_qu_on_tient() -> void:
	var message := Protocole.message_position(1.0, 0.0, 2.0, 0.0, "", "canne")
	verifier_egal(message["o"], "canne")
	var liste := Protocole.lire_joueurs({"j": [["Bob", 1, 1.0, 0.0, 2.0, 0.5, "", 0, "pistolet"], ["Eve", 2, 0.0, 0.0, 0.0, 0.0, "", 0]]})
	verifier_egal(liste[0]["o"], "pistolet")
	verifier_egal(liste[1]["o"], "", "ancien format toléré")
	var parent := Node3D.new()
	EtatJeu.add_child(parent)
	for id: String in ["pistolet", "assaut", "sniper", "canne", "trottinette", "chariot"]:
		var n := VisuelJoueur.objet(parent, id)
		verifier(n != null and n.get_child_count() > 0, id)
	verifier(VisuelJoueur.objet(parent, "") == null and VisuelJoueur.objet(parent, "bazooka") == null)
	parent.free()


func test_les_voisins_annoncent_leur_lac() -> void:
	var liste := Protocole.lire_parcelles({"liste": [{"p": 1, "nom": "Bob", "ecole": "rennes", "lac": true}, {"p": 2, "nom": "Eve"}]})
	verifier(liste[0]["lac"] and not liste[1]["lac"])


func test_salon_etudiant_au_bord_de_la_route() -> void:
	var l: Array = DonneesCentre.LIEUX["salon_etudiant"]
	var facade := Vector2(float(l[0]), float(l[1])) + Vector2(sin(float(l[2]) + PI), cos(float(l[2]) + PI)) * 2.0
	var bord_trottoir := DonneesCentre.LARGEUR_ROUTE * 0.5 + DonneesCentre.LARGEUR_TROTTOIR
	verifier(absf(facade.x) - bord_trottoir < 4.0 and absf(facade.x) > bord_trottoir, "façade juste après le trottoir")
	# Le hall (32 m le long de la route, 22 m de profondeur) ne couvre ni arbre ni carrefour.
	var emprise := Rect2(float(l[0]) - 20.0, float(l[1]) - 16.0, 22.0, 32.0)
	for a: Vector2 in preload("res://jeu/quartier/decor_centre.gd").ARBRES:
		verifier(not emprise.has_point(a), "arbre dans le salon : %s" % a)
	verifier(emprise.position.y > DonneesCentre.FACADE + 5.0, "à l'écart du carrefour")