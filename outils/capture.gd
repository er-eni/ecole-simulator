extends Node
## Outil de capture d'écran automatique (vérification visuelle des jalons).
## godot --path . res://outils/capture.tscn -- --scene=res://jeu/jeu.tscn --sortie=docs/captures/x.png
##   [--attente=90] [--eleves=3] [--argent=1234] [--regard=-12,0] (tangage,lacet en degrés)
## Pour la scène de jeu, une partie temporaire (non sauvegardée) est créée.


func _ready() -> void:
	var args := _lire_arguments()
	var chemin_scene: String = args.get("scene", "res://jeu/jeu.tscn")
	var sortie: String = args.get("sortie", "docs/captures/capture.png")
	var attente := int(args.get("attente", "90"))
	# La position du curseur ne doit pas faire tourner la vue pendant la capture (non enregistré).
	Parametres.souris_distance = false

	if chemin_scene == "res://jeu/jeu.tscn":
		EtatJeu.demarrer_partie_temporaire()
		EtatJeu.argent = float(args.get("argent", "0"))
		if args.has("ville"):
			EtatJeu.ecole_actuelle = str(args["ville"])
		if args.has("voiture"):
			EtatJeu.garage.permis = true
			EtatJeu.garage.voitures.append(str(args["voiture"]))
			EtatJeu.garage.active = str(args["voiture"])
			if args.has("conduite"):
				EtatJeu.arrivee_en_voiture = 1
		var m := EtatJeu.ecole()
		if args.has("salle2"):
			m.salles_debloquees[1] = true
		DebugEcole.inscrire(m, int(args.get("eleves", "0")))
		for i in int(args.get("prospects", "0")):
			m.file_prospects.append(Equilibrage.PROSPECT_PATIENCE_S)
		for i in int(args.get("cartons", "0")):
			m.cartons += 1
		for i in int(args.get("dechets", "0")):
			m.dechets.append(i * 3 % PlanNantes.DECHETS.size())
		if args.has("pannes"):
			for cible: String in str(args["pannes"]).split(","):
				m.pannes.append(cible)
		if args.has("cours"):
			m.sessions[0] = m.duree_session()
		if args.has("secretaire"):
			m.employes["secretaire"] = {"niveau": 1, "minuteur": 99.0}
		if args.has("confort"):
			m.confort.assign(Equilibrage.CONFORT.keys())
			m.satisfaction = 100.0
		if args.has("prof"):
			m.profs = 1
		if args.has("greve"):
			m.profs = 1
			if not m.pannes.has("cafe"):
				m.pannes.append("cafe")
			m.temps_sans_cafe = Equilibrage.GREVE_DELAI_S
			m.greve = true
		if args.has("agent"):
			m.agent_niveau = 1
			m.agent_sieste_s = 1e9
			m.agent_endormi = str(args["agent"]) == "dort"
		if args.has("manif"):
			m.greve_eleves = true
			m.satisfaction = 2.0
			for i in 8:
				m.dechets.append(i)
		if args.has("palier"):
			m.palier_max = int(args["palier"])
		if args.has("diplomes"):
			EtatJeu.statistiques["eleves_diplomes"] = float(args["diplomes"])
		if args.has("effets"):
			EtatJeu.statistiques["eleves_diplomes"] = 4.0
			for i in 9:
				EtatJeu.rush.action()
			EtatJeu.pauses.prendre("clope")
			EtatJeu.pauses.prendre("cafe")
		if args.has("dore"):
			m.faire_venir_dore()
		# Pas d'événements aléatoires pendant la capture
		m.minuteur_panne = 1e9
		m.minuteur_dechet = 1e9
		m.minuteur_prospect = 1e9

	var scene: Node = (load(chemin_scene) as PackedScene).instantiate()
	add_child(scene)
	if scene.get("guide") is Guide:
		(scene.get("guide") as Guide).actif = false
	if args.has("fiche") or args.has("cartes"):
		await get_tree().process_frame
		var fenetre: FenetrePause = ChoixCarte.new()
		if args.has("fiche"):
			fenetre = FicheNouveau.new()
			(fenetre as FicheNouveau).id = str(args["fiche"])
		process_mode = Node.PROCESS_MODE_ALWAYS
		scene.add_child(fenetre)
	if args.has("boutique"):
		await get_tree().process_frame
		var q: Quartier = scene.get("ecole").get("quartier")
		match str(args["boutique"]):
			"vitrine":
				q.ouvrir_vitrine()
			"kevin":
				q.ouvrir_kevin()
				await get_tree().process_frame
				var k: FenetreKevin = scene.get("ecole").get("_mini_jeu")
				if args.has("investi"):
					k.investir(1.0)
					for i in 5:
						k.tour()
			"burger":
				q.ouvrir_burger()
				await get_tree().process_frame
				var bg: PartieBurger = scene.get("ecole").get("_mini_jeu")
				if args.has("investi"):
					bg.commencer()
					bg.poser(bg.jeu.commande[0])
			"circuits":
				q.ouvrir_circuits()
			"flan":
				q.ouvrir_vitrine()
				await get_tree().process_frame
				(scene.get("ecole").get("_mini_jeu") as VitrineBoulangerie).acheter("flan")
			"piste":
				(scene.get("ecole").get("route") as RouteEcole).aller_au_circuit()
			"basket":
				q.ouvrir_basket()
			"petanque":
				q.ouvrir_petanque()
				await get_tree().process_frame
				var pt: PartiePetanque = scene.get("ecole").get("_mini_jeu")
				if args.has("investi"):
					pt.commencer(false)
					pt.lancer(0.05, 0.4, false)
	if args.has("monuments"):
		EtatJeu.startup.monuments.assign(DonneesQuartier.MONUMENTS)
		(scene.get("ecole").get("quartier") as Quartier).actualiser_monuments(false)
	if args.has("renverses"):
		await get_tree().process_frame
		var pa: Passants = scene.get("ecole").get("passants")
		for i in 2:
			var victime: Personnage = pa.vivants[0]
			victime.global_position = Vector3(i * 2.4 - 1.2, 0, 16.0 + i)
			pa.renverser(victime)
	if args.has("casino"):
		await get_tree().process_frame
		var ec: Node = scene.get("ecole")
		EtatJeu.aides.marquer("casino")
		ec.call("_ouvrir_ordinateur", null)
		var ordi: OrdinateurBureau = ec.get("_mini_jeu")
		ordi.afficher_casino()
		if str(args["casino"]) != "1":
			ordi.site.ouvrir(str(args["casino"]))
	if args.has("position") and scene.get("joueur") is Joueur:
		var c := str(args["position"]).split(",")
		(scene.get("joueur") as Joueur).global_position = Vector3(float(c[0]), float(c[1]), float(c[2]))
	if args.has("tablette"):
		await get_tree().process_frame
		for n: Node in scene.get_children():
			if n is Tablette:
				(n as Tablette).ouvrir()
				(n as Tablette)._afficher_onglet(int(args.get("onglet", "0")))
	if args.has("mini_jeu") and scene.get("ecole") != null:
		await get_tree().process_frame
		var ecole: Node = scene.get("ecole")
		if args["mini_jeu"] == "telephone":
			ecole.call("_ouvrir_telephone", null)
		else:
			ecole.call("_ouvrir_reparation", null, EtatJeu.ecole().pannes[0])
	if args.has("regard") and scene.get("joueur") is Joueur:
		var j: Joueur = scene.get("joueur")
		var angles := str(args["regard"]).split(",")
		j.tete.rotation.x = deg_to_rad(float(angles[0]))
		if angles.size() > 1:
			j.rotation.y = deg_to_rad(float(angles[1]))

	if args.has("debug"):
		await get_tree().process_frame
		for n: Node in scene.get_children():
			if n is MenuDebug:
				(n as MenuDebug).visible = true
	if args.has("porte"):
		await get_tree().process_frame
		EtatJeu.profil.niveaux["cartons"] = 3
		var e: Node = scene.get("ecole")
		for i in int(args["porte"]):
			e.call("_prendre_carton", null, e.get("_cartons_sol")[0])
	if args.has("pc") or args.has("quiz") or args.has("rondpoint"):
		await get_tree().process_frame
		var e: Node = scene.get("ecole")
		if args.has("pc"):
			e.call("_ouvrir_ordinateur", null)
			if str(args["pc"]) == "post":
				var pc: OrdinateurBureau = e.get("_mini_jeu")
				pc.afficher_linkedin()
				pc.champ.text = "Ravi d'annoncer que notre machine à café fonctionne."
				pc._actualiser_publier()
		elif args.has("quiz"):
			(e.get("route") as RouteEcole).demander_examen()
		else:
			(e.get("route") as RouteEcole).lancer_rond_point()
	if args.has("camera"):
		var v := str(args["camera"]).split_floats(",")
		var cam := Camera3D.new()
		cam.fov = 60.0
		scene.add_child(cam)
		cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
		cam.make_current()
	for i in attente:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	var chemin := sortie if sortie.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(sortie)
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := image.save_png(chemin)
	print("Capture : ", chemin, " (", image.get_width(), "x", image.get_height(), ") ", error_string(erreur))
	get_tree().quit(0 if erreur == OK else 1)


func _lire_arguments() -> Dictionary:
	var resultat := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var morceaux := a.substr(2).split("=", true, 1)
			resultat[morceaux[0]] = morceaux[1]
		elif a.begins_with("--"):
			resultat[a.substr(2)] = "1"   # drapeau simple (--cours, --tablette…)
	return resultat
