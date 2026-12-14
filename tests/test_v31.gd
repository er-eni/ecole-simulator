extends "res://tests/cas_de_test.gd"
## v0.31 : téléphone [A] (messages, contrats entre joueurs) et leurs scènes.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()
	ActeursTirables.vider()


func apres_chaque() -> void:
	ActeursTirables.vider()


func test_nettoyer_sms() -> void:
	verifier_egal(TelephoneJeu.nettoyer("  salut \n\t toi  "), "salut toi")
	verifier_egal(TelephoneJeu.nettoyer("a".repeat(500)).length(), TelephoneJeu.SMS_MAX)
	verifier_egal(TelephoneJeu.nettoyer("   "), "")


func test_messagerie() -> void:
	var t := EtatJeu.telephone
	t.recevoir("Alice", "coucou")
	t.recevoir("Bob", "salut")
	t.noter_envoi("Alice", "ça va ?")
	verifier_egal(t.non_lus, 2)
	verifier_egal(t.interlocuteurs(), ["Alice", "Bob"] as Array[String])
	verifier_egal(t.conversation("Alice").size(), 2)
	verifier(bool(t.conversation("Alice")[1]["moi"]), "mon message")
	t.marquer_lus()
	verifier_egal(t.non_lus, 0)
	for i in 60:
		t.recevoir("Zoe", str(i))
	verifier(t.messages.size() <= TelephoneJeu.BOITE_MAX, "boîte bornée")


func test_prix_et_remboursement() -> void:
	var t := EtatJeu.telephone
	verifier_egal(Equilibrage.TELEPHONE_ORDRE.size(), Equilibrage.TELEPHONE_PRIX.size())
	for type: String in Equilibrage.TELEPHONE_ORDRE:
		verifier(TelephoneJeu.prix(type) > 0.0, type)
		verifier(Protocole.CONTRATS.has(type), "protocole " + type)
		verifier(Textes.t("contrat.%s.titre" % type) != "contrat.%s.titre" % type, "texte " + type)
	EtatJeu.portefeuille.argent = 100000.0
	var total_avant := EtatJeu.portefeuille.total_gagne
	verifier(t.payer("tueur"), "payé")
	verifier_proche(EtatJeu.portefeuille.argent, 100000.0 - TelephoneJeu.prix("tueur"))
	t.rembourser("tueur")
	verifier_proche(EtatJeu.portefeuille.argent, 100000.0)
	verifier_proche(EtatJeu.portefeuille.total_gagne, total_avant, 0.0001, "un remboursement n'est pas un gain")
	EtatJeu.portefeuille.argent = 10.0
	verifier_egal(t.refus("pizza"), "argent")
	verifier(not t.payer("pizza"), "pas assez")
	verifier_egal(t.refus("inconnu"), "inconnu")


func test_amende_jamais_negative() -> void:
	EtatJeu.portefeuille.argent = 300.0
	verifier_proche(EtatJeu.telephone.prelever(2000.0), 300.0)
	verifier_proche(EtatJeu.portefeuille.argent, 0.0)
	verifier_proche(EtatJeu.telephone.prelever(500.0), 0.0)


func test_protocole_sms_et_contrat() -> void:
	verifier_egal(Protocole.message_sms("Alice", "yo")["t"], "sms")
	verifier_egal(Protocole.message_contrat("Alice", "pizza")["type"], "pizza")
	verifier_egal(Protocole.lire_sms({"de": "Bob", "texte": "  hello \n"}), {"de": "Bob", "texte": "hello"})
	verifier(Protocole.lire_sms({"de": "Bob", "texte": "   "}).is_empty(), "vide")
	verifier(Protocole.lire_sms({"de": 3, "texte": "x"}).is_empty(), "mauvais type")
	var c := Protocole.lire_contrat({"type": "blocus", "de": "Bob", "duree_ms": 9999999})
	verifier_egal(c["type"], "blocus")
	verifier(float(c["duree_s"]) <= 600.0, "durée bornée")
	verifier(Protocole.lire_contrat({"type": "bombe", "de": "Bob"}).is_empty(), "type inconnu")
	verifier(Protocole.lire_tel({"genre": "x"}).is_empty(), "genre inconnu")
	verifier_egal(Protocole.lire_tel({"genre": "contrat", "type": "pizza", "raison": "deja"})["raison"], "deja")


func test_sphere_de_tir() -> void:
	var o := Vector3.ZERO
	var d := Vector3(0, 0, 1)
	verifier_proche(Balistique.distance_sphere(o, d, Vector3(0, 0, 10), 1.0), 9.0)
	verifier(Balistique.distance_sphere(o, d, Vector3(3, 0, 10), 1.0) == INF, "manqué")
	verifier(Balistique.distance_sphere(o, d, Vector3(0, 0, -10), 1.0) == INF, "derrière")
	verifier_proche(Balistique.distance_sphere(o, d, Vector3(0.9, 0, 10), 1.0), 10.0 - sqrt(1.0 - 0.81), 0.001)


func test_acteurs_tirables() -> void:
	var cible := _hote()
	cible.global_position = Vector3(0, 0, 20)
	var morts: Array[int] = [0]
	var e := ActeursTirables.enregistrer(cible, 0.5, 0.9, 2, func() -> void: morts[0] += 1)
	var tir := ActeursTirables.viser(Vector3(0, 0.9, 0), Vector3(0, 0, 1), 100.0)
	verifier(not tir.is_empty(), "touché")
	verifier_proche(float(tir["distance"]), 19.5, 0.01)
	verifier(ActeursTirables.viser(Vector3(0, 0.9, 0), Vector3(0, 0, 1), 10.0).is_empty(), "trop loin")
	verifier(not ActeursTirables.toucher(e), "il reste une vie")
	verifier(ActeursTirables.toucher(e), "tombé")
	verifier_egal(morts[0], 1)
	verifier(ActeursTirables.viser(Vector3(0, 0.9, 0), Vector3(0, 0, 1), 100.0).is_empty(), "retiré")
	cible.free()
	# Un nœud supprimé disparaît de la liste.
	var autre := _hote()
	ActeursTirables.enregistrer(autre, 0.5, 0.9, 1, Callable())
	autre.free()
	verifier_egal(ActeursTirables.vivants(), 0)


func test_blocus_ralentit_les_arrivees() -> void:
	var m := EtatJeu.ecole()
	var normal := m.multiplicateur_arrivee()
	m.evenements.blocus = true
	verifier_proche(m.multiplicateur_arrivee(), normal * Equilibrage.BLOCUS_FACTEUR, 0.0001)
	m.evenements.blocus = false
	m.evenements.pizzas = true
	verifier_proche(m.multiplicateur_arrivee(), normal * Equilibrage.PIZZA_FACTEUR, 0.0001)
	m.evenements.pizzas = false
	verifier_proche(m.multiplicateur_arrivee(), normal, 0.0001)


func test_touche_telephone() -> void:
	verifier(InputMap.has_action("telephone"), "action définie")
	for action: String in InputMap.get_actions():
		# Aux commandes d'un aéronef le téléphone est désactivé : la touche sert alors de palonnier.
		if action == "telephone" or action == "palonnier_gauche" or action.begins_with("ui_"):
			continue
		for ev: InputEvent in InputMap.action_get_events(action):
			if ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_Q:
				verifier(false, "touche déjà prise par " + action)


func test_blocus_scene_et_brigade() -> void:
	MondeJeu.regler_en_ligne(0)
	var hote := _hote()
	var b := BlocusCollectif.creer(hote)
	verifier_egal(b.restants(), Equilibrage.BLOCUS_BLOQUEURS)
	verifier(EtatJeu.ecole().evenements.blocus, "blocus actif")
	verifier_egal(ActeursTirables.vivants(), Equilibrage.BLOCUS_BLOQUEURS)
	# Tuer tous les bloqueurs (un tir chacun) met fin au blocus.
	var fini: Array[bool] = [false]
	b.termine.connect(func(_par_brigade: bool) -> void: fini[0] = true)
	for e in ActeursTirables.entrees.duplicate():
		ActeursTirables.toucher(e)
	verifier(fini[0], "terminé")
	verifier(not EtatJeu.ecole().evenements.blocus, "blocus levé")
	hote.free()
	MondeJeu.regler_solo()


func test_tueurs_abattus_ou_partis_ne_restent_pas_en_liste() -> void:
	# Régression : garder un personnage supprimé dans une liste figeait la version web.
	var hote := _hote()
	var joueur_fictif := (load("res://jeu/joueur/joueur.tscn") as PackedScene).instantiate() as Joueur
	hote.add_child(joueur_fictif)
	var equipe := EquipeTueurs.creer(hote, joueur_fictif)
	for i in 200:
		equipe._process(0.1)
		if ActeursTirables.entrees.size() == Equilibrage.TUEURS_VOITURES * Equilibrage.TUEURS_PAR_VOITURE:
			break
	verifier_egal(equipe._tireurs.size(), 4)
	var cible: Dictionary = ActeursTirables.entrees[0]
	var mort: Personnage = cible["suivi"]
	for i in Equilibrage.TUEUR_VIE:
		ActeursTirables.toucher(cible)
	verifier_egal(equipe._tireurs.size(), 3)
	mort.free()
	equipe._process(0.1)
	# Le temps est écoulé : ceux qui restent repartent et sortent de la liste.
	equipe._temps = Equilibrage.TUEUR_DUREE_S
	equipe._process(0.1)
	verifier_egal(equipe._tireurs.size(), 0)
	verifier_egal(ActeursTirables.vivants(), 0)
	hote.free()


func test_bloqueur_touche_sort_de_la_liste() -> void:
	MondeJeu.regler_en_ligne(0)
	var hote := _hote()
	var b := BlocusCollectif.creer(hote)
	var cible: Dictionary = ActeursTirables.entrees[0]
	var mort: Personnage = cible["suivi"]
	ActeursTirables.toucher(cible)
	verifier_egal(b.bloqueurs.size(), Equilibrage.BLOCUS_BLOQUEURS - 1)
	mort.free()
	for i in 80:
		b._process(0.1)
	verifier_egal(b.restants(), Equilibrage.BLOCUS_BLOQUEURS - 1)
	hote.free()
	MondeJeu.regler_solo()


func test_blocus_devant_l_ecole_et_dans_la_zone_de_tir() -> void:
	MondeJeu.regler_en_ligne(0)
	var p := BlocusCollectif.point_devant_ecole()
	verifier(MondeJeu.distance_centre(p) <= Balistique.rayon_libre(), "on peut tirer dessus")
	verifier(not Balistique.dans_l_ecole(p), "pas dans l'école")
	MondeJeu.regler_solo()


func _hote() -> Node3D:
	var n := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(n)
	return n


func test_depanneur_saisit_puis_rend_la_voiture() -> void:
	var hote := _hote()
	var voiture := Voiture.creer(hote, "tacot", Vector3(0, 0, 5), 0.0)
	var joueur_fictif := Joueur.new()
	var d := Depanneur.creer(hote, joueur_fictif)
	verifier(d._camion != null, "camion créé")
	# Le camion arrive sur la voiture (15 s simulées), qui disparaît.
	for i in 400:
		d._process(0.1)
		if d._phase == 1:
			break
	verifier_egal(d._phase, 1)
	verifier(not voiture.visible, "voiture en fourrière")
	verifier_egal(voiture.collision_layer, 0)
	# La fourrière passe : la voiture revient à sa place.
	for i in 500:
		d._process(0.1)
		if d._phase == 2:
			break
	verifier(voiture.visible, "voiture rendue")
	verifier_proche(voiture.global_position.z, 5.0, 0.01)
	verifier(voiture.zone.actif, "on peut remonter dedans")
	hote.free()
	joueur_fictif.free()


func test_depanneur_sans_voiture_ne_plante_pas() -> void:
	var hote := _hote()
	var joueur_fictif := Joueur.new()
	var d := Depanneur.creer(hote, joueur_fictif)
	verifier(d._camion == null, "rien à remorquer")
	hote.free()
	joueur_fictif.free()
