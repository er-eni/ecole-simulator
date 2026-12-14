extends "res://tests/cas_de_test.gd"
## v0.32 : appartements dans la tour derrière le casino, tour cassée par un aéronef, préchauffage de la ville.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()
	MondeJeu.regler_solo()
	Compte.tour = {}
	Compte.etages = []


func apres_chaque() -> void:
	Compte.tour = {}
	Compte.etages = []


func _monde() -> Node3D:
	var racine := Node3D.new()
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(racine)
	return racine


## La tour seule, avec un quartier qui ne sert qu'à écrire les textes.
func _tour(racine: Node3D) -> TourHotel:
	var tour := TourHotel.new()
	tour.quartier = Quartier.new()
	tour.add_child(tour.quartier)
	racine.add_child(tour)
	return tour


func _joueur(racine: Node3D) -> Joueur:
	var joueur: Joueur = (load("res://jeu/joueur/joueur.tscn") as PackedScene).instantiate()
	racine.add_child(joueur)
	return joueur


func test_acheter_puis_racheter_un_etage() -> void:
	var prix := Equilibrage.TOUR_ETAGE_PRIX
	EtatJeu.argent = prix - 1.0
	verifier_egal(Compte.acheter_etage(3), "bloque.argent")
	EtatJeu.argent = prix + 10.0
	verifier_egal(Compte.acheter_etage(3), "", "étage libre : acheté au prix de base")
	verifier_egal(EtatJeu.argent, 10.0)
	verifier_egal(Compte.mes_etages(), [3] as Array[int])
	verifier_egal(Compte.acheter_etage(3), "reseau.erreur.etage_deja")
	verifier_egal(Compte.acheter_etage(12), "reseau.erreur.format")
	# Occupé par un autre : une fois et demie ne suffit pas à le savoir, il faut 1,2 fois ce qu'il a payé.
	Compte.etages = [{"e": 5, "nom": "Camille", "paye": prix}]
	verifier_proche(ReglesTour.prix_achat(prix), prix * 1.2, 0.5)
	EtatJeu.argent = prix * 1.2 - 1.0
	verifier_egal(Compte.acheter_etage(5), "bloque.argent")
	EtatJeu.argent = prix * 1.2
	verifier_egal(Compte.acheter_etage(5), "")
	verifier_egal(EtatJeu.argent, 0.0)
	verifier_proche(float(ReglesTour.entree(Compte.etages, 5)["paye"]), prix * 1.2, 0.5, "le prochain devra payer plus")


func test_on_me_rachete_mon_etage() -> void:
	var perdus: Array = []
	var noter := func(e: int, par: String) -> void: perdus.append([e, par])
	Compte.etage_perdu.connect(noter)
	Compte.etages = [{"e": 2, "nom": Compte.nom, "paye": 10.0}]
	var racine := _monde()
	var tour := _tour(racine)
	var joueur := _joueur(racine)
	tour.quartier.joueur = joueur
	tour.monter(joueur, 2)
	verifier(joueur.global_position.y > 10.0, "chez moi")
	Compte._recevoir_etages(Protocole.lire_etages({"liste": [{"e": 2, "nom": "Camille", "paye": 12}]}))
	verifier_egal(perdus, [[2, "Camille"]])
	verifier(joueur.global_position.y < 1.0, "me voilà au pied de la tour")
	verifier(tour._etages_batis.is_empty(), "l'appartement n'est plus le mien")
	verifier_egal(Compte.mes_etages().size(), 0)
	Compte.etage_perdu.disconnect(noter)
	racine.free()


func test_messages_des_etages() -> void:
	var m := Protocole.message_etage_acheter(4, 12000000.4)
	verifier_egal(m, {"t": "etage_acheter", "e": 4, "prix": 12000000.0})
	var liste := Protocole.lire_etages({"liste": [{"e": 1, "nom": "A", "paye": 5}, {"e": 40, "nom": "B", "paye": 5}, {"e": 2, "nom": 3, "paye": 5}, 7]})
	verifier_egal(liste.size(), 1)
	verifier(Protocole.lire_etage_ok({"e": 1, "prix": -5}).is_empty())
	verifier_egal(Protocole.lire_etage_ok({"e": 1, "prix": 5})["e"], 1)


func test_la_fenetre_des_etages() -> void:
	Compte.etages = [{"e": 9, "nom": "Camille", "paye": Equilibrage.TOUR_ETAGE_PRIX}]
	EtatJeu.argent = Equilibrage.TOUR_ETAGE_PRIX
	var racine := _monde()
	var f := FenetreEtages.new()
	racine.add_child(f)
	verifier(f._boutons[9].disabled, "trop cher à racheter")
	verifier(not f._boutons[0].disabled, "l'étage libre est à portée")
	f._choisir(0)
	verifier_egal(Compte.mes_etages(), [0] as Array[int])
	verifier_egal(f._boutons[0].text, Textes.t("tour.monter"))
	racine.free()


func test_ancien_appartement_rembourse() -> void:
	var d := MigrationsSauvegarde.migrer({"version": 16, "etat": {"argent": 5.0, "appartement": true}})
	verifier_egal(int(d["version"]), MigrationsSauvegarde.VERSION_ACTUELLE)
	verifier_egal(float(d["etat"]["argent"]), 500005.0)
	verifier(not d["etat"].has("appartement"))
	var sans := MigrationsSauvegarde.migrer({"version": 15, "etat": {"argent": 5.0}})
	verifier_egal(float(sans["etat"]["argent"]), 5.0, "rien à rendre à qui n'en avait pas")

func test_regles_de_la_tour() -> void:
	verifier(ReglesTour.dans_la_tour(Vector3(0, 20, 0), 1.0))
	verifier(not ReglesTour.dans_la_tour(Vector3(30, 20, 0), 1.0), "à côté")
	verifier(not ReglesTour.dans_la_tour(Vector3(0, 80, 0), 1.0), "au-dessus")
	verifier_egal(ReglesTour.hauteur_cassure(2.0), Equilibrage.TOUR_CASSURE_MIN)
	verifier_egal(ReglesTour.hauteur_cassure(200.0), Equilibrage.TOUR_CASSURE_MAX)
	verifier_egal(ReglesTour.cote_de_chute(Vector3(-1, 0, 0)), -1.0)
	for p: Vector3 in [Vector3(0, 20, -3), Vector3(5, 20, 1), Vector3(-7, 1, 7)]:
		verifier(not ReglesTour.dans_la_tour(ReglesTour.sortie(p), 1.0), "la sortie est dehors")
	for e in ReglesTour.ETAGES:
		verifier(ReglesTour.plancher(e) + ReglesTour.HAUTEUR_ETAGE < ReglesTour.HAUTEUR, "l'étage tient dans la tour")


func test_message_de_la_tour() -> void:
	var t := Protocole.lire_tour({"t": "tour", "age": 2000, "h": 90, "s": -1, "px": 40, "pz": 0})
	verifier_egal(t["h"], Equilibrage.TOUR_CASSURE_MAX)
	verifier_egal(t["cote"], -1.0)
	verifier_egal(t["px"], ReglesTour.DEMI)
	verifier_egal(t["age_s"], 2.0)
	verifier(Protocole.lire_tour({"age": 0, "h": "haut", "s": 1, "px": 0, "pz": 0}).is_empty())
	verifier_egal(Protocole.message_tour_crash(20.0, -1.0, 1.0, 2.0)["s"], -1)


func test_la_tour_casse_puis_se_reconstruit() -> void:
	var racine := _monde()
	var tour := _tour(racine)
	verifier(not tour.a_terre())
	verifier(tour.touchee_par(Vector3(0, 25, 0), 10.0))
	tour.percuter(Vector3(-8, 25, 0), Vector3(1, 0, 0))
	verifier(tour.a_terre(), "hors ligne, elle tombe tout de suite")
	verifier(not tour.touchee_par(Vector3(0, 25, 0), 10.0), "à terre, plus rien à percuter")
	verifier(tour._refus_porte() != "", "ascenseur fermé")
	tour._debut_ms -= 5000
	tour._process(0.0)
	var haut: Node3D = tour._haut
	verifier(haut.transform.basis.y.x > 0.99, "le haut est couché du côté où allait l'appareil")
	tour._debut_ms -= int(Equilibrage.TOUR_RECONSTRUCTION_S * 1000.0)
	tour._process(0.0)
	verifier(not tour.a_terre(), "reconstruite au bout de trois minutes")
	verifier(tour._debout != null)
	racine.free()


func test_arriver_apres_le_choc() -> void:
	Compte._recevoir_tour({"h": 20.0, "cote": 1.0, "px": 0.0, "pz": 0.0, "age_s": 60.0})
	var racine := _monde()
	var tour := _tour(racine)
	verifier(tour.a_terre(), "la tour est déjà à terre quand j'arrive")
	racine.free()


func test_monter_chez_soi() -> void:
	var racine := _monde()
	var tour := _tour(racine)
	var joueur := _joueur(racine)
	tour.monter(joueur, 4)
	verifier(joueur.global_position.y < 3.0, "sans appartement on ne monte pas")
	Compte.etages = [{"e": 4, "nom": Compte.nom, "paye": 10.0}, {"e": 5, "nom": Compte.nom, "paye": 10.0}]
	tour._process(1.0)
	verifier_egal(tour._etages_batis, [4, 5] as Array[int], "deux étages voisins")
	for e: int in [4, 5]:
		tour.monter(joueur, e)
		verifier_proche(joueur.global_position.y, ReglesTour.plancher(e) + 0.15, 0.01)
	tour.descendre(joueur)
	verifier(joueur.global_position.y < 1.0)
	racine.free()


func test_chaque_appartement_a_son_plancher() -> void:
	Compte.etages = [{"e": 4, "nom": Compte.nom, "paye": 10.0}, {"e": 5, "nom": Compte.nom, "paye": 10.0}, {"e": 6, "nom": Compte.nom, "paye": 10.0}]
	var racine := _monde()
	var tour := _tour(racine)
	for e: int in [4, 5, 6]:
		var y := ReglesTour.plancher(e)
		var trouve := false
		for forme: Node in tour._debout.find_children("*", "CollisionShape3D", true, false):
			var c := forme as CollisionShape3D
			var boite := c.shape as BoxShape3D
			if boite == null or boite.size.x < 15.0 or boite.size.z < 15.0:
				continue
			var dessus := tour.to_local(c.global_position).y + boite.size.y * 0.5
			trouve = trouve or absf(dessus - y) < 0.01
		verifier(trouve, "plancher solide à l'étage %d" % e)
	racine.free()


func test_trois_appartements_au_plus() -> void:
	EtatJeu.argent = Equilibrage.TOUR_ETAGE_PRIX * 10.0
	for e: int in [0, 1, 2]:
		verifier_egal(Compte.acheter_etage(e), "")
	verifier_egal(Compte.acheter_etage(3), "reseau.erreur.etage_max")
	verifier_egal(Compte.mes_etages().size(), Equilibrage.TOUR_ETAGES_MAX)
	var racine := _monde()
	var f := FenetreEtages.new()
	racine.add_child(f)
	verifier(f._boutons[3].disabled, "le quatrième est refusé")
	verifier_egal(f._boutons[3].text, Textes.t("tour.plein", {"max": Equilibrage.TOUR_ETAGES_MAX}))
	racine.free()


func test_evacue_de_son_appartement() -> void:
	var racine := _monde()
	Compte.etages = [{"e": 3, "nom": Compte.nom, "paye": 10.0}]
	var tour := _tour(racine)
	var joueur := _joueur(racine)
	tour.quartier.joueur = joueur
	tour.monter(joueur, 3)
	tour.percuter(Vector3(8, 20, 0), Vector3(-1, 0, 0))
	verifier(joueur.global_position.y < 1.0, "me voilà au pied de la tour")
	verifier(not ReglesTour.dans_la_tour(tour.to_local(joueur.global_position), 1.0), "et pas dedans")
	tour.monter(joueur, 3)
	verifier(joueur.global_position.y < 1.0, "l'ascenseur est fermé tant qu'elle est à terre")
	racine.free()

func test_un_avion_lance_casse_la_tour() -> void:
	var racine := _monde()
	var tour := _tour(racine)
	var avion := Aeronef.creer(racine, "avion", null)
	avion.poser(Vector3(-40, 0, 0), 0.0)
	var marge := ReglesTour.marge(avion._envergure)
	# Doucement : elle l'arrête.
	var avant := Vector3(-ReglesTour.DEMI - marge - 0.1, 20, 0)
	avion.global_position = avant + Vector3(0.2, 0, 0)
	verifier(not avion._heurter_tour(avant, 1.0 / 60.0))
	verifier_egal(avion.global_position, avant)
	verifier(not tour.a_terre())
	# Lancé : elle casse et l'avion est détruit.
	var detruits := {"n": 0}
	avion.detruit.connect(func() -> void: detruits["n"] += 1)
	avion.global_position = avant + Vector3(1.0, 0, 0)
	verifier(avion._heurter_tour(avant, 1.0 / 60.0))
	verifier_egal(int(detruits["n"]), 1)
	verifier(tour.a_terre())
	racine.free()


func test_prechauffage_montre_puis_remet() -> void:
	var racine := _monde()
	var boite := Construction.boite(racine, Vector3.ONE, Vector3.ZERO, Color.RED)
	boite.visibility_range_end = 40.0
	var p := Prechauffage.new()
	p.scene = racine
	p.tout_montrer()
	verifier_egal(boite.visibility_range_end, 0.0)
	p.remettre()
	verifier_egal(boite.visibility_range_end, 40.0)
	verifier(Prechauffage.vues(Vector3.ZERO).size() > 10)
	p.free()
	racine.free()
