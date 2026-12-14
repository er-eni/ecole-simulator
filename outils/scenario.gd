extends Node
## Scénario de jeu automatisé (headless) : joue les 6 tâches dans la VRAIE scène 3D et vérifie
## que l'affichage suit le modèle. Toute erreur de script apparaît dans la sortie.
## godot --headless --path . res://outils/scenario.tscn   (code 0 = OK)

var _echecs: Array[String] = []
var _jeu: Node
var _ecole: Node
var _m: ModeleEcole


func _ready() -> void:
	EtatJeu.demarrer_partie_temporaire()
	_m = EtatJeu.ecole()
	_m.minuteur_prospect = 1e9
	_m.minuteur_panne = 1e9
	_m.minuteur_dechet = 1e9
	_lancer_jeu()
	Engine.time_scale = 4.0
	await _attendre(0.5)

	# --- A : accueil ---
	DebugEcole.ajouter_prospect(_m)
	_m.minuteur_prospect = 1e9
	_verifier(_ecole._file.size() == 1, "un prospect visible dans la file")
	await _attendre(9.0)
	_ecole._sur_accueil(null)
	_verifier(_m.nb_eleves() == 1, "élève inscrit")
	_verifier(_ecole._file.is_empty(), "file vidée")
	await _attendre(14.0)
	var eleve: Personnage = _ecole._eleves.values()[0]
	_verifier(not eleve.en_marche(), "l'élève est arrivé à sa place")
	_verifier(eleve.animation_repos == "sit", "l'élève est assis")

	# --- B : commande, camion, carton, installation ---
	EtatJeu.ajouter_argent(5000.0)
	_verifier(_m.commander_poste(), "commande d'un poste")
	await _attendre(Equilibrage.LIVRAISON_DELAI_S + 4.0)
	_verifier(_ecole._cartons_sol.size() == 1, "carton livré sur la palette")
	_ecole._prendre_carton(null, _ecole._cartons_sol[0])
	_verifier(_ecole.porte_carton(), "carton porté")
	await _attendre(0.2)
	var emplacement := -1
	for p in _m.nb_postes_total():
		if _m.emplacement_installable(p):
			emplacement = p
			break
	_verifier((_ecole._postes[emplacement]["fantome"] as Node3D).visible, "emplacement lumineux affiché")
	var corps: StaticBody3D = _ecole._postes[emplacement]["corps"]
	_verifier(corps.collision_layer == 0, "pas de collision avant installation")
	_ecole._sur_installation(null, emplacement)
	_verifier(corps.collision_layer != 0, "collision après installation")
	_verifier((_ecole._postes[emplacement]["zone"] as Interactif).collision_layer == 0, "zone inactive hors de la visée")
	_verifier(_m.postes_installes[emplacement] and not _ecole.porte_carton(), "poste installé")

	# --- Personnage : deux cartons à la fois ---
	EtatJeu.ajouter_argent(5000.0)
	_verifier(EtatJeu.profil.ameliorer("cartons"), "bras améliorés")
	_verifier(_m.commander_poste() and _m.commander_poste(), "deux commandes")
	await _attendre(Equilibrage.LIVRAISON_DELAI_S + 14.0)
	_verifier(_ecole._cartons_sol.size() == 2, "deux cartons livrés")
	_ecole._prendre_carton(null, _ecole._cartons_sol[0])
	_ecole._prendre_carton(null, _ecole._cartons_sol[0])
	_verifier(_ecole._carton_porte.get_child_count() == 2 and _ecole._mains_pleines(), "deux cartons dans les bras")
	for p in _m.nb_postes_total():
		if _ecole.porte_carton() and _m.emplacement_installable(p):
			_ecole._sur_installation(null, p)
	_verifier(not _ecole.porte_carton() and _m.cartons == 0, "les deux postes installés")

	# --- C : cours ---
	_ecole._sur_lancer_cours(null, 0)
	_verifier(_m.session_active(0), "cours lancé")
	var diapo: Node3D = _ecole._tableaux[0]["diapo"]
	var titre: Label3D = _ecole._tableaux[0]["diapo_titre"]
	var premiere := titre.text
	_verifier(diapo.visible and premiere != "", "fiche projetée au tableau")
	await _attendre(Equilibrage.DIAPO_DUREE_S + 0.5)
	_verifier(titre.text != premiere, "la fiche suivante s'affiche")

	# --- D : panne + mini-QTE ---
	DebugEcole.provoquer_panne(_m)
	_verifier(_m.pannes.size() == 1, "panne apparue")
	var cible: String = _m.pannes[0]
	_ecole._ouvrir_reparation(null, cible)
	_verifier(_ecole._mini_jeu is MiniJeuReparation, "QTE ouvert")
	_ecole._mini_jeu._terminer(true, 0.0)
	await _attendre(0.6)
	_verifier(_m.pannes.is_empty(), "panne réparée")
	_verifier(_ecole._mini_jeu == null, "QTE fermé")

	# --- E : ménage ---
	DebugEcole.provoquer_dechet(_m)
	_verifier(_m.dechets.size() == 1, "déchet apparu")
	var d: Node3D = _ecole._dechets[_m.dechets[0]]
	(d.find_children("*", "Interactif", true, false)[0] as Interactif).interagir(null)
	_verifier(_m.dechets.is_empty() and _ecole._dechets.is_empty(), "déchet ramassé")

	# --- F : pas de téléphone à Nantes ---
	_verifier(_ecole._telephone.is_empty() and not _m.telephone_pret(), "pas de téléphone à Nantes")

	# --- Personnel, salle 2, diplôme ---
	_verifier(_m.embaucher("secretaire"), "secrétaire embauchée")
	_verifier(_ecole._secretaire != null, "secrétaire visible")
	_verifier(_m.debloquer_salle(1), "salle 2 ouverte")
	await _attendre(0.3)
	_verifier(_ecole._barrieres.is_empty(), "barrière retirée")
	DebugEcole.diplomer_tous(_m)
	_verifier(_m.diplomes == 1 and _ecole._eleves.is_empty(), "élève diplômé")
	await _attendre(20.0)

	# --- Améliorations, prof, grève, paliers ---
	EtatJeu.ajouter_argent(100000.0)
	for c: String in Equilibrage.CONFORT:
		_verifier(_m.acheter_confort(c), "confort " + c)
		_verifier(_ecole.get_node_or_null("Confort_" + c) != null, "décor " + c)
	_verifier(_m.ameliorer_cours(), "cours amélioré")
	_verifier(_m.embaucher_prof() and _ecole._profs.size() == 1, "prof visible")
	_m.pannes.append("cafe")
	await _attendre(Equilibrage.GREVE_DELAI_S + 1.0)
	_verifier(_m.greve and _ecole._manifestation != null, "manifestation devant l'école")
	_m.reparer("cafe")
	await _attendre(0.3)
	_verifier(_ecole._manifestation == null and _ecole._profs[0].visible, "fin de la manifestation")
	await _attendre(25.0)
	# --- Tablette ---
	var tablette: Tablette = null
	for n: Node in _jeu.get_children():
		if n is Tablette:
			tablette = n
	tablette.ouvrir()
	await _attendre(0.5)
	_verifier(Tablette.ouverte, "tablette ouverte")
	_verifier(tablette._accueil.visible and tablette._tuiles.size() == Tablette.PAGES.size(), "accueil à tuiles")
	tablette._tuiles[0].pressed.emit()
	_verifier(not tablette._accueil.visible and tablette._retour.visible, "une tuile ouvre sa page")
	tablette._retour.pressed.emit()
	_verifier(tablette._accueil.visible, "Retour revient à l'accueil")
	tablette.fermer()

	# --- Rechargement de la scène avec un état chargé (cartons, pannes, déchets, file) ---
	DebugEcole.inscrire(_m, 3)
	_m.cartons += 2
	_m.pannes.append("cafe")
	_m.dechets.append(2)
	_m.file_prospects.append(30.0)
	var sauvegarde := EtatJeu.vers_dictionnaire()
	EtatJeu.depuis_dictionnaire(sauvegarde)
	_m = EtatJeu.ecole()
	_m.minuteur_prospect = 1e9
	_m.minuteur_panne = 1e9
	_m.minuteur_dechet = 1e9
	_jeu.queue_free()
	await get_tree().process_frame
	_lancer_jeu()
	await _attendre(1.0)
	_verifier(_ecole._eleves.size() == _m.nb_eleves(), "élèves recréés au chargement")
	_verifier(_ecole._cartons_sol.size() == 2, "cartons recréés")
	_verifier((_ecole._equipements["cafe"]["zone"] as Interactif).actif, "panne de la machine à café recréée")
	_verifier(_ecole._dechets.size() == 1 and _ecole._file.size() == 1, "déchet et file recréés")

	# --- Agent d'entretien : il travaille, s'endort, se réveille ---
	_m.pannes.clear()
	EtatJeu.ajouter_argent(200000.0)
	_verifier(_m.ameliorer_agent() and _ecole._agent != null, "agent visible")
	_m.agent_sieste_s = 1e9
	await _attendre(Equilibrage.AGENT_DUREES_TACHE_S[0] * 2.0 + 2.0)
	_verifier(_m.dechets.is_empty(), "l'agent a ramassé le déchet")
	_m.agent_sieste_s = 0.1
	await _attendre(9.0)
	_verifier(_m.agent_endormi and _ecole._zone_agent.actif, "agent endormi, à réveiller")
	_ecole._zone_agent.interagir(null)
	_verifier(not _m.agent_endormi and not _ecole._zone_agent.actif, "agent réveillé")

	# --- Manifestation étudiante ---
	for i in 8:
		_m.dechets.append(i)
	_m.confort.clear()
	_m.satisfaction = 1.0
	_m.agent_niveau = 0
	await _attendre(0.5)
	_verifier(_m.greve_eleves and _ecole._manif_eleves != null, "les étudiants manifestent")
	_m.dechets.clear()
	_m.pannes.clear()
	_m.satisfaction = 80.0
	await _attendre(0.5)
	_verifier(not _m.greve_eleves and _ecole._manif_eleves == null, "fin de la manifestation étudiante")

	# --- Permis, voiture, conduite, changement de ville ---
	_verifier(EtatJeu.garage.acheter_permis() and EtatJeu.garage.choisir("tacot"), "permis et tacot")
	var route: RouteEcole = _ecole.route
	_verifier(route.voiture != null, "voiture garée devant l'école")
	route.voiture.zone.interagir(null)
	_verifier(route.conduit(), "au volant")
	var depart := route.voiture.global_position
	Input.action_press("avancer")
	await _attendre(2.0)
	Input.action_release("avancer")
	_verifier(route.voiture.global_position.distance_to(depart) > 5.0, "la voiture roule")
	await _attendre(2.0)
	route.voiture.arreter_conduite()
	_verifier(not route.conduit() and (_jeu.get("joueur") as Joueur).controles_actifs, "descendu de voiture")
	_verifier(not route.preparer_voyage(-1), "pas de ville avant Nantes")
	_verifier(route.preparer_voyage(1) and EtatJeu.ecole_actuelle == "rennes", "départ pour Rennes")
	_jeu.queue_free()
	await get_tree().process_frame
	_lancer_jeu()
	await _attendre(1.0)
	_verifier(_ecole.modele.id == "rennes" and _ecole.modele.nb_salles() == 3, "école de Rennes chargée")
	_verifier((_ecole.route as RouteEcole).conduit(), "arrivée au volant")

	# --- Téléphone du bureau (ville 2) ---
	_m = EtatJeu.ecole()
	_m.satisfaction = 100.0
	await _attendre(0.5)
	_verifier(_m.palier_max == Equilibrage.CONTRATS.size() - 1, "tous les OPCO débloqués")
	_m.recharge_telephone = 0.0
	_ecole._ouvrir_telephone(null)
	_verifier(_ecole._mini_jeu is MiniJeuTelephone, "mini-jeu téléphone ouvert")
	_ecole._mini_jeu._terminer(true, 0.0)
	await _attendre(0.6)
	_verifier(int(EtatJeu.statistiques.get("contrats_signes", 0.0)) == 1, "contrat signé")
	_m.recharge_telephone = 0.0
	_ecole._ouvrir_telephone(null)
	var appel: MiniJeuTelephone = _ecole._mini_jeu
	_touche(appel, KEY_4)
	_verifier(appel.palier == 3 and appel._sequence.size() == 8, "OPCO 3 : 8 touches")
	var fausse: Key = KEY_W if appel._sequence[0] != KEY_W else KEY_S
	_touche(appel, fausse)
	_verifier(not appel._fini, "une erreur est tolérée")
	_touche(appel, fausse)
	_verifier(appel._fini, "la deuxième erreur perd le contrat")
	await _attendre(5.0)

	# --- Ordinateur du bureau (ville 2) ---
	_m = EtatJeu.ecole()
	_m.file_prospects.clear()
	_ecole._ouvrir_ordinateur(null)
	var pc: OrdinateurBureau = _ecole._mini_jeu
	pc.afficher_linkedin()
	_verifier(pc.bouton_publier.disabled, "post vide : bouton grisé")
	pc.champ.text = "Fier d'annoncer que je suis fier."
	pc.publier()
	_verifier(_m.file_prospects.size() == 6, "six prospects après le post")
	_verifier(Compte.linkedin_fil.size() >= 1 and str(Compte.linkedin_fil[-1]["texte"]) == "Fier d'annoncer que je suis fier.", "le message est dans le fil")
	_verifier(pc.champ.text == "" and pc.bouton_publier.disabled, "champ vidé, recharge en cours")
	_verifier(_ecole._mini_jeu == pc, "la messagerie reste ouverte après un message")
	pc.annuler()
	await _attendre(1.0)
	_verifier(_ecole._mini_jeu == null, "ordinateur refermé")

	# --- Examen du permis : code puis rond-point ---
	EtatJeu.garage.permis = false
	EtatJeu.garage.code_ok = false
	EtatJeu.ajouter_argent(Equilibrage.PERMIS_PRIX)
	var rt: RouteEcole = _ecole.route
	(rt.voiture as Voiture).arreter_conduite()
	await _attendre(0.5)
	rt.demander_examen()
	var code: MiniJeuCode = null
	for n: Node in _ecole.get_children():
		if n is MiniJeuCode:
			code = n
	_verifier(code != null, "questionnaire ouvert")
	for i in 10:
		code.repondre(code.examen.position_bonne())
	await _attendre(5.0)
	_verifier(EtatJeu.garage.code_ok and rt.rond_point != null, "code réussi, rond-point lancé")
	var rp: RondPoint = rt.rond_point
	# Choc : on pose la voiture du joueur sur une voiture du trafic
	rp.voiture.global_position = rp.global_position + (rp.trafic[0]["noeud"] as Node3D).position
	await _attendre(12.0)
	_verifier(rt.rond_point == null and not EtatJeu.garage.permis, "choc : recalé")
	rt.demander_examen()
	rp = rt.rond_point
	rp.trafic.clear()
	rp.voiture.global_position = rp.global_position + Vector3(0, 0.05, RondPoint.ARRIVEE_Z - 1.0)
	await _attendre(12.0)
	_verifier(rt.rond_point == null and EtatJeu.garage.permis, "sortie atteinte : permis obtenu")

	# --- v0.7 : Rush, pauses, doré, carte, fiche, casino ---
	_m = EtatJeu.ecole()
	var guide: Guide = _jeu.get("guide")
	EtatJeu.statistiques["eleves_diplomes"] = maxf(float(EtatJeu.statistiques.get("eleves_diplomes", 0.0)), 4.0)
	for i in 4:
		_ecole._action_reussie()
	_verifier(EtatJeu.rush.palier() == 1, "Rush x2")
	await _attendre(0.3)
	_verifier(_ecole._pauses["clope"]["racine"].visible, "cendrier visible")
	(_ecole._pauses["clope"]["zone"] as Interactif).interagir(null)
	_verifier(EtatJeu.pauses.clope_s > 0.0, "clope prise")
	(_ecole._pauses["cafe"]["zone"] as Interactif).interagir(null)
	_verifier(EtatJeu.pauses.cafe_s > 0.0, "café pris")
	_verifier((_ecole._pauses["clope"]["zone"] as Interactif).raison_blocage() != "", "recharge affichée")
	_m.faire_venir_dore()
	_verifier(_ecole._dore != null, "prospect doré à l'accueil")
	_ecole._attraper_dore(null)
	await _attendre(0.2)
	_verifier(_ecole._dore == null and _m.dore_restant <= 0.0, "doré attrapé")
	guide.actif = true
	EtatJeu.aides.vues.clear()
	EtatJeu.aides.actives = true
	guide.verifier()
	_verifier(guide.fenetre is FicheNouveau and get_tree().paused, "fiche « Nouveau ! » et pause")
	guide.fenetre.fermer()
	_verifier(not get_tree().paused, "jeu relancé")
	await get_tree().process_frame
	EtatJeu.aides.actives = false
	EtatJeu.cartes.choisies = 0
	guide.verifier()
	_verifier(guide.fenetre is ChoixCarte, "choix de carte")
	(guide.fenetre as ChoixCarte).choisir(0)
	_verifier(EtatJeu.cartes.choisies == 1 and not get_tree().paused, "carte choisie")
	guide.actif = false
	await get_tree().process_frame

	EtatJeu.ajouter_argent(10000.0)
	# Une table du casino (le casino 3D n'existe qu'en ligne : ici on ouvre directement la fenêtre d'une table)
	EtatJeu.aides.marquer("casino")
	var table := FenetreCasino.new()
	table.jeu = "crash"
	_ecole.ouvrir_mini_jeu(table)
	var site: CasinoSite = table.site
	var paris := int(EtatJeu.statistiques.get("paris_casino", 0.0))
	site.definir_mise(100.0)
	site.ouvrir("crash")
	site.lancer_crash()
	site.encaisser_crash()
	site.ouvrir("mines")
	site.lancer_mines()
	for i in 25:
		site.ouvrir_case(i)
	_verifier(not site.en_cours, "mines terminées")
	site.ouvrir("plinko")
	site.lancer_plinko()
	await _attendre(4.0)
	site.ouvrir("sous")
	site.lancer_sous()
	await _attendre(5.0)
	site.ouvrir("roulette")
	site.parier_roulette("rouge")
	await _attendre(7.0)
	_verifier(not site.en_cours and int(EtatJeu.statistiques["paris_casino"]) == paris + 5, "les cinq jeux joués")
	table.annuler()
	await _attendre(3.0)

	# --- Menu debug : raccourcis v0.3 ---
	var menu: MenuDebug = null
	for n: Node in _jeu.get_children():
		if n is MenuDebug:
			menu = n
	menu.tout_debloquer()
	menu.donner_voiture("ferrari")
	_verifier(Deblocages.voiture(EtatJeu.statistiques) and EtatJeu.garage.active == "ferrari", "debug : voiture offerte")
	_m = EtatJeu.ecole()
	DebugEcole.inscrire(_m, 2)
	DebugEcole.provoquer_manifestation(_m)
	_verifier(_m.greve_eleves, "debug : manifestation provoquée")

	await _quartier()
	await _lieux_suivants()
	Engine.time_scale = 1.0
	if _echecs.is_empty():
		print("SCENARIO OK")
		get_tree().quit(0)
	else:
		for e in _echecs:
			print("ÉCHEC : ", e)
		get_tree().quit(1)


## v0.8 : à Quimper, un gâteau, un investissement et une partie de pétanque.
func _quartier() -> void:
	_jeu.queue_free()
	await get_tree().process_frame
	EtatJeu.ecole_actuelle = "quimper"
	EtatJeu.ajouter_argent(1_000_000.0)
	_lancer_jeu()
	await _attendre(0.5)
	var q: Quartier = _ecole.quartier
	_verifier(q != null and q.zones.size() == 8, "quartier : trois armes, boulangerie, Kévin, pétanque et deux montures")

	(q.zones["boulangerie"] as Interactif).interagir(null)
	var vitrine: VitrineBoulangerie = _ecole._mini_jeu
	vitrine.acheter("cookie")
	_verifier(EtatJeu.boulangerie.cookie_s > 0.0, "cookie acheté")
	vitrine.annuler()
	await _attendre(1.5)

	(q.zones["kevin"] as Interactif).interagir(null)
	var kevin: FenetreKevin = _ecole._mini_jeu
	kevin.investir(0.1)
	_verifier(EtatJeu.startup.en_cours, "argent confié à Kévin")
	kevin.tour()
	for i in FenetreKevin.CONFIRMATIONS:
		kevin.demander_retrait()
	_verifier(not EtatJeu.startup.en_cours, "billes retirées (ou faillite)")
	kevin.investir(0.1)   # sans effet : la fenêtre est conclue
	EtatJeu.startup.investir(5000.0)
	kevin.annuler()
	await _attendre(2.0)
	_verifier(not EtatJeu.startup.monuments.is_empty() and q._monuments.size() == EtatJeu.startup.monuments.size(),
		"monument planté après la fuite de Kévin")

	(q.zones["petanque"] as Interactif).interagir(null)
	var partie: PartiePetanque = _ecole._mini_jeu
	partie.commencer(true)
	var coups := 0
	while is_instance_valid(partie) and partie.phase != PartiePetanque.Phase.FIN and coups < 4000:
		if partie.phase == PartiePetanque.Phase.VISE:
			var c := partie.partie.coup_marius()
			partie.lancer(c["angle"], c["puissance"], c["tir"])
		await _attendre(0.5)
		coups += 1
	_verifier(is_instance_valid(partie) and partie.phase == PartiePetanque.Phase.FIN, "partie de pétanque terminée")
	await _attendre(6.0)
	_verifier(_ecole._mini_jeu == null and _jeu.get("joueur").camera.current, "vue rendue au joueur")


## v0.10 : passant renversé, Burger Bazar, basket, salon de l'auto (à Lyon).
func _lieux_suivants() -> void:
	_jeu.queue_free()
	await get_tree().process_frame
	EtatJeu.ecole_actuelle = "lyon"
	EtatJeu.ajouter_argent(10_000_000.0)
	EtatJeu.garage.permis = true
	_lancer_jeu()
	await _attendre(0.5)
	var q: Quartier = _ecole.quartier
	_verifier(q.zones.size() == 20, "Lyon : tous les lieux, neuf voitures et la borne des essais")

	(q.zones["voiture_kart"] as Interactif).interagir(null)
	_verifier(EtatJeu.garage.active == "kart", "kart acheté au salon")
	await _attendre(1.0)
	var voiture: Voiture = _ecole.route.voiture
	var passants: Passants = _ecole.passants
	var victime: Personnage = passants.vivants[0]
	var nombre := passants.vivants.size()
	voiture.en_conduite = true
	voiture.vitesse = 12.0
	victime.arreter()
	victime.global_position = voiture.global_position
	passants._physics_process(0.0)
	voiture.en_conduite = false
	voiture.vitesse = 0.0
	_verifier(passants.victimes.size() >= 1 and not passants.vivants.has(victime), "passant renversé, au sol dans sa flaque")
	passants._avancer_victimes(Equilibrage.ECRASE_DUREE_S - 1.0)
	_verifier(not passants.victimes.is_empty(), "encore là avant 1 min 30")
	passants._avancer_victimes(2.0)
	_verifier(passants.victimes.is_empty() and passants.vivants.size() == nombre, "corps et sang disparus après 1 min 30")

	(q.zones["fastfood"] as Interactif).interagir(null)
	var burger: PartieBurger = _ecole._mini_jeu
	await _attendre(1.0)
	_verifier(burger.jeu.temps == Equilibrage.BURGER_DUREE_S, "Burger Bazar : le chrono attend « Commencer »")
	_touche(burger, KEY_SPACE)
	for id in burger.jeu.commande.duplicate():
		_touche(burger, KEY_1 + Burger.INGREDIENTS.find(id))
	_verifier(burger.jeu.servis == 1, "burger servi au clavier")
	burger.jeu.temps = 0.01
	await _attendre(2.0)
	_verifier(EtatJeu.fast_food.menu_s > 0.0 and burger.etape == PartieBurger.Etape.RESULTAT, "résultat affiché, Menu complet actif")
	burger.annuler()
	await _attendre(1.0)
	_verifier(_ecole._mini_jeu == null, "Burger Bazar fermé")

	(q.zones["basket"] as Interactif).interagir(null)
	var basket: PartieBasket = _ecole._mini_jeu
	await _attendre(0.5)
	# Viser le panier à l'écran doit marquer, y compris depuis une position de côté.
	var reussis := 0
	for essai in 4:
		basket.partie.place = Vector2([0.0, 2.6, -2.6, 1.5][essai], 4.5)
		basket._replacer()
		basket.curseur = basket.camera.unproject_position(basket.point_du_plan(-basket.partie.tremblement()))
		var avant := basket.partie.points
		basket.lancer()
		if basket.partie.points > avant:
			reussis += 1
		await _attendre(1.6)
	_verifier(reussis == 4, "basket : le ballon part là où on vise (%d/4)" % reussis)
	basket.curseur = basket.camera.unproject_position(basket.point_du_plan(Vector2(1.5, 0)))
	var points := basket.partie.points
	basket.lancer()
	_verifier(basket.partie.points == points, "viser à côté rate")
	await _attendre(1.6)
	basket.partie.temps = 0.01
	await _attendre(6.0)
	_verifier(_ecole._mini_jeu == null, "concours terminé")

	await _armes(q)

	(q.zones["essais"] as Interactif).interagir(null)
	(_ecole._mini_jeu as ChoixCircuit).choisir("piste")
	await _attendre(1.5)
	var circuit: Circuit = _ecole.route.circuit
	_verifier(circuit != null, "borne des essais : sur la piste")
	var depart := circuit.voiture.global_position
	Input.action_press("avancer")
	await _attendre(1.5)
	Input.action_release("avancer")
	_verifier(circuit.voiture.global_position.x > depart.x + 3.0 and absf(circuit.voiture.global_position.y - Circuit.ALTITUDE) < 1.0,
		"la voiture roule sur la piste sans tomber")
	circuit.voiture.set_physics_process(false)
	circuit.set_physics_process(false)
	for porte: Vector3 in Circuit.portes() + [Circuit.portes()[0]]:
		circuit.avancer(2.0, porte)
	_verifier(float(EtatJeu.statistiques.get("record_piste", 0.0)) > 0.0, "tour de piste chronométré")
	circuit.voiture.arreter_conduite()
	await _attendre(0.5)
	_verifier(_ecole.route.circuit == null and _jeu.get("joueur").camera.current, "retour en ville")

	EtatJeu.garage.permis = false
	var argent := EtatJeu.argent
	(q.zones["essais"] as Interactif).interagir(null)
	(_ecole._mini_jeu as ChoixCircuit).choisir("rondpoint")
	await _attendre(1.5)
	var rond: RondPoint = _ecole.route.rond_point
	_verifier(rond != null and not rond.examen, "borne des essais : au rond-point d'Armor")
	rond._finir(true, "rondpoint.reussi")
	await _attendre(3.0)
	_verifier(_ecole.route.rond_point == null and not EtatJeu.garage.permis and EtatJeu.argent >= argent,
		"rond-point libre : ni permis ni débit")
	EtatJeu.garage.permis = true

	var joueur: Joueur = _jeu.get("joueur")
	joueur.global_position = Vector3(0, -20.0, 20.0)
	await _attendre(0.5)
	_verifier(joueur.global_position.y > -1.0, "tombé dans le vide : ramené devant l'école")
	joueur.global_position = Vector3(0, 0.2, Limites.Z_MAX - 3.0)
	joueur.rotation.y = PI
	Input.action_press("avancer")
	await _attendre(2.5)
	Input.action_release("avancer")
	_verifier(joueur.global_position.z < Limites.Z_MAX and joueur.global_position.z > Limites.Z_MAX - 3.0, "le bord de la carte arrête le joueur")

## Achat au comptoir, arme ou mains, cibles du stand, passants, et rien dans l'école.
func _armes(q: Quartier) -> void:
	var joueur: Joueur = _jeu.get("joueur")
	var porte: PorteArmes = _ecole.porte_armes
	var passants: Passants = _ecole.passants
	var solde := EtatJeu.argent
	for id: String in Equilibrage.ARMES:
		(q.zones["arme_" + id] as Interactif).interagir(null)
	_verifier(EtatJeu.arsenal.armes.size() == 3 and EtatJeu.argent < solde, "trois armes achetées")

	# De la boutique au stand à pied, par la porte du fond.
	joueur.global_position = Armurerie.POSITION + Vector3(3.5, 0.1, 0.0)
	joueur.rotation = Vector3(0, PI, 0)
	Input.action_press("avancer")
	await _attendre(1.5)
	Input.action_release("avancer")
	_verifier(joueur.global_position.z > Armurerie.POSITION.z + 3.5, "on entre dans le stand")

	var touche := InputEventKey.new()
	touche.physical_keycode = KEY_1
	touche.pressed = true
	var objets: ObjetsEnMain = _ecole.objets
	objets._unhandled_input(touche)
	_verifier(porte.sortie and joueur.arme_en_main, "1 : arme en main")
	var premiere := EtatJeu.arsenal.choisie
	objets._unhandled_input(touche)
	_verifier(EtatJeu.arsenal.choisie != premiere, "1 encore : arme suivante")
	touche.physical_keycode = KEY_2
	objets._unhandled_input(touche)
	_verifier(not porte.sortie and not joueur.arme_en_main, "2 : les mains")

	porte.sortir()
	joueur.global_position = Armurerie.POSITION + Vector3(0, 0.1, 5.0)
	await _attendre(0.5)
	var centre := Armurerie.POSITION + Vector3(0, Armurerie.HAUTEUR_CIBLE, Armurerie.Z_CIBLE)
	joueur.camera.look_at(centre)
	var requete := PhysicsRayQueryParameters3D.create(joueur.camera.global_position, centre + Vector3(0, 0, 0.5), 1)
	var touchee := joueur.camera.get_world_3d().direct_space_state.intersect_ray(requete)
	_verifier(not touchee.is_empty() and (touchee["collider"] as Node).has_meta("cible"), "la cible arrête la balle")
	porte.tirer(false)

	# Un passant dans la rue tombe comme sous la voiture.
	joueur.global_position = Vector3(0, 0.1, 20.0)
	await _attendre(1.5)
	var victime: Personnage = passants.vivants[0]
	victime.arreter()
	victime.set_process(false)
	victime.global_position = Vector3(6.0, 0, 20.0)
	joueur.camera.look_at(victime.global_position + Vector3(0, 1.0, 0))
	porte.tirer(false)
	_verifier(not passants.vivants.has(victime) and passants.victimes.size() >= 1, "passant touché, au sol dans sa flaque")

	# Le vrai clic, en passant par les contrôles.
	var autre: Personnage = passants.vivants[0]
	autre.arreter()
	autre.set_process(false)
	autre.global_position = Vector3(1.5, 0, 20.0)
	EtatJeu.arsenal.choisir("assaut")
	for essai in 5:   # la dispersion peut faire manquer une balle
		joueur.camera.look_at(autre.global_position + Vector3(0, 0.9, 0))
		await get_tree().process_frame   # appui en début d'image, comme un vrai clic
		Input.action_press("action_principale")
		await _attendre(0.2)
		Input.action_release("action_principale")
		if not passants.vivants.has(autre):
			break
	_verifier(not passants.vivants.has(autre), "le clic tire")

	joueur.global_position = Vector3(0, 0.1, 5.0)
	await _attendre(0.5)
	_verifier(not porte.sortie and not joueur.arme_en_main, "arme rangée d'office dans l'école")
	porte.sortir()
	_verifier(not porte.sortie, "impossible de la sortir dans l'école")
	joueur.camera.rotation = Vector3.ZERO


func _touche(jeu: MiniJeu, touche: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = touche
	ev.pressed = true
	jeu.entree(ev)


func _lancer_jeu() -> void:
	_jeu = (load("res://jeu/jeu.tscn") as PackedScene).instantiate()
	add_child(_jeu)
	_ecole = _jeu.get("ecole")
	(_jeu.get("guide") as Guide).actif = false


func _attendre(secondes_jeu: float) -> void:
	await get_tree().create_timer(secondes_jeu, true, false, false).timeout


func _verifier(condition: bool, message: String) -> void:
	print(("  ok    " if condition else "  ÉCHEC ") + message)
	if not condition:
		_echecs.append(message)
