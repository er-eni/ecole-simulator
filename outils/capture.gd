extends Node
## Outil de capture d'écran automatique (vérification visuelle des jalons).
## godot --path . res://outils/capture.tscn -- --scene=res://jeu/jeu.tscn --sortie=docs/captures/x.png
##   [--attente=90] [--eleves=3] [--argent=1234] [--regard=-12,0] (tangage,lacet en degrés)
##   [--montee] : fenêtre de la conseillère (avec --salle2, en Nantes)
##   [--admin] : avec --monde, panneau de l'administrateur ouvert (joueurs fictifs)
##   [--monde=3] : simule une partie en ligne sur la parcelle 3 (panneaux et joueurs fictifs, sans serveur)
##   [--maisons=0:petite,1:palace,2:~chateau:0.5] : avec --monde, parcelles de maison achetées (« ~ » : chantier à 50 %)
##   [--boutique=constructeur] : la fenêtre du constructeur de maisons ([--survol=palace] : maison du catalogue,
##     [--confirmer=petite:palace] : fenêtre « Es-tu sûr ? »)
##   [--chargement] : l'écran de chargement plein écran
##   [--voisins=paris] : avec --monde, les neuf autres parcelles occupées par des écoles de cette ville
##   [--tablette --onglet=3 --defiler --prestige=4] : tablette ouverte (accueil sans --onglet), page défilée en bas
##   [--visite=paris:12:7] : avec --monde, école voisine construite en entier (ville, places, élèves) ; la caméra
##     --vue-visite=x,y,z,tx,ty,tz est dans son repère (--a-pied met le joueur à la place de la caméra)
##   [--devant=0:6] : se place à 6 m devant la maison de la parcelle 0 (avec --monde et --maisons), face à elle
##   [--vue=x,y,z,tx,ty,tz] : caméra libre en coordonnées du monde (centre de la carte en 0,0) ; [--fov=70] ; [--sanshud] : sans interface
##   [--aeronef=jet_moyen:x,y,z,cap,tangage,roulis] : pose cet aéronef de l'aéroport (monde, degrés) ; plusieurs séparés par « ; »
##   [--parachute=40] : le joueur tombe de 40 m (--position pour l'endroit) avec un parachute ouvert
##   [--heure=22] : heure du jour (cycle jour/nuit) ; [--meteo=pluie] : ciel imposé (clair par défaut)
##   [--contrat=blocus,tueur,pizza,controleur,paparazzi,depanneur] : lance ces contrats du téléphone chez moi ; [--brigade=8] : appelle la brigade après 8 s ; [--temps=6] : temps accéléré ; [--telephone=accueil|messages|appels|conversation:Alice|cible::tueur] : ouvre le téléphone
##   [--vue-maison=0,12,4] : caméra devant la parcelle de maison 0, à 12 m et 4 m de haut
##   [--mesure] : affiche les images/s et les appels de rendu avant de capturer ; [--mesure-visite] : durée de construction d'une école visitée
##   [--lieu=salon_etudiant --vue-lieu=0,4,-12,0,3,10] : avec --monde, caméra dans le repère d'un lieu du quartier
##   [--explication=1] : explication du salon étudiant, à cette étape ; [--boosts] : cartes et boosts fictifs
##   [--lac] : lac débloqué ; [--vue-lac=x,y,z,tx,ty,tz] : caméra dans le repère du lac ; [--carnet] : carnet de pêche
##   [--prise=carpe_doree] : affichage d'une prise ; [--montures] : trottinette et chariot achetés ; [--objet=canne]
##   [--tenus=pistolet,sniper,canne,trottinette] : des joueurs fictifs tiennent ces objets
## Pour la scène de jeu, une partie temporaire (non sauvegardée) est créée.


func _ready() -> void:
	var args := _lire_arguments()
	var chemin_scene: String = args.get("scene", "res://jeu/jeu.tscn")
	var sortie: String = args.get("sortie", "docs/captures/capture.png")
	var attente := int(args.get("attente", "90"))
	if args.has("heure"):
		Ambiance.heure_forcee = float(args["heure"])
	# Météo fixée pour les captures (sinon elle suit l'heure UTC) : clair par défaut, ou --meteo=clair|nuageux|pluie|brouillard|orage.
	MeteoCiel.forcee = Meteo.bloc_ciel(maxi(Meteo.CIELS.find(str(args.get("meteo", "clair"))), 0), 0)
	# La position du curseur ne doit pas faire tourner la vue pendant la capture (non enregistré).
	Parametres.souris_distance = false

	if chemin_scene == "res://jeu/jeu.tscn":
		EtatJeu.demarrer_partie_temporaire()
		EtatJeu.argent = float(args.get("argent", "0"))
		if args.has("ville"):
			EtatJeu.ecole_actuelle = str(args["ville"])
		if args.has("prestige"):   # --prestige=4 : revenus cumulés pour 4 points, une renaissance déjà faite
			EtatJeu.portefeuille.total_gagne = Equilibrage.RENAISSANCE_SEUIL * pow(float(args["prestige"]), 2.0)
			EtatJeu.renaissance.nombre = 1
			EtatJeu.renaissance.points = 3
			EtatJeu.renaissance.points_gagnes = 3
		if args.has("boosts"):
			EtatJeu.cartes.possedees.merge({"tarifs": 2, "flyers": 1, "onduleur": 3}, true)
			EtatJeu.renaissance.nombre = 2
			EtatJeu.renaissance.points_gagnes = 7
			EtatJeu.renaissance.boosts.merge({"frais": 2, "primes": 1, "postes": 1}, true)
			EtatJeu.profil.niveaux["prime"] = 1
			EtatJeu.garage.voitures.append("tacot")
		if args.has("voiture"):
			EtatJeu.garage.permis = true
			EtatJeu.garage.voitures.append(str(args["voiture"]))
			EtatJeu.garage.active = str(args["voiture"])
			if args.has("conduite"):
				EtatJeu.arrivee_en_voiture = 1
		if args.has("lac"):
			EtatJeu.renaissance.nombre = maxi(EtatJeu.renaissance.nombre, 1)
			EtatJeu.renaissance.boosts["lac"] = 1
			EtatJeu.peche.canne = 1
			EtatJeu.peche.enregistrer("gardon", 0.4)
			EtatJeu.peche.enregistrer("carpe", 6.2)
			EtatJeu.peche.enregistrer("carpe_doree", 12.0)
		if args.has("theme"):   # --theme=retro : thème de décoration choisi
			EtatJeu.perso.possedes.assign(DonneesDecor.ORDRE)
			EtatJeu.perso.theme = str(args["theme"])
		if args.has("montures"):
			EtatJeu.mobilite.possedes.assign(Equilibrage.MOBILITES_ORDRE)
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

	if args.has("monde") and chemin_scene == "res://jeu/jeu.tscn":
		_simuler_monde(int(args["monde"]))
		Compte.est_admin = args.has("admin")
		if args.has("voisins"):
			var liste: Array[Dictionary] = []
			for p in DonneesReseau.NB_PARCELLES:
				var moi := p == int(args["monde"])
				liste.append({"p": p, "nom": "Moi" if moi else "Joueur%d" % p, "ecole": EtatJeu.ecole_actuelle if moi else str(args["voisins"]), "en_ligne": false})
			Compte.parcelles = liste
		if args.has("maisons"):
			_simuler_maisons(str(args["maisons"]))

	var scene: Node = (load(chemin_scene) as PackedScene).instantiate()
	add_child(scene)
	if args.has("monde") and chemin_scene == "res://jeu/jeu.tscn":
		await get_tree().process_frame
		_simuler_joueurs(int(args["monde"]))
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
	if args.has("admin") and args.has("monde"):
		await get_tree().process_frame
		Compte.admin_joueurs_recus.emit([
			{"nom": "Alice", "parcelle": 0, "ecole": "paris", "admin": false, "activite": Time.get_unix_time_from_system() * 1000.0 - 3.0 * 86400000.0, "en_ligne": false},
			{"nom": "Moi", "parcelle": 3, "ecole": "nantes", "admin": true, "activite": Time.get_unix_time_from_system() * 1000.0, "en_ligne": true},
			{"nom": "Chloe", "parcelle": 4, "ecole": "quimper", "admin": false, "activite": Time.get_unix_time_from_system() * 1000.0, "en_ligne": true},
		])
		for n in scene.get_children():
			if n is PanneauAdmin:
				(n as PanneauAdmin).visible = true
				(n as PanneauAdmin)._choisi = "Chloe"
				(n as PanneauAdmin)._reconstruire()
	if args.has("chargement"):
		EcranChargement.afficher(get_tree(), "chargement.ecole")
	if args.has("montee"):
		await get_tree().process_frame
		var fm := FenetreMontee.new()
		fm.offre = MonteeNiveau.proposition(EtatJeu.ecole())
		process_mode = Node.PROCESS_MODE_ALWAYS
		scene.add_child(fm)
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
			"constructeur":
				q.ouvrir_constructeur()
				await get_tree().process_frame
				var fc: FenetreConstructeur = scene.get("ecole").get("_mini_jeu")
				if args.has("survol"):
					fc._decrire(str(args["survol"]))
				if args.has("confirmer"):
					# « ancienne:nouvelle » : la fenêtre « Es-tu sûr ? »
					var duo := str(args["confirmer"]).split(":")
					fc._demander_confirmation(duo[0], duo[1])
			"flan":
				q.ouvrir_vitrine()
				await get_tree().process_frame
				(scene.get("ecole").get("_mini_jeu") as VitrineBoulangerie).acheter("flan")
			"piste":
				(scene.get("ecole").get("route") as RouteEcole).aller_au_circuit()
			"basket":
				q.ouvrir_basket()
			"duo":
				q.ouvrir_petanque_duo("Chloe", 0, 99, 0.0)
				await get_tree().process_frame
				var duo: PartiePetanque = scene.get("ecole").get("_mini_jeu")
				duo.lancer(0.05, 0.4, false)
				duo.partie.avancer(10.0)
			"petanque":
				q.ouvrir_petanque()
				await get_tree().process_frame
				var pt: PartiePetanque = scene.get("ecole").get("_mini_jeu")
				if args.has("investi"):
					pt.commencer(false)
					pt.lancer(0.05, 0.4, false)
	if args.has("arme"):
		await get_tree().process_frame
		EtatJeu.arsenal.armes.assign(Equilibrage.ARMES.keys())
		EtatJeu.arsenal.choisie = str(args["arme"])
		if args.has("position"):
			var p := str(args["position"]).split(",")
			(scene.get("joueur") as Joueur).global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		(scene.get("ecole").get("porte_armes") as PorteArmes).sortir()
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
		var table := FenetreCasino.new()
		table.jeu = "roulette" if str(args["casino"]) == "1" else str(args["casino"])
		ec.call("ouvrir_mini_jeu", table)
	if args.has("visite"):
		await get_tree().process_frame
		var monde_partage := get_tree().get_first_node_in_group("monde_partage") as MondePartage
		var vv := str(args["visite"]).split(":")
		var def := DonneesEcoles.definition(vv[0])
		var total := 0
		for salle: Dictionary in def["salles"]:
			total += int(salle["postes"])
		var postes: Array = []
		var ouvertes: Array = []
		var eleves: Array = []
		for i in total:
			postes.append(i < int(vv[1]))
		for i in (def["salles"] as Array).size():
			ouvertes.append(i == 0 or int(vv[1]) > i * 9)
		for i in mini(int(vv[2]), int(vv[1])):
			eleves.append({"id": i + 1, "poste": i, "xp": 30.0})
		var voisine := int(args["monde"]) + 1
		var visites: VisitesEcoles = monde_partage._visites
		visites.set_process(false)
		var ecole_voisine := visites.construire(voisine, {"p": voisine, "nom": "Chloe", "ecole": vv[0], "theme": "classique", "etat": {
			"postes_installes": postes, "salles_debloquees": ouvertes, "eleves": eleves, "profs": 2, "agent_niveau": 1,
			"confort": Equilibrage.CONFORT.keys(), "employes": {"secretaire": {"niveau": 1}}, "sessions": [20.0]}})
		if args.has("mesure-visite"):   # --mesure-visite : durée de la construction image par image (sans --attente longue)
			var t0 := Time.get_ticks_usec()
			var images := 0
			var pire := 0.0
			while not ecole_voisine.pret and images < 600:
				var avant := Time.get_ticks_usec()
				await get_tree().process_frame
				pire = maxf(pire, float(Time.get_ticks_usec() - avant) / 1000.0)
				images += 1
			print("VISITE : prête en %d images, étape la plus longue %.0f ms (image la plus longue, rendu compris : %.0f ms)" % [images, ecole_voisine.pire_etape_ms, pire])
		else:
			ecole_voisine.tout_construire()
		if args.has("vue-visite"):
			var w := str(args["vue-visite"]).split_floats(",")
			var racine_voisine := monde_partage.noeud_parcelle(voisine)
			var oeil_visite := Camera3D.new()
			oeil_visite.fov = 70.0
			scene.add_child(oeil_visite)
			oeil_visite.look_at_from_position(racine_voisine.to_global(Vector3(w[0], w[1], w[2])), racine_voisine.to_global(Vector3(w[3], w[4], w[5])))
			oeil_visite.make_current()
	if args.has("devant") and scene.get("joueur") is Joueur:   # --devant=0:6 : à 6 m devant la maison de la parcelle 0, face à elle
		var dv := str(args["devant"]).split(":")
		await get_tree().process_frame
		var parcelle := scene.find_child("Parcelle%d" % int(dv[0]), true, false) as Node3D
		var j := scene.get("joueur") as Joueur
		if parcelle != null:
			j.global_position = parcelle.global_position + parcelle.global_transform.basis * Vector3(0.0, 0.3, 8.0 - (float(dv[1]) if dv.size() > 1 else 6.0))
			j.global_rotation.y = parcelle.global_rotation.y + PI
	if args.has("vue") and args.has("monde"):
		await get_tree().process_frame
		var vw := str(args["vue"]).split_floats(",")
		var oeil_libre := Camera3D.new()
		oeil_libre.fov = float(args.get("fov", "70"))
		oeil_libre.far = 4000.0
		scene.add_child(oeil_libre)
		oeil_libre.look_at_from_position(MondeJeu.vers_local(Vector3(vw[0], vw[1], vw[2])), MondeJeu.vers_local(Vector3(vw[3], vw[4], vw[5])))
		oeil_libre.make_current()
	if args.has("vue-locale") and args.has("monde"):   # --vue-locale=x,y,z,cx,cy,cz : caméra libre, repère de la scène
		await get_tree().process_frame
		var texte_vl := str(args["vue-locale"])
		var ref: Node3D = scene   # « N:... » : repère de la parcelle N (sa maison, par exemple)
		if texte_vl.contains(":"):
			ref = scene.find_child("Parcelle%d" % int(texte_vl.get_slice(":", 0)), true, false) as Node3D
			texte_vl = texte_vl.get_slice(":", 1)
		var vl := texte_vl.split_floats(",")
		var oeil_local := Camera3D.new()
		oeil_local.fov = float(args.get("fov", "70"))
		oeil_local.far = 4000.0
		scene.add_child(oeil_local)
		oeil_local.look_at_from_position(ref.to_global(Vector3(vl[0], vl[1], vl[2])), ref.to_global(Vector3(vl[3], vl[4], vl[5])))
		oeil_local.make_current()
	if args.has("aeronef") and args.has("monde"):
		await get_tree().process_frame
		for texte: String in str(args["aeronef"]).split(";"):
			var morceaux := texte.split(":")
			var node_aero := scene.find_child("Aeronef_" + morceaux[0], true, false) as Aeronef
			if node_aero == null:
				continue
			var vals := morceaux[1].split_floats(",")
			node_aero.global_position = MondeJeu.vers_local(Vector3(vals[0], vals[1], vals[2]))
			node_aero.global_rotation = Vector3(deg_to_rad(vals[4]) if vals.size() > 4 else 0.0, MondeJeu.cap_vers_local(deg_to_rad(vals[3])),
				deg_to_rad(vals[5]) if vals.size() > 5 else 0.0)
	# --voler=avion[,cockpit] : sort cet aéronef sur la piste et le met en vol (instruments visibles).
	if args.has("voler"):
		await get_tree().process_frame
		var choix := str(args["voler"]).split(",")
		var flotte := get_tree().get_first_node_in_group("flotte") as Flotte
		if flotte != null:
			EtatJeu.aviation.possedes.append(choix[0])
			var appareil := flotte.sortir_sur_piste(choix[0])
			Aeronef.vue_cockpit = choix.size() > 1
			appareil.monter()
			appareil.position.y = 40.0
			appareil.au_sol = false
			appareil.gaz = 0.8
			appareil.vitesse = float(appareil.donnees["vitesse"]) * 0.75
			if args.has("en"):   # --en=x,y,z,cap° : à cet endroit de la scène (repère local), descente lente jusqu'à la surface
				var texte_en := str(args["en"])
				var repere: Node3D = null   # « N:... » : repère de la parcelle N
				if texte_en.contains(":"):
					repere = scene.find_child("Parcelle%d" % int(texte_en.get_slice(":", 0)), true, false) as Node3D
					texte_en = texte_en.get_slice(":", 1)
				var e := texte_en.split_floats(",")
				appareil.global_position = repere.to_global(Vector3(e[0], e[1], e[2])) if repere != null else Vector3(e[0], e[1], e[2])
				appareil.rotation.y = deg_to_rad(e[3]) if e.size() > 3 else 0.0
				appareil.vitesse = 0.0
				appareil.gaz = 0.0
				if bool(appareil.donnees["helico"]):
					Input.action_press("vol_descendre", 0.35)
			if args.has("parquer"):   # --parquer=x,y,z,tx,ty,tz : l'appareil reste posé ; caméra libre dans son repère
				appareil.pilote = false
				appareil._rendre_joueur()
				appareil.poser(Vector3(appareil.position.x, 0.0, appareil.position.z), appareil.rotation.y)
				var pk := str(args["parquer"]).split_floats(",")
				var oeil_p := Camera3D.new()
				oeil_p.fov = float(args.get("fov", "70"))
				oeil_p.far = 3000.0
				appareil.add_child(oeil_p)
				oeil_p.top_level = false
				oeil_p.position = Vector3(pk[0], pk[1], pk[2])
				oeil_p.look_at(appareil.to_global(Vector3(pk[3], pk[4], pk[5])))
				oeil_p.make_current()
			if args.has("dos"):   # --dos : sur le dos, le nez un peu levé
				appareil.transform.basis = Basis(Vector3.BACK, PI) * Basis(Vector3.RIGHT, 0.15)
	# --appart[=yaw] : un appartement est à moi et je m'y retrouve (yaw en degrés). --etages : la fenêtre des étages.
	# --chute_tour=âge : la tour du casino a été percutée il y a « âge » secondes.
	if args.has("appart") or args.has("chute_tour") or args.has("vue_tour") or args.has("etages"):
		await get_tree().process_frame
		var tour_hotel := get_tree().get_first_node_in_group("tour_hotel") as TourHotel
		if tour_hotel != null and args.has("appart"):
			Compte.etages = [{"e": 3, "nom": Compte.nom, "paye": Equilibrage.TOUR_ETAGE_PRIX}]
			tour_hotel._reconstruire_debout()
			var moi := scene.get("joueur") as Joueur
			tour_hotel.monter(moi, 3)
			var yaw := str(args["appart"])
			if yaw.is_valid_float():
				moi.rotate_y(deg_to_rad(float(yaw)))
		if tour_hotel != null and args.has("etages"):
			Compte.etages = [{"e": 3, "nom": Compte.nom, "paye": 10000000.0}, {"e": 6, "nom": "Camille", "paye": 14400000.0}]
			EtatJeu.argent = 25000000.0
			tour_hotel.quartier.ouvrir_etages(tour_hotel)
		if tour_hotel != null and args.has("chute_tour"):
			tour_hotel.abattre(24.0, 1.0, Vector3(-8.0, 24.0, 0.0), float(args["chute_tour"]))
		# --vue_tour=x,y,z,tx,ty,tz : caméra libre dans le repère de la tour.
		if tour_hotel != null and args.has("vue_tour"):
			var vt := str(args["vue_tour"]).split_floats(",")
			var oeil_tour := Camera3D.new()
			oeil_tour.far = 4000.0
			scene.add_child(oeil_tour)
			oeil_tour.look_at_from_position(tour_hotel.to_global(Vector3(vt[0], vt[1], vt[2])), tour_hotel.to_global(Vector3(vt[3], vt[4], vt[5])))
			oeil_tour.make_current()	# --menu-vehicules : ouvre le menu des véhicules avec quelques possessions.
	if args.has("menu-vehicules"):
		await get_tree().process_frame
		EtatJeu.garage.voitures.append("tacot")
		EtatJeu.aviation.possedes.append_array(["ulm", "helico", "jet_gros"])
		for n: Node in scene.find_children("*", "CanvasLayer", true, false):
			if n is MenuVehicules:
				(n as MenuVehicules).ouvrir()
	if args.has("telephone") and scene.get("joueur") is Joueur:
		await get_tree().process_frame
		for e in Compte.parcelles:
			e["en_ligne"] = true
		EtatJeu.telephone.recevoir("Alice", "Tu viens à la pétanque ?")
		EtatJeu.telephone.noter_envoi("Alice", "Oui, j'arrive !")
		EtatJeu.telephone.recevoir("Bob", "Attention, j'ai un tueur à gages sur toi 😈")
		var tel := scene.find_children("*", "CanvasLayer", true, false).filter(func(n: Node) -> bool: return n is TelephoneUI)
		if not tel.is_empty():
			var morceaux := str(args["telephone"]).split(":")
			(tel[0] as TelephoneUI).ouvrir(morceaux[0], morceaux[1] if morceaux.size() > 1 else "", morceaux[2] if morceaux.size() > 2 else "")
	if args.has("temps"):
		Engine.time_scale = float(args["temps"])   # --temps=6 : la scène avance 6 fois plus vite (contrats du téléphone)
	if args.has("contrat") and scene.get("joueur") is Joueur:
		await get_tree().process_frame
		var contrats := get_tree().get_first_node_in_group("contrats_recus") as ContratsRecus
		if contrats != null:
			for type: String in str(args["contrat"]).split(","):
				contrats.lancer(type, "Camille")
			if args.has("brigade"):
				get_tree().create_timer(float(args["brigade"])).timeout.connect(contrats.appeler_brigade)
	if args.has("parachute") and scene.get("joueur") is Joueur:
		await get_tree().process_frame
		var jp := scene.get("joueur") as Joueur
		EtatJeu.aviation.parachute = true
		for n: Node in jp.get_children():
			if n is Chute:
				jp.global_position.y = float(args["parachute"])
				jp.velocity = Vector3(0, -8.0, 0)
				(n as Chute).call("_ouvrir")
	if args.has("sanshud"):
		await get_tree().process_frame
		for c: Node in scene.find_children("*", "CanvasLayer", true, false):
			(c as CanvasLayer).visible = false
	if args.has("position") and scene.get("joueur") is Joueur:
		var c := str(args["position"]).split(",")
		(scene.get("joueur") as Joueur).global_position = Vector3(float(c[0]), float(c[1]), float(c[2]))
	if args.has("grandecarte"):
		var ev := InputEventAction.new()
		ev.action = "carte"
		ev.pressed = true
		Input.parse_input_event(ev)
	if args.has("tablette"):
		await get_tree().process_frame
		for n: Node in scene.get_children():
			if n is Tablette:
				(n as Tablette).ouvrir()
				(n as Tablette)._afficher_page(int(args.get("onglet", "-1")))
				if args.has("defiler"):
					await get_tree().create_timer(0.4).timeout
					for d: Node in (n as Tablette).find_children("*", "ScrollContainer", true, false):
						(d as ScrollContainer).scroll_vertical = 100000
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
				# Quelques messages fictifs d'autres directeurs, pour voir le fil.
				var maintenant := Time.get_unix_time_from_system() * 1000.0
				Compte.nom = "Moi"
				for fictif: Array in [["Chloe", "Ravi d'annoncer que notre machine à café fonctionne !"], ["David", "Fier de recruter 12 élèves ce mois-ci. #humble"], ["Moi", "Merci pour vos retours, je réfléchis à la suite."], ["Chloe", "On se retrouve au boulodrome ?"]]:
					Compte.linkedin_fil.append({"nom": fictif[0], "texte": fictif[1], "ts": maintenant - 60000.0})
				pc.afficher_linkedin()
				pc.champ.text = "Super nouvelle, bravo à toute l'équipe."
				pc._actualiser_publier()
		elif args.has("quiz"):
			(e.get("route") as RouteEcole).demander_examen()
		else:
			(e.get("route") as RouteEcole).lancer_rond_point()
	if args.has("vue-maison"):
		var m := str(args["vue-maison"]).split_floats(",")
		var parcelle: Array = DonneesMaisons.PARCELLES[int(m[0])]
		var base := Vector3(float(parcelle[0]), 0, float(parcelle[1]))
		var tourne := Basis(Vector3.UP, float(parcelle[2]))
		var oeil := MondeJeu.vers_local(base + tourne * Vector3(3.0, m[2], -m[1]))
		var cible := MondeJeu.vers_local(base + tourne * Vector3(0, 2.5, 10.0))
		var vue := Camera3D.new()
		vue.fov = 60.0
		scene.add_child(vue)
		vue.look_at_from_position(oeil, cible)
		vue.make_current()
	if args.has("objet"):
		await get_tree().process_frame
		var objets: ObjetsEnMain = scene.get("ecole").get("objets")
		match str(args["objet"]):
			"canne":
				objets.prendre_canne()
			"arme":
				objets.prendre_arme()
			var monture:
				objets.monter(monture)
	if args.has("tenus"):
		await get_tree().process_frame
		var liste_tenus: Array = []
		var tenus := str(args["tenus"]).split(",")
		for i in tenus.size():
			var pos := MondeJeu.vers_monde(Vector3(-3.0 + i * 2.0, 0.0, 12.0))
			liste_tenus.append({"nom": "Ami%d" % i, "parcelle": i, "x": pos.x, "y": pos.y, "z": pos.z,
				"r": MondeJeu.cap_vers_monde(PI - 0.6), "v": "", "o": tenus[i]})
		Compte.joueurs_recus.emit(liste_tenus)
	if args.has("vue-lac"):
		await get_tree().process_frame
		var mon_lac: LacEcole = scene.get("ecole").get("lac")
		var w := str(args["vue-lac"]).split_floats(",")
		var oeil_lac := Camera3D.new()
		oeil_lac.fov = 70.0
		scene.add_child(oeil_lac)
		oeil_lac.look_at_from_position(mon_lac.to_global(Vector3(w[0], w[1], w[2])), mon_lac.to_global(Vector3(w[3], w[4], w[5])))
		oeil_lac.make_current()
	if args.has("carnet"):
		await get_tree().process_frame
		process_mode = Node.PROCESS_MODE_ALWAYS
		scene.add_child(CarnetPeche.new())
	if args.has("prise"):
		await get_tree().process_frame
		scene.add_child(AffichagePrise.new({"id": str(args["prise"]), "kg": 12.4, "nouveau": true}))
	if args.has("vue-lieu"):
		await get_tree().process_frame
		var lieu: Node3D = (scene.get("ecole").get("quartier") as Quartier).ancres[str(args["lieu"])]
		var w := str(args["vue-lieu"]).split_floats(",")
		var oeil_lieu := Camera3D.new()
		oeil_lieu.fov = 70.0
		scene.add_child(oeil_lieu)
		oeil_lieu.look_at_from_position(lieu.to_global(Vector3(w[0], w[1], w[2])), lieu.to_global(Vector3(w[3], w[4], w[5])))
		oeil_lieu.make_current()
	if args.has("explication"):
		await get_tree().process_frame
		process_mode = Node.PROCESS_MODE_ALWAYS
		var explication := ExplicationSalon.new()
		scene.add_child(explication)
		for i in int(args["explication"]) - 1:
			explication.suivant()
	if args.has("camera"):
		var v := str(args["camera"]).split_floats(",")
		var cam := Camera3D.new()
		cam.fov = 60.0
		scene.add_child(cam)
		cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
		cam.make_current()
	for i in attente:
		await get_tree().process_frame
	if args.has("mesure"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		for i in 30:
			await get_tree().process_frame
		var debut := Time.get_ticks_usec()
		for i in 200:
			await get_tree().process_frame
		print("MESURE : %.0f images/s, %.0f appels de rendu, %.0f noeuds" % [200.0 / ((Time.get_ticks_usec() - debut) / 1e6),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		print("MESURE+ : %.0f objets en vue, %.0f milliers de sommets, %.1f ms de jeu, %.1f ms de physique, %.0f corps actifs, %.1f Mo de textures" % [
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	if args.has("compte"):
		_compter(get_tree().current_scene, "", 0, int(args["compte"]))
	var image := get_viewport().get_texture().get_image()
	var chemin := sortie if sortie.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(sortie)
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := image.save_png(chemin)
	print("Capture : ", chemin, " (", image.get_width(), "x", image.get_height(), ") ", error_string(erreur))
	get_tree().quit(0 if erreur == OK else 1)


## [--compte=3] : nombre de surfaces dessinables sous chaque nœud, jusqu'à cette profondeur (chasse aux appels de rendu).
func _compter(n: Node, chemin: String, niveau: int, maxi_niveau: int) -> void:
	for enfant: Node in n.get_children():
		var total := 0
		var pile: Array[Node] = [enfant]
		while not pile.is_empty():
			var x: Node = pile.pop_back()
			pile.append_array(x.get_children())
			var mi := x as MeshInstance3D
			if mi != null and mi.mesh != null and mi.is_visible_in_tree():
				total += mi.mesh.get_surface_count()
		if total >= 40:
			var script := enfant.get_script() as Script
			print("COMPTE %s%s%s : %d" % ["  ".repeat(niveau), enfant.name, " (%s)" % script.resource_path.get_file() if script != null else "", total])
			if niveau + 1 < maxi_niveau:
				_compter(enfant, chemin, niveau + 1, maxi_niveau)


func _lire_arguments() -> Dictionary:
	var resultat := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var morceaux := a.substr(2).split("=", true, 1)
			resultat[morceaux[0]] = morceaux[1]
		elif a.begins_with("--"):
			resultat[a.substr(2)] = "1"   # drapeau simple (--cours, --tablette…)
	return resultat


## Fait comme si on était connecté : ma parcelle, les panneaux des autres, sans serveur ni réseau.
func _simuler_monde(ma_parcelle: int) -> void:
	Compte.etat = Compte.Etat.CONNECTE
	Compte.nom = "Moi"
	Compte.parcelle = ma_parcelle
	Compte.parcelles = [
		{"p": 0, "nom": "Alice", "ecole": "paris", "en_ligne": false},
		{"p": 1, "nom": "Bob", "ecole": "rennes", "en_ligne": false},
		{"p": ma_parcelle, "nom": "Moi", "ecole": "nantes", "en_ligne": true},
		{"p": ma_parcelle + 1, "nom": "Chloe", "ecole": "quimper", "en_ligne": true},
		{"p": ma_parcelle + 2, "nom": "David", "ecole": "lyon", "en_ligne": true},
	]


## Parcelles de maison fictives : « p:modèle » (terminée) ou « p:~modèle:avancement » (chantier), propriétaires dans l'ordre
## Alice, Bob, Moi, Chloe, David…
func _simuler_maisons(texte: String) -> void:
	var noms := ["Alice", "Bob", "Moi", "Chloe", "David", "Eva", "Fred", "Gina", "Hugo", "Iris"]
	var heure := Compte.heure_serveur_s()
	var liste: Array[Dictionary] = []
	for e in texte.split(","):
		var m := e.split(":")
		var p := int(m[0])
		if m[1].begins_with("~"):
			var cible := m[1].substr(1)
			var avancement := float(m[2])
			liste.append({"p": p, "nom": noms[p], "maison": "", "cible": cible, "fin": heure + DonneesMaisons.duree_s(cible) * (1.0 - avancement)})
		else:
			liste.append({"p": p, "nom": noms[p], "maison": m[1], "cible": "", "fin": 0.0})
	Compte.maisons = liste


## Deux joueurs fictifs près de ma parcelle (l'un à pied, l'autre en voiture).
func _simuler_joueurs(ma_parcelle: int) -> void:
	# Positions données près de mon école (repère local), converties en repère du monde comme le ferait le serveur.
	var chloe := MondeJeu.vers_monde(Vector3(8.0, 0.0, 12.0))
	var david := MondeJeu.vers_monde(Vector3(-6.0, 0.05, 14.0))
	Compte.joueurs_recus.emit([
		{"nom": "Chloe", "parcelle": ma_parcelle + 1, "x": chloe.x, "y": chloe.y, "z": chloe.z, "r": MondeJeu.cap_vers_monde(2.6), "v": ""},
		{"nom": "David", "parcelle": ma_parcelle + 2, "x": david.x, "y": david.y, "z": david.z, "r": MondeJeu.cap_vers_monde(PI * 0.5), "v": "tacot"},
	])