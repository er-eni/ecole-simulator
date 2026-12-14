extends Node3D
## École en 3D (la même scène sert à toutes les villes). Elle OBSERVE le ModeleEcole (signaux) pour tout afficher, et lui
## transmet les actions du joueur. Les 6 tâches manuelles :
## A accueil (comptoir) · B matériel (camion, cartons, installation) · C cours (tableau)
## D pannes (mini-QTE) · E ménage (déchets) · F téléphone (mini-jeu de démarchage).

## L'animation « sit » place les hanches à hauteur de l'origine : on surélève jusqu'à l'assise.
const HAUTEUR_ASSIS := 0.48
const DUREE_CAMION_S := 2.6
## Allée de livraison : virage puis trajet entre la route et la palette.
const DUREE_MANOEUVRE_S := 0.35
const DUREE_ALLEE_S := 1.4

## Joueur (renseigné par la scène de jeu) : sert au port des cartons et aux mini-jeux.
var joueur: Joueur
var modele: ModeleEcole

var _postes: Array[Dictionary] = []
var _tableaux: Array[Dictionary] = []
var _file: Array[Personnage] = []
var _eleves: Dictionary = {}          # id élève -> Personnage
var _dechets: Dictionary = {}         # emplacement -> Node3D
var _cartons_sol: Array[Node3D] = []
## Cartons déjà montés par l'agent avant que le camion ne les dépose.
var _cartons_a_ignorer: int = 0
var _carton_porte: Node3D
var _camion: Node3D
var _livraisons_a_jouer: int = 0
var _camion_occupe: bool = false
var _secretaire: Personnage
var _profs: Array[Personnage] = []
var _manifestation: Node3D
var _minuteur_prof: float = 0.0
var route: RouteEcole
## Le quartier d'en face.
var quartier: Quartier
var passants: Passants
var porte_armes: PorteArmes
var porte_canne: PorteCanne
var objets: ObjetsEnMain
## Le lac derrière l'école, une fois débloqué.
var lac: LacEcole
var _agent: Personnage
var _zone_agent: Interactif
var _manif_eleves: Node3D
var _equipements: Dictionary = {}     # "cafe"/"imprimante" -> {visuel, fumee, zone}
var _telephone: Dictionary = {}
var _pauses: Dictionary = {}          # "clope"/"cafe" -> {racine, zone}
var _dore: Personnage
var _bulle_pc: Label3D
var _barrieres: Dictionary = {}       # salle -> Node3D
var _lumieres_salles: Array = []
var _mini_jeu: MiniJeu
var _minuteur_xp: float = 0.0

var _mat_ecran: StandardMaterial3D
var _mat_ecran_cours: StandardMaterial3D
var _mat_ecran_panne: StandardMaterial3D
var _mat_ecran_eteint: StandardMaterial3D
var _mat_fantome: StandardMaterial3D


func _ready() -> void:
	add_to_group("ecole_active")
	modele = EtatJeu.ecole()
	_creer_materiaux()
	_lumieres_salles = BatimentNantes.construire(self, modele.id)
	var apparition := Marker3D.new()
	apparition.name = "PointApparition"
	apparition.position = Vector3(2.8, 0.05, PlanNantes.HZ + 6.8)
	apparition.rotation.y = deg_to_rad(15.0)
	add_child(apparition)

	_construire_postes()
	_construire_tableaux()
	_construire_accueil()
	_construire_equipements()
	if PlanNantes.AVEC_BUREAU:
		_construire_telephone()
		_construire_ordinateur()
	_construire_barrieres()
	_construire_camion()
	_construire_pauses()
	route = RouteEcole.new()
	route.joueur = joueur
	route.ville = modele.id
	add_child(route)
	passants = Passants.new()
	passants.route = route
	add_child(passants)
	porte_armes = PorteArmes.new()
	porte_armes.joueur = joueur
	porte_armes.passants = passants
	add_child(porte_armes)
	porte_canne = PorteCanne.new()
	porte_canne.joueur = joueur
	add_child(porte_canne)
	objets = ObjetsEnMain.new()
	objets.joueur = joueur
	objets.porte_armes = porte_armes
	objets.porte_canne = porte_canne
	add_child(objets)
	_actualiser_lac()
	var limites := Limites.new()
	limites.joueur = joueur
	limites.route = route
	add_child(limites)
	if DonneesQuartier.ouvert(modele.id):
		quartier = Quartier.new()
		quartier.ecole = self
		quartier.joueur = joueur
		Quartier.poser(quartier)
		add_child(quartier)
	_synchroniser_etat_initial()
	_connecter_modele()


## D'où arrive le camion de livraison sur la route (plus près en ligne : la route est un cercle).
func _x_camion() -> float:
	return -28.0 if MondeJeu.en_ligne else -45.0


func _creer_materiaux() -> void:
	_mat_ecran = Construction.materiau(Palette.ECRAN, 0.4, 1.2)
	_mat_ecran_cours = Construction.materiau(Palette.ARGENT, 0.4, 2.4)
	_mat_ecran_panne = Construction.materiau(Palette.DANGER, 0.4, 2.2)
	_mat_ecran_eteint = Construction.materiau(Palette.FOND_SOMBRE, 0.3, 0.0)
	_mat_fantome = StandardMaterial3D.new()
	_mat_fantome.albedo_color = Color(Palette.ACCENT_2, 0.35)
	_mat_fantome.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_fantome.emission_enabled = true
	_mat_fantome.emission = Palette.ACCENT_2
	_mat_fantome.emission_energy_multiplier = 1.4
	_mat_fantome.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _connecter_modele() -> void:
	modele.prospect_arrive.connect(_sur_prospect_arrive)
	modele.prospect_parti.connect(_sur_prospect_parti)
	modele.eleve_inscrit.connect(_sur_eleve_inscrit)
	modele.eleve_diplome.connect(_sur_eleve_diplome)
	modele.livraison_arrivee.connect(_sur_livraison_arrivee)
	modele.poste_installe.connect(_sur_poste_installe)
	modele.salle_debloquee.connect(_sur_salle_debloquee)
	modele.session_change.connect(_sur_session_change)
	modele.panne_apparue.connect(_sur_panne.bind(true))
	modele.panne_reparee.connect(_sur_panne.bind(false))
	modele.dechet_apparu.connect(_sur_dechet_apparu)
	modele.dechet_ramasse.connect(_sur_dechet_ramasse)
	modele.contrat_signe.connect(_sur_contrat_signe)
	modele.employe_embauche.connect(_sur_employe_embauche)
	modele.evenements.evenement.connect(_sur_evenement)
	modele.employe_agit.connect(_sur_employe_agit)
	modele.confort_achete.connect(_sur_confort_achete)
	modele.cours_ameliore.connect(_sur_cours_ameliore)
	modele.prof_embauche.connect(_creer_prof.bind(true))
	modele.greve_change.connect(_sur_greve)
	modele.greve_eleves_change.connect(_sur_greve_eleves)
	modele.agent_change.connect(_sur_agent_change)
	modele.agent_tache.connect(_sur_agent_tache)
	modele.agent_sommeil.connect(_sur_agent_sommeil)
	modele.dore_change.connect(_sur_dore)
	if modele.dore_restant > 0.0:
		_sur_dore(true)


## Recrée l'état visuel d'une partie chargée (sans animations).
func _synchroniser_etat_initial() -> void:
	for p in modele.nb_postes_total():
		_definir_poste_present(p, modele.postes_installes[p])
	for s in modele.nb_salles():
		_appliquer_salle_ouverte(s, modele.salles_debloquees[s], false)
		_sur_session_change(s, modele.session_active(s))
	for i in modele.file_prospects.size():
		var pr := _creer_prospect(PlanNantes.position_file(i))
		pr.orienter_vers(PlanNantes.COMPTOIR)
	for cle: int in modele.eleves:
		var poste := int(modele.eleves[cle]["poste"])
		var e := Personnage.creer(self, PlanNantes.chaise(poste))
		_asseoir(e, poste)
		_eleves[cle] = e
	for cible: String in modele.pannes:
		_sur_panne(cible, true)
	for emplacement: int in modele.dechets:
		_creer_dechet(emplacement, false)
	for i in modele.cartons:
		_creer_carton_sol(false)
	if modele.a_employe("secretaire"):
		_creer_secretaire(false)
	for c in modele.confort:
		DecorAmeliorations.confort(self, c)
	_poser_decor_salles()
	EtatJeu.perso.change.connect(_poser_decor_salles)
	for s in modele.profs:
		_creer_prof(s, false)
	if modele.greve:
		_sur_greve(true)
	if modele.greve_eleves:
		_sur_greve_eleves(true)
	if modele.agent_niveau > 0:
		_creer_agent(false)
		if modele.agent_endormi:
			_endormir_agent(true)


# =====================================================================
# Construction des éléments interactifs
# =====================================================================

func _construire_postes() -> void:
	var hauteur_bureau := Modeles.taille_meuble("desk").y
	for p in modele.nb_postes_total():
		var pos_bureau := PlanNantes.bureau(p)
		var racine := Node3D.new()
		racine.name = "Poste%d" % p
		racine.position = pos_bureau
		racine.rotation.y = PlanNantes.angle_poste(p)
		add_child(racine)
		var visuel := Node3D.new()
		racine.add_child(visuel)
		Modeles.meuble(visuel, "desk", Vector3.ZERO)
		Modeles.meuble(visuel, "chairDesk", Vector3(0, 0, PlanNantes.RECUL_CHAISE), 180.0)
		Modeles.meuble(visuel, "computerKeyboard", Vector3(0, hauteur_bureau, 0.12))
		# Écran (face à l'élève, côté +Z)
		var y := hauteur_bureau
		Construction.boite(visuel, Vector3(0.66, 0.42, 0.05), Vector3(0, y + 0.33, -0.15), Palette.METAL)
		var ecran := Construction.boite(visuel, Vector3(0.6, 0.36, 0.01), Vector3(0, y + 0.33, -0.12), Palette.ECRAN)
		ecran.material_override = _mat_ecran_eteint
		Construction.boite(visuel, Vector3(0.06, 0.14, 0.06), Vector3(0, y + 0.07, -0.15), Palette.METAL)
		Construction.boite(visuel, Vector3(0.3, 0.02, 0.2), Vector3(0, y + 0.01, -0.15), Palette.METAL)
		var corps := Construction.collision_boite(racine, Vector3(1.5, 0.8, 0.8), Vector3(0, 0.4, 0))
		var fumee := _creer_fumee(racine, Vector3(0, y + 0.6, -0.15))
		var zone := Construction.zone_interaction(racine, Vector3(1.5, 1.3, 0.9), Vector3(0, 0.65, 0),
			Textes.t("action.reparer_pc"), 0.0, visuel)
		zone.actif = false
		zone.interaction_terminee.connect(_ouvrir_reparation.bind("poste_%d" % p))

		# Emplacement « fantôme » lumineux (visible quand le joueur porte un carton)
		var fantome := Node3D.new()
		fantome.position = pos_bureau
		fantome.rotation.y = PlanNantes.angle_poste(p)
		add_child(fantome)
		var bloc := Construction.boite(fantome, Vector3(1.46, 0.76, 0.78), Vector3(0, 0.38, 0), Color.WHITE)
		bloc.material_override = _mat_fantome
		var siege := Construction.boite(fantome, Vector3(0.5, 0.5, 0.5), Vector3(0, 0.25, PlanNantes.RECUL_CHAISE), Color.WHITE)
		siege.material_override = _mat_fantome
		var zone_install := Construction.zone_interaction(fantome, Vector3(1.5, 1.0, 1.6), Vector3(0, 0.5, 0.35),
			Textes.t("action.installer_poste"), Equilibrage.INSTALLATION_DUREE_S, fantome)
		zone_install.interaction_terminee.connect(_sur_installation.bind(p))
		fantome.visible = false
		zone_install.actif = false
		_postes.append({"racine": racine, "visuel": visuel, "ecran": ecran, "fumee": fumee, "zone": zone,
			"corps": corps, "fantome": fantome, "zone_install": zone_install})


## Affiche ou retire un poste, collision comprise (masquer un nœud ne désactive pas sa physique).
func _definir_poste_present(poste: int, present: bool) -> void:
	(_postes[poste]["racine"] as Node3D).visible = present
	(_postes[poste]["corps"] as StaticBody3D).collision_layer = Construction.COUCHE_MONDE if present else 0


func _construire_tableaux() -> void:
	for s in modele.nb_salles():
		var tableau := Node3D.new()
		tableau.position = PlanNantes.dans_salle(s, 0.0, -PlanNantes.PROFONDEUR_SALLE * 0.5 + PlanNantes.EPAISSEUR * 0.5 + 0.04, 1.65)
		tableau.rotation.y = PlanNantes.angle_salle(s)
		add_child(tableau)
		var visuel := Node3D.new()
		tableau.add_child(visuel)
		Construction.boite(visuel, Vector3(3.4, 2.0, 0.05), Vector3.ZERO, Palette.METAL)
		Construction.boite(visuel, Vector3(3.2, 1.8, 0.03), Vector3(0, 0, 0.02), Color.WHITE)
		var gribouillis := Node3D.new()
		visuel.add_child(gribouillis)
		Construction.boite(gribouillis, Vector3(1.2, 0.06, 0.01), Vector3(-0.8, 0.45, 0.04), Palette.ELEVE)
		Construction.boite(gribouillis, Vector3(1.8, 0.06, 0.01), Vector3(-0.5, 0.2, 0.04), Palette.DANGER)
		Construction.boite(gribouillis, Vector3(0.9, 0.06, 0.01), Vector3(-0.95, -0.05, 0.04), Palette.ACCENT_2)
		Construction.boite(visuel, Vector3(3.0, 0.06, 0.12), Vector3(0, -0.97, 0.06), Palette.METAL)
		# Fiche de cours projetée pendant les cours : un titre et trois lignes de texte
		var diapo := Node3D.new()
		diapo.position = Vector3(0, 0, 0.045)
		diapo.visible = false
		visuel.add_child(diapo)
		var diapo_titre := _etiquette_fiche(Vector3(0, 0.66, 0), 60, Color(0.1, 0.25, 0.55))
		diapo.add_child(diapo_titre)
		var diapo_texte := _etiquette_fiche(Vector3(0, -0.14, 0), 40, Color(0.12, 0.12, 0.16))
		diapo.add_child(diapo_texte)
		var texte := Label3D.new()
		texte.font = StyleJeu.police_noire
		texte.font_size = 56
		texte.outline_size = 16
		texte.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
		texte.pixel_size = 0.004
		texte.position = Vector3(0, 1.17, 0.08)
		visuel.add_child(texte)
		var zone := Construction.zone_interaction(tableau, Vector3(3.4, 2.0, 0.6), Vector3(0, 0, 0.25),
			Textes.t("action.lancer_cours"), Equilibrage.SESSION_LANCEMENT_S, visuel)
		zone.verificateur = _verifier_cours.bind(s)
		zone.interaction_terminee.connect(_sur_lancer_cours.bind(s))
		_tableaux.append({"racine": tableau, "visuel": visuel, "gribouillis": gribouillis, "diapo": diapo,
			"diapo_titre": diapo_titre, "diapo_texte": diapo_texte, "texte": texte, "zone": zone, "etape": 0, "minuteur": 0.0})


## Le lac apparaît derrière l'école dès qu'il est débloqué (boost de renaissance).
func _actualiser_lac() -> void:
	if lac != null or not EtatJeu.renaissance.lac_debloque():
		return
	lac = LacEcole.construire(self, PlanNantes.SALLES.size())
	lac.ouvrir_cabane()


func _construire_accueil() -> void:
	var comptoir := Node3D.new()
	comptoir.name = "Comptoir"
	comptoir.position = PlanNantes.COMPTOIR
	add_child(comptoir)
	var visuel := Node3D.new()
	comptoir.add_child(visuel)
	Construction.boite(visuel, Vector3(2.8, 1.05, 0.7), Vector3(0, 0.525, 0), Palette.BOIS)
	Construction.boite(visuel, Vector3(3.0, 0.07, 0.85), Vector3(0, 1.085, 0), Palette.BOIS_CLAIR)
	Construction.boite(visuel, Vector3(2.82, 0.18, 0.02), Vector3(0, 0.8, 0.36), Palette.ACCENT_2)
	Construction.boite(visuel, Vector3(0.5, 0.32, 0.04), Vector3(0.8, 1.32, -0.15), Palette.METAL)
	var ecran := Construction.boite(visuel, Vector3(0.45, 0.27, 0.01), Vector3(0.8, 1.32, -0.175), Palette.ECRAN)
	ecran.material_override = _mat_ecran
	ecran.rotation_degrees.y = 180.0
	Modeles.meuble(visuel, "plantSmall2", Vector3(-1.1, 1.12, 0.1))
	Construction.collision_boite(comptoir, Vector3(3.0, 1.1, 0.85), Vector3(0, 0.55, 0))
	var zone := Construction.zone_interaction(comptoir, Vector3(3.0, 1.5, 0.85), Vector3(0, 0.75, 0),
		Textes.t("action.accueillir"), Equilibrage.ACCUEIL_DUREE_S, visuel)
	zone.verificateur = _verifier_accueil
	zone.interaction_terminee.connect(_sur_accueil)
	Modeles.meuble(self, "chairDesk", PlanNantes.SECRETAIRE + Vector3(0, 0, -0.3), 0.0)


func _construire_equipements() -> void:
	# Machine à café (sur le bar de la salle de pause)
	var cafe := Node3D.new()
	cafe.position = PlanNantes.MACHINE_CAFE + Vector3(0.1, Modeles.taille_meuble("kitchenBar").y, 0.0)
	cafe.rotation_degrees.y = -90.0
	add_child(cafe)
	var visuel_cafe := Node3D.new()
	cafe.add_child(visuel_cafe)
	Modeles.meuble(visuel_cafe, "kitchenCoffeeMachine", Vector3.ZERO, 0.0, 2.6)
	Construction.cylindre(visuel_cafe, 0.06, 0.12, Vector3(0.35, 0.06, 0.1), Color.WHITE, 0.07)
	_equipements["cafe"] = _equipement("cafe", cafe, visuel_cafe, Vector3(0.9, 0.9, 0.9), Vector3(0, 0.45, 0),
		Textes.t("action.reparer_cafe"), Vector3(0, 0.7, 0))

	# Imprimante (dans le hall)
	var imprimante := Node3D.new()
	imprimante.position = PlanNantes.IMPRIMANTE
	imprimante.rotation_degrees.y = 90.0
	add_child(imprimante)
	var visuel_imp := Node3D.new()
	imprimante.add_child(visuel_imp)
	Construction.boite(visuel_imp, Vector3(0.9, 0.7, 0.7), Vector3(0, 0.35, 0), Palette.METAL)
	Construction.boite(visuel_imp, Vector3(0.95, 0.35, 0.75), Vector3(0, 0.88, 0), Color(0.88, 0.88, 0.9))
	Construction.boite(visuel_imp, Vector3(0.55, 0.03, 0.3), Vector3(0, 0.75, 0.42), Color.WHITE)
	Construction.boite(visuel_imp, Vector3(0.12, 0.05, 0.02), Vector3(0.3, 0.95, 0.38), Palette.ARGENT, 1.5)
	Construction.collision_boite(imprimante, Vector3(0.95, 1.1, 0.75), Vector3(0, 0.55, 0))
	_equipements["imprimante"] = _equipement("imprimante", imprimante, visuel_imp, Vector3(1.0, 1.2, 0.9), Vector3(0, 0.6, 0),
		Textes.t("action.reparer_imprimante"), Vector3(0, 1.1, 0))


func _equipement(cible: String, racine: Node3D, visuel: Node3D, taille: Vector3, centre: Vector3,
		texte: String, point_fumee: Vector3) -> Dictionary:
	var zone := Construction.zone_interaction(racine, taille, centre, texte, 0.0, visuel)
	zone.actif = false
	var fumee := _creer_fumee(racine, point_fumee)
	zone.interaction_terminee.connect(_ouvrir_reparation.bind(cible))
	return {"racine": racine, "visuel": visuel, "zone": zone, "fumee": fumee}


## Ordinateur du directeur (à partir de la 2e ville) : on y publie des posts LinkedIn.
func _construire_ordinateur() -> void:
	var base := PlanNantes.ORDINATEUR_BUREAU
	var haut := Modeles.taille_meuble("desk").y
	var visuel := Node3D.new()
	visuel.position = base
	add_child(visuel)
	Modeles.meuble(visuel, "desk", Vector3.ZERO, 0.0)
	Construction.boite(visuel, Vector3(0.9, 0.55, 0.06), Vector3(0, haut + 0.45, 0.15), Palette.FOND_SOMBRE)
	Construction.boite(visuel, Vector3(0.82, 0.47, 0.02), Vector3(0, haut + 0.45, 0.11), Color(0.0, 0.55, 0.85), 0.8)
	Construction.boite(visuel, Vector3(0.1, 0.18, 0.06), Vector3(0, haut + 0.09, 0.17), Palette.METAL)
	Construction.boite(visuel, Vector3(0.55, 0.03, 0.2), Vector3(0, haut + 0.02, -0.18), Palette.METAL)
	Construction.collision_boite(self, Vector3(1.5, 1.4, 0.8), base + Vector3(0, 0.7, 0))
	var zone := Construction.zone_interaction(self, Vector3(1.6, 1.0, 1.0), base + Vector3(0, haut + 0.4, -0.1),
		Textes.t("action.ordinateur"), 0.0, visuel)
	zone.interaction_terminee.connect(_ouvrir_ordinateur)
	_bulle_pc = Label3D.new()
	_bulle_pc.text = Textes.t("pc.bulle")
	_bulle_pc.font = StyleJeu.police_noire
	_bulle_pc.font_size = 56
	_bulle_pc.outline_size = 14
	_bulle_pc.modulate = Color(0.3, 0.7, 1.0)
	_bulle_pc.pixel_size = 0.005
	_bulle_pc.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bulle_pc.position = base + Vector3(0, haut + 1.1, 0)
	add_child(_bulle_pc)


func _ouvrir_ordinateur(_j: Node) -> void:
	if _mini_jeu != null or joueur == null:
		return
	var pc := OrdinateurBureau.new()
	pc.joueur = joueur
	pc.modele = modele
	_mini_jeu = pc
	pc.tree_exited.connect(func() -> void:
		if _mini_jeu == pc:
			_mini_jeu = null)
	add_child(pc)


## Ouvre une fenêtre de jeu (une seule à la fois). Renvoie false si une autre est déjà ouverte.
func ouvrir_mini_jeu(jeu: MiniJeu) -> bool:
	if _mini_jeu != null or joueur == null:
		jeu.free()
		return false
	jeu.joueur = joueur
	_mini_jeu = jeu
	jeu.tree_exited.connect(func() -> void:
		if _mini_jeu == jeu:
			_mini_jeu = null)
	add_child(jeu)
	return true


func _construire_telephone() -> void:
	var tel := Node3D.new()
	tel.position = PlanNantes.TELEPHONE_BUREAU + Vector3(0.3, Modeles.taille_meuble("desk").y, 0.0)
	add_child(tel)
	var visuel := Node3D.new()
	tel.add_child(visuel)
	Construction.boite(visuel, Vector3(0.32, 0.08, 0.24), Vector3(0, 0.04, 0), Palette.DANGER)
	Construction.boite(visuel, Vector3(0.36, 0.07, 0.09), Vector3(0, 0.12, -0.04), Palette.FOND_SOMBRE)
	Construction.boite(visuel, Vector3(0.18, 0.01, 0.1), Vector3(0, 0.085, 0.06), Palette.TEXTE)
	Modeles.meuble(self, "laptop", PlanNantes.TELEPHONE_BUREAU + Vector3(-0.35, Modeles.taille_meuble("desk").y, -0.1), 0.0)
	var zone := Construction.zone_interaction(tel, Vector3(0.6, 0.5, 0.6), Vector3(0, 0.15, 0),
		Textes.t("action.telephoner"), 0.0, visuel)
	zone.verificateur = _verifier_telephone
	zone.interaction_terminee.connect(_ouvrir_telephone)
	var bulle := Label3D.new()
	bulle.text = "!"
	bulle.font = StyleJeu.police_noire
	bulle.font_size = 120
	bulle.outline_size = 30
	bulle.modulate = Palette.ACCENT
	bulle.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
	bulle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bulle.pixel_size = 0.004
	bulle.position = Vector3(0, 0.75, 0)
	tel.add_child(bulle)
	var tw := bulle.create_tween().set_loops()
	tw.tween_property(bulle, "position:y", 0.95, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(bulle, "position:y", 0.75, 0.35).set_trans(Tween.TRANS_SINE)
	_telephone = {"racine": tel, "visuel": visuel, "zone": zone, "bulle": bulle, "sonnerie": 0.0}


func _construire_barrieres() -> void:
	for s in modele.nb_salles():
		if modele.prix_salle(s) <= 0.0:
			continue
		var b := Node3D.new()
		b.position = PlanNantes.dans_salle(s, PlanNantes.PORTES[s], PlanNantes.PROFONDEUR_SALLE * 0.5 + 0.25)
		b.rotation.y = PlanNantes.angle_salle(s)
		add_child(b)
		var visuel := Node3D.new()
		b.add_child(visuel)
		for cote: float in [-0.75, 0.75]:
			Construction.cylindre(visuel, 0.06, 1.1, Vector3(cote, 0.55, 0), Palette.METAL)
		for i in 6:
			Construction.boite(visuel, Vector3(0.25, 0.14, 0.05), Vector3(-0.625 + i * 0.25, 0.95, 0),
				Palette.DANGER if i % 2 == 0 else Color.WHITE)
		var panneau := Label3D.new()
		panneau.text = Textes.t("panneau.salle_fermee", {"salle": modele.nom_salle(s),
			"prix": FormatNombres.argent(modele.prix_salle(s))})
		panneau.font = StyleJeu.police_noire
		panneau.font_size = 56
		panneau.outline_size = 16
		panneau.modulate = Palette.ACCENT
		panneau.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
		panneau.pixel_size = 0.005
		panneau.position = Vector3(0, 1.55, 0.05)
		visuel.add_child(panneau)
		Construction.collision_boite(b, Vector3(1.6, 1.2, 0.2), Vector3(0, 0.6, 0))
		var zone := Construction.zone_interaction(b, Vector3(1.6, 1.8, 0.4), Vector3(0, 0.9, 0),
			Textes.t("action.ouvrir_salle", {"salle": modele.nom_salle(s), "prix": FormatNombres.argent(modele.prix_salle(s))}),
			Equilibrage.DEBLOCAGE_SALLE_DUREE_S, visuel)
		zone.verificateur = _verifier_ouverture.bind(s)
		zone.interaction_terminee.connect(func(_j: Node) -> void: modele.debloquer_salle(s))
		_barrieres[s] = b


func _construire_camion() -> void:
	_camion = Modeles.vehicule(self, "delivery", Vector3(_x_camion(), 0, PlanNantes.ROUTE_Z), 90.0)
	_camion.visible = false


func _creer_fumee(parent: Node3D, position_locale: Vector3) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.position = position_locale
	f.amount = 14
	f.lifetime = 1.4
	f.emitting = false
	var m := SphereMesh.new()
	m.radius = 0.09
	m.height = 0.18
	m.radial_segments = 8
	m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.35, 0.38, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	f.mesh = m
	f.direction = Vector3.UP
	f.spread = 20.0
	f.gravity = Vector3(0, 0.6, 0)
	f.initial_velocity_min = 0.3
	f.initial_velocity_max = 0.6
	f.scale_amount_min = 0.8
	f.scale_amount_max = 2.0
	var courbe := Curve.new()
	courbe.add_point(Vector2(0, 0.4))
	courbe.add_point(Vector2(0.5, 1.0))
	courbe.add_point(Vector2(1, 0.0))
	f.scale_amount_curve = courbe
	parent.add_child(f)
	return f


# =====================================================================
# Boucle : affichages qui suivent le modèle en continu
# =====================================================================

func _process(delta: float) -> void:
	_actualiser_lac()
	# Barres d'XP des élèves (absents de la salle quand ils manifestent)
	for cle: int in _eleves:
		var eleve: Personnage = _eleves[cle]
		eleve.visible = not modele.greve_eleves
		eleve.definir_progression(modele.progression_eleve(cle))
	# Tableaux : diapos qui défilent et compte à rebours des cours
	for s in _tableaux.size():
		if modele.session_active(s):
			_tableaux[s]["minuteur"] = float(_tableaux[s]["minuteur"]) - delta
			if float(_tableaux[s]["minuteur"]) <= 0.0:
				_diapo_suivante(s)
		var t: Label3D = _tableaux[s]["texte"]
		t.text = Textes.t("panneau.cours", {"secondes": ceili(modele.sessions[s])}) if modele.session_active(s) else ""
	# « +XP » qui jaillit au-dessus d'un élève en cours
	_minuteur_xp -= delta
	if _minuteur_xp <= 0.0:
		_minuteur_xp = 0.7
		_bulle_xp_aleatoire()
	# Les profs gesticulent pendant leurs cours
	_minuteur_prof -= delta
	if _minuteur_prof <= 0.0:
		_minuteur_prof = 2.5
		for s in _profs.size():
			if modele.session_active(s):
				_profs[s].geste("interact-right")
	_actualiser_pauses()
	# Téléphone qui sonne quand un démarchage est possible
	var pret := modele.telephone_pret()
	if not _telephone.is_empty():
		(_telephone["bulle"] as Label3D).visible = pret
	if _bulle_pc != null:
		_bulle_pc.visible = modele.recharge_linkedin <= 0.0
	if pret:
		_telephone["sonnerie"] = float(_telephone["sonnerie"]) - delta
		if float(_telephone["sonnerie"]) <= 0.0:
			_telephone["sonnerie"] = 1.2
			Effets.rebond(_telephone["visuel"], 0.3)
	# Emplacements lumineux pendant le port d'un carton
	var porte := _carton_porte != null
	var pulsation := 0.25 + 0.15 * sin(Time.get_ticks_msec() * 0.006)
	_mat_fantome.albedo_color.a = pulsation
	for p in _postes.size():
		var montrer := porte and modele.emplacement_installable(p)
		(_postes[p]["fantome"] as Node3D).visible = montrer
		(_postes[p]["zone_install"] as Interactif).actif = montrer


func _bulle_xp_aleatoire() -> void:
	var candidats: Array[int] = []
	for cle: int in _eleves:
		var poste := int(modele.eleves[cle]["poste"]) if modele.eleves.has(cle) else -1
		if poste >= 0 and modele.session_active(modele.salle_du_poste(poste)) and not modele.poste_en_panne(poste) \
				and not (_eleves[cle] as Personnage).en_marche():
			candidats.append(cle)
	if candidats.is_empty():
		return
	var e: Personnage = _eleves[candidats.pick_random()]
	Effets.nombre_flottant(self, e.global_position + Vector3(0, 1.5, 0), Textes.t("flottant.xp"), Palette.ELEVE, 44)


## Le joueur porte-t-il un carton ? (utilisé par le HUD)
func porte_carton() -> bool:
	return _carton_porte != null


# =====================================================================
# Tâche A : prospects et accueil
# =====================================================================

func _creer_prospect(position_depart: Vector3) -> Personnage:
	var pr := Personnage.creer(self, position_depart)
	pr.afficher_bulle("?", Palette.ACCENT)
	pr.point_de_regard = PlanNantes.COMPTOIR + Vector3(0, 0, -1.0)
	_file.append(pr)
	return pr


func _sur_prospect_arrive() -> void:
	var rang := _file.size()
	var pr := _creer_prospect(PlanNantes.RUE + Vector3(randf_range(-1.5, 1.5), 0, 0))
	pr.aller([PlanNantes.ENTREE, PlanNantes.position_file(rang)])


func _sur_prospect_parti(index: int) -> void:
	if index < 0 or index >= _file.size():
		return
	var pr: Personnage = _file.pop_at(index)
	pr.afficher_bulle("…", Palette.DANGER)
	pr.point_de_regard = null
	Effets.nombre_flottant(self, pr.global_position + Vector3(0, 2.0, 0), Textes.t("flottant.parti"), Palette.DANGER, 48)
	_partir(pr, PlanNantes.chemin_depart_file(pr.global_position))
	_replacer_file()


func _replacer_file() -> void:
	for i in _file.size():
		var pr := _file[i]
		var cible := PlanNantes.position_file(i)
		if pr.global_position.distance_to(cible) <= 0.1:
			continue
		# Ceux qui sont encore dehors repassent par la porte.
		if pr.global_position.z > PlanNantes.ENTREE.z - 0.1:
			pr.aller([PlanNantes.ENTREE, cible])
		else:
			pr.aller([cible])


func _verifier_accueil() -> String:
	if modele.file_prospects.is_empty():
		return Textes.t("bloque.aucun_prospect")
	if modele.poste_libre() < 0:
		return Textes.t("bloque.places_pleines", {"touche": Parametres.nom_touche("tablette")})
	return ""


func _sur_accueil(_j: Node) -> void:
	if modele.accueillir() == "ok":
		_action_reussie()


func _sur_eleve_inscrit(id_eleve: int, poste: int) -> void:
	var e: Personnage
	if not _file.is_empty():
		e = _file.pop_front()
	else:
		e = Personnage.creer(self, PlanNantes.position_file(0))
	e.masquer_bulle()
	e.point_de_regard = null
	var point := PlanNantes.COMPTOIR + Vector3(0, 1.6, 0.4)
	Effets.nombre_flottant(self, point, Textes.t("flottant.eleve"), Palette.ELEVE)
	Effets.eclats(self, point, Palette.ELEVE)
	e.geste("emote-yes")
	_eleves[id_eleve] = e
	var salle := modele.salle_du_poste(poste)
	e.aller(PlanNantes.chemin_vers_poste(poste, salle))
	e.arrive.connect(func() -> void:
		if _eleves.get(id_eleve) == e:
			_asseoir(e, poste), CONNECT_ONE_SHOT)
	_replacer_file()


func _asseoir(e: Personnage, poste: int) -> void:
	e.position = PlanNantes.chaise(poste) + Vector3(0, HAUTEUR_ASSIS, 0)   # repère de l'école (elle peut être tournée)
	e.rotation.y = PI + PlanNantes.angle_poste(poste)   # face au tableau
	e.animation_repos = "sit"
	e.jouer("sit")
	e.afficher_barre(true, 1.5)
	Effets.rebond(e, 0.15)
	_actualiser_ecran(poste)


func _partir(pr: Personnage, chemin: Array[Vector3]) -> void:
	pr.aller(chemin)
	pr.arrive.connect(pr.queue_free, CONNECT_ONE_SHOT)


func _creer_secretaire(animer: bool) -> void:
	_secretaire = Personnage.creer(self, PlanNantes.SECRETAIRE, "character-female-b", self)
	_secretaire.rotation.y = 0.0
	if animer:
		Effets.apparition(_secretaire)
		Effets.eclats(self, PlanNantes.SECRETAIRE + Vector3(0, 1.5, 0), Palette.ACCENT, 30)


func _sur_employe_embauche(type: String) -> void:
	if type == "secretaire":
		_creer_secretaire(true)


func _sur_employe_agit(type: String) -> void:
	if type == "secretaire" and _secretaire != null:
		_secretaire.geste("interact-right")


# =====================================================================
# Améliorations, professeurs et grève
# =====================================================================

func _sur_confort_achete(c: String) -> void:
	var decor := DecorAmeliorations.confort(self, c)
	Effets.apparition(decor)
	if joueur != null:
		var devant := joueur.global_position - joueur.global_transform.basis.z * 2.0 + Vector3(0, 1.6, 0)
		Effets.nombre_flottant(self, devant, Textes.t("confort." + c), Palette.ACCENT_2)


func _sur_cours_ameliore(_niveau: int) -> void:
	for s in _tableaux.size():
		var point: Vector3 = (_tableaux[s]["racine"] as Node3D).global_position + Vector3(0, 0.6, 0.4)
		Effets.nombre_flottant(self, point, Textes.t("flottant.amelioration"), Palette.ACCENT_2)
		Effets.eclats(self, point, Palette.ACCENT_2, 20)


func _creer_prof(salle: int, animer: bool) -> void:
	var position_prof := PlanNantes.dans_salle(salle, -2.4, -2.3)
	var prof := Personnage.creer(self, position_prof, "character-male-d" if salle % 2 == 0 else "character-female-d", self)
	prof.rotation.y = PlanNantes.angle_salle(salle)
	prof.visible = not modele.greve
	_profs.append(prof)
	if animer:
		Effets.apparition(prof)
		Effets.eclats(self, position_prof + Vector3(0, 1.5, 0), Palette.ACCENT, 30)


## En grève, les profs quittent les salles et manifestent devant l'école.
func _sur_greve(en_greve: bool) -> void:
	for prof in _profs:
		prof.visible = not en_greve
	if en_greve and _manifestation == null:
		_manifestation = DecorAmeliorations.manifestation(self)
	elif not en_greve and _manifestation != null:
		_manifestation.queue_free()
		_manifestation = null


func _sur_greve_eleves(en_greve: bool) -> void:
	if en_greve and _manif_eleves == null:
		_manif_eleves = DecorAmeliorations.manifestation_etudiants(self)
	elif not en_greve and _manif_eleves != null:
		_manif_eleves.queue_free()
		_manif_eleves = null


# =====================================================================
# Agent d'entretien
# =====================================================================

## Place de l'agent et canapé de la salle de pause, mesurés depuis le fond de l'accueil.
const POSTE_AGENT := Vector3(6.4, 0.0, 2.2)
const CANAPE_AGENT := Vector3(7.2, 0.0, 6.9)


func _poste_agent() -> Vector3:
	return POSTE_AGENT + Vector3(0, 0, PlanNantes.HZ)


func _canape_agent() -> Vector3:
	return CANAPE_AGENT + Vector3(0, 0, PlanNantes.HZ)


func _creer_agent(animer: bool) -> void:
	_agent = Personnage.creer(self, _poste_agent(), LookAgent.MODELE, self)
	LookAgent.appliquer(_agent)
	_zone_agent = Construction.zone_interaction(_agent, Vector3(1.1, 1.6, 1.1), Vector3(0, 0.6, 0),
		Textes.t("action.reveiller"), 1.0, _agent.modele)
	_zone_agent.actif = false
	_zone_agent.interaction_terminee.connect(func(_j: Node) -> void:
		if modele.reveiller_agent():
			_action_reussie())
	if animer:
		Effets.apparition(_agent)
		Effets.eclats(self, _poste_agent() + Vector3(0, 1.5, 0), Palette.ACCENT, 30)


func _sur_agent_change() -> void:
	if _agent == null:
		_creer_agent(true)


## L'agent marche jusqu'à la panne ou au déchet, à une vitesse qui le fait arriver à temps.
func _sur_agent_tache(cible: String) -> void:
	if _agent == null:
		return
	var parties := cible.split(":")
	if parties[0] == "carton":
		_agent_va_installer(int(parties[1]))
		return
	var destination := _poste_agent()
	if parties[0] == "dechet" and _dechets.has(int(parties[1])):
		destination = (_dechets[int(parties[1])] as Node3D).global_position + Vector3(0.45, 0, 0.1)
	elif parties[1].begins_with("poste_"):
		var poste := int(parties[1].trim_prefix("poste_"))
		destination = PlanNantes.pres_du_poste(poste)
	elif parties[1] == "cafe":
		destination = PlanNantes.MACHINE_CAFE + Vector3(-1.0, 0, 0)
	elif parties[1] == "imprimante":
		destination = PlanNantes.IMPRIMANTE + Vector3(0.9, 0, 0)
	_aller_agent(destination, Equilibrage.AGENT_DUREES_TACHE_S[modele.agent_niveau - 1] * 0.75)
	_agent.arrive.connect(_agent.geste.bind("interact-right"), CONNECT_ONE_SHOT)


## Il sort chercher un carton à la palette, puis le rapporte à l'emplacement.
func _agent_va_installer(poste: int) -> void:
	var seuil := Vector3(0.0, 0.0, PlanNantes.Z_FACADE - 0.8)
	var chemin := PlanNantes.chemin(_agent.global_position, seuil)
	chemin.append_array([PlanNantes.ENTREE, PlanNantes.PALETTE + Vector3(-0.8, 0, 0), PlanNantes.ENTREE, seuil])
	chemin.append_array(PlanNantes.chemin(seuil, PlanNantes.pres_du_poste(poste)))
	_suivre_agent(chemin, Equilibrage.AGENT_INSTALLATION_S * 0.9)
	_agent.arrive.connect(_agent.geste.bind("interact-right"), CONNECT_ONE_SHOT)


func _aller_agent(destination: Vector3, duree: float) -> void:
	_suivre_agent(PlanNantes.chemin(_agent.global_position, destination), duree)


func _suivre_agent(chemin: Array[Vector3], duree: float) -> void:
	for c: Dictionary in _agent.arrive.get_connections():
		_agent.arrive.disconnect(c["callable"])
	var longueur := 0.0
	var precedent := _agent.global_position
	for point in chemin:
		longueur += precedent.distance_to(point)
		precedent = point
	_agent.aller(chemin, maxf(longueur / duree, Equilibrage.PNJ_VITESSE_MARCHE))


func _sur_agent_sommeil(endormi: bool) -> void:
	if _agent == null:
		return
	if endormi:
		_endormir_agent(false)
		return
	_zone_agent.actif = false
	_agent.masquer_bulle()
	_agent.global_position.y = 0.0
	_agent.animation_repos = "idle"
	_agent.jouer("idle")
	Effets.nombre_flottant(self, _agent.global_position + Vector3(0, 2.0, 0), Textes.t("agent.reveil"), Palette.ARGENT, 56)


## Il rejoint le canapé de la salle de pause (immédiatement au chargement) et s'endort.
func _endormir_agent(immediat: bool) -> void:
	_agent.animation_repos = "idle"
	if immediat:
		_agent.global_position = _canape_agent()
		_asseoir_agent()
		return
	_aller_agent(_canape_agent(), 6.0)
	_agent.arrive.connect(_asseoir_agent, CONNECT_ONE_SHOT)


func _asseoir_agent() -> void:
	if not modele.agent_endormi:
		return
	_agent.global_position = _canape_agent() + Vector3(0, HAUTEUR_ASSIS, 0)
	_agent.rotation.y = PI
	_agent.animation_repos = "sit"
	_agent.jouer("sit")
	_agent.afficher_bulle(Textes.t("agent.dort"), Palette.ELEVE)
	_zone_agent.actif = true


# =====================================================================
# Tâche B : livraisons, cartons, installation
# =====================================================================

func _sur_livraison_arrivee() -> void:
	_livraisons_a_jouer += 1
	if not _camion_occupe:
		_jouer_livraison()


func _jouer_livraison() -> void:
	if _livraisons_a_jouer <= 0:
		_camion_occupe = false
		_camion.visible = false
		return
	_camion_occupe = true
	_livraisons_a_jouer -= 1
	_camion.visible = true
	_camion.position = Vector3(_x_camion(), 0, PlanNantes.ROUTE_Z)
	_camion.rotation_degrees.y = 90.0
	var tw := _camion.create_tween()
	tw.set_speed_scale(EtatJeu.profil.vitesse_livraison())   # abonnement Amazon Prime
	if PlanNantes.AVEC_ALLEE:
		# Il quitte la route et remonte l'allée jusqu'à la palette, puis ressort en marche arrière.
		tw.tween_property(_camion, "position:x", PlanNantes.X_ALLEE, DUREE_CAMION_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_camion, "rotation_degrees:y", 180.0, DUREE_MANOEUVRE_S)
		tw.tween_property(_camion, "position:z", PlanNantes.PALETTE.z + 1.0, DUREE_ALLEE_S).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(_deposer_carton)
		tw.tween_interval(0.7)
		tw.tween_property(_camion, "position:z", PlanNantes.ROUTE_Z, DUREE_ALLEE_S).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_camion, "rotation_degrees:y", 90.0, DUREE_MANOEUVRE_S)
	else:
		tw.tween_property(_camion, "position:x", PlanNantes.CAMION_ARRET_X, DUREE_CAMION_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(_deposer_carton)
		tw.tween_interval(0.7)
	tw.tween_property(_camion, "position:x", 45.0, DUREE_CAMION_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_jouer_livraison)


func _deposer_carton() -> void:
	Effets.rebond(_camion, 0.08)
	if _cartons_a_ignorer > 0:
		_cartons_a_ignorer -= 1
	else:
		_creer_carton_sol(true)


func _position_palette(index: int) -> Vector3:
	var colonne := index % 3
	var rangee := (index / 3) % 4
	var etage := index / 12
	return PlanNantes.PALETTE + Vector3(colonne * 0.6, 0.12 + etage * 0.6, rangee * 0.5 - 0.3)


func _creer_carton_sol(depuis_camion: bool) -> void:
	var carton := Node3D.new()
	add_child(carton)
	var cible := _position_palette(_cartons_sol.size())
	var visuel := Modeles.meuble(carton, "cardboardBoxClosed", Vector3.ZERO, randf_range(-15, 15), 2.0)
	var zone := Construction.zone_interaction(carton, Vector3(0.6, 0.6, 0.6), Vector3(0, 0.3, 0),
		Textes.t("action.prendre_carton"), 0.0, visuel)
	zone.verificateur = func() -> String: return Textes.t("bloque.mains_pleines") if _mains_pleines() else ""
	zone.interaction_terminee.connect(_prendre_carton.bind(carton))
	_cartons_sol.append(carton)
	if depuis_camion:
		var depart := _camion.position + Vector3(-1.4, 1.2, 0)
		carton.position = depart
		var tw := carton.create_tween()
		tw.tween_method(func(t: float) -> void:
			carton.position = depart.lerp(cible, t) + Vector3(0, sin(t * PI) * 1.2, 0), 0.0, 1.0, 0.55)
		tw.tween_callback(func() -> void:
			Effets.rebond(visuel, 0.3)
			Effets.eclats(self, cible + Vector3(0, 0.4, 0), Palette.BOIS_CLAIR, 10))
	else:
		carton.position = cible


## Disposition des cartons dans les bras : au centre, à gauche, à droite, puis dessus.
const PLACES_CARTONS_PORTES: Array[Vector3] = [Vector3(0, -0.07, 0), Vector3(-0.33, -0.08, 0), Vector3(0.33, -0.08, 0), Vector3(0, 0.08, -0.04)]


func _prendre_carton(_j: Node, carton: Node3D) -> void:
	if _mains_pleines() or joueur == null:
		return
	_cartons_sol.erase(carton)
	carton.queue_free()
	# Les cartons restants se tassent sur la palette
	for i in _cartons_sol.size():
		_cartons_sol[i].create_tween().tween_property(_cartons_sol[i], "position", _position_palette(i), 0.2)
	if _carton_porte == null:
		_carton_porte = Node3D.new()
		joueur.camera.add_child(_carton_porte)
		_carton_porte.position = Vector3(0.0, -0.55, -0.95)
	var rang := _carton_porte.get_child_count()
	modele.cartons_portes = rang + 1
	var seul := EtatJeu.profil.capacite_cartons() == 1
	var visuel := Modeles.meuble(_carton_porte, "cardboardBoxClosed", Vector3.ZERO if seul else PLACES_CARTONS_PORTES[rang],
		0.0, 1.9 if seul else 0.95)
	for mi: Node in visuel.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Effets.apparition(visuel, 0.25)


func _mains_pleines() -> bool:
	return _carton_porte != null and _carton_porte.get_child_count() >= EtatJeu.profil.capacite_cartons()


func _sur_installation(_j: Node, poste: int) -> void:
	if _carton_porte == null:
		return
	if modele.installer_carton(poste):
		_action_reussie()


func _sur_poste_installe(poste: int) -> void:
	if modele.installation_agent:
		if _cartons_sol.is_empty():
			_cartons_a_ignorer += 1
		else:
			var pris: Node3D = _cartons_sol.pop_back()
			pris.queue_free()
	elif _carton_porte != null:
		var dernier := _carton_porte.get_child(_carton_porte.get_child_count() - 1)
		_carton_porte.remove_child(dernier)
		dernier.queue_free()
		if _carton_porte.get_child_count() == 0:
			_carton_porte.queue_free()
			_carton_porte = null
		modele.cartons_portes = _carton_porte.get_child_count() if _carton_porte != null else 0
	var racine: Node3D = _postes[poste]["racine"]
	_definir_poste_present(poste, true)
	Effets.apparition(_postes[poste]["visuel"], 0.45)
	var point := racine.global_position + Vector3(0, 1.4, 0)
	Effets.nombre_flottant(self, point, Textes.t("flottant.poste"), Palette.ACCENT_2)
	Effets.eclats(self, point, Palette.ACCENT_2, 24)
	_actualiser_ecran(poste)


# =====================================================================
# Tâche C : cours
# =====================================================================

func _verifier_cours(salle: int) -> String:
	if not modele.salles_debloquees[salle]:
		return "-"
	if modele.greve:
		return Textes.t("bloque.greve")
	if modele.greve_eleves:
		return Textes.t("bloque.greve_eleves")
	if modele.session_active(salle):
		return Textes.t("bloque.cours_en_cours")
	if modele.eleves_dans_salle(salle) <= 0:
		return Textes.t("bloque.aucun_eleve")
	return ""


func _sur_lancer_cours(_j: Node, salle: int) -> void:
	if modele.lancer_session(salle) == "ok":
		_action_reussie()
		var point: Vector3 = (_tableaux[salle]["racine"] as Node3D).global_position + Vector3(0, 0.6, 0.4)
		Effets.eclats(self, point, Palette.ACCENT_2, 30)


func _sur_session_change(salle: int, active: bool) -> void:
	(_tableaux[salle]["gribouillis"] as Node3D).visible = not active
	(_tableaux[salle]["diapo"] as Node3D).visible = active
	if active:
		_diapo_suivante(salle)
	for p in modele.nb_postes_total():
		if modele.salle_du_poste(p) == salle:
			_actualiser_ecran(p)


## Une ligne ou un bloc de texte noir sur fond blanc, centré, pour les fiches du tableau.
func _etiquette_fiche(position_locale: Vector3, taille: int, couleur: Color) -> Label3D:
	var e := Label3D.new()
	e.font = StyleJeu.police_noire
	e.font_size = taille
	e.pixel_size = 0.0035
	e.modulate = couleur
	e.outline_size = 0
	e.width = 840.0
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.position = position_locale
	return e


## Projette la fiche suivante : chaque salle reprend son cours là où elle l'avait laissé.
func _diapo_suivante(salle: int) -> void:
	var etape := int(_tableaux[salle]["etape"])
	var fiche := DonneesCours.fiche(salle, etape)
	(_tableaux[salle]["diapo_titre"] as Label3D).text = DonneesCours.titre(fiche)
	(_tableaux[salle]["diapo_texte"] as Label3D).text = DonneesCours.texte(fiche)
	_tableaux[salle]["etape"] = etape + 1
	_tableaux[salle]["minuteur"] = Equilibrage.DIAPO_DUREE_S


func _actualiser_ecran(poste: int) -> void:
	var ecran: MeshInstance3D = _postes[poste]["ecran"]
	if modele.poste_en_panne(poste):
		ecran.material_override = _mat_ecran_panne
	elif modele.eleve_du_poste(poste) < 0:
		ecran.material_override = _mat_ecran_eteint
	elif modele.session_active(modele.salle_du_poste(poste)):
		ecran.material_override = _mat_ecran_cours
	else:
		ecran.material_override = _mat_ecran


func _sur_eleve_diplome(id_eleve: int, poste: int, prime: float) -> void:
	var e: Personnage = _eleves.get(id_eleve)
	_eleves.erase(id_eleve)
	_actualiser_ecran(poste)
	var point := PlanNantes.chaise(poste) + Vector3(0, 2.0, 0)
	Effets.nombre_flottant(self, point, Textes.t("flottant.diplome", {"montant": FormatNombres.argent(prime)}), Palette.ACCENT, 80)
	for c: Color in [Palette.ACCENT, Palette.ACCENT_2, Palette.DANGER, Palette.ELEVE]:
		Effets.eclats(self, point, c, 14)
	if e == null:
		return
	e.afficher_barre(false)
	e.animation_repos = "idle"
	e.mettre_toque()
	e.geste("emote-yes")
	var salle := modele.salle_du_poste(poste)
	var tw := e.create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func() -> void: _partir(e, PlanNantes.chemin_sortie_poste(poste, salle)))


# =====================================================================
# Tâche D : pannes et réparations
# =====================================================================

func _sur_panne(cible: String, en_panne: bool) -> void:
	var racine: Node3D
	if cible.begins_with("poste_"):
		var poste := int(cible.trim_prefix("poste_"))
		if poste < 0 or poste >= _postes.size():
			return
		(_postes[poste]["fumee"] as CPUParticles3D).emitting = en_panne
		(_postes[poste]["zone"] as Interactif).actif = en_panne
		_actualiser_ecran(poste)
		racine = _postes[poste]["racine"]
	elif _equipements.has(cible):
		(_equipements[cible]["fumee"] as CPUParticles3D).emitting = en_panne
		(_equipements[cible]["zone"] as Interactif).actif = en_panne
		racine = _equipements[cible]["racine"]
	else:
		return
	if not en_panne and is_inside_tree():
		var point := racine.global_position + Vector3(0, 1.3, 0)
		Effets.nombre_flottant(self, point, Textes.t("flottant.repare"), Palette.ARGENT)
		Effets.eclats(self, point, Palette.ARGENT, 20)


func _ouvrir_reparation(_j: Node, cible: String) -> void:
	if _mini_jeu != null or not modele.pannes.has(cible):
		return
	_mini_jeu = MiniJeuReparation.new()
	_mini_jeu.joueur = joueur
	_mini_jeu.termine.connect(func(reussi: bool) -> void:
		if reussi and modele.reparer(cible):
			_action_reussie())
	_mini_jeu.tree_exited.connect(func() -> void: _mini_jeu = null)
	add_child(_mini_jeu)


# =====================================================================
# Tâche E : ménage
# =====================================================================

func _sur_dechet_apparu(emplacement: int) -> void:
	_creer_dechet(emplacement, true)


func _creer_dechet(emplacement: int, animer: bool) -> void:
	if emplacement < 0 or emplacement >= PlanNantes.DECHETS.size() or _dechets.has(emplacement):
		return
	var d := Node3D.new()
	d.position = PlanNantes.position_dechet(emplacement) + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	d.rotation.y = randf() * TAU
	add_child(d)
	var visuel := Node3D.new()
	d.add_child(visuel)
	match randi() % 3:
		0:  # papiers froissés
			Construction.sphere(visuel, 0.1, Vector3(0, 0.08, 0), Color.WHITE)
			Construction.sphere(visuel, 0.08, Vector3(0.18, 0.07, 0.1), Color(0.95, 0.95, 0.85))
		1:  # canette renversée
			var c := Construction.cylindre(visuel, 0.06, 0.22, Vector3(0, 0.06, 0), Palette.DANGER)
			c.rotation_degrees.z = 90.0
		_:  # gobelet et miettes
			Construction.cylindre(visuel, 0.07, 0.16, Vector3(0, 0.08, 0), Color.WHITE, 0.09)
			Construction.boite(visuel, Vector3(0.2, 0.01, 0.15), Vector3(0.15, 0.005, 0.1), Palette.BOIS)
	var zone := Construction.zone_interaction(d, Vector3(0.7, 0.5, 0.7), Vector3(0, 0.2, 0),
		Textes.t("action.ramasser"), 0.0, visuel)
	zone.interaction_terminee.connect(func(_j: Node) -> void:
		if modele.ramasser(emplacement):
			_action_reussie())
	_dechets[emplacement] = d
	if animer:
		Effets.apparition(visuel)


func _sur_dechet_ramasse(emplacement: int) -> void:
	var d: Node3D = _dechets.get(emplacement)
	_dechets.erase(emplacement)
	if d == null:
		return
	var point := d.global_position + Vector3(0, 0.5, 0)
	Effets.nombre_flottant(self, point, Textes.t("flottant.propre"), Palette.ACCENT_2, 56)
	Effets.eclats(self, point, Palette.ACCENT_2, 12)
	d.queue_free()


# =====================================================================
# Tâche F : téléphone
# =====================================================================

func _verifier_telephone() -> String:
	if not modele.telephone_pret():
		return Textes.t("bloque.telephone", {"secondes": ceili(modele.recharge_telephone)})
	return ""


func _ouvrir_telephone(_j: Node) -> void:
	if _mini_jeu != null or not modele.telephone_pret():
		return
	var appel := MiniJeuTelephone.new()
	appel.modele = modele
	_mini_jeu = appel
	_mini_jeu.joueur = joueur
	_mini_jeu.termine.connect(func(reussi: bool) -> void:
		if reussi:
			if modele.signer_contrat(appel.palier) > 0.0:
				_action_reussie()
		else:
			modele.appel_rate()
			Effets.nombre_flottant(self, (_telephone["racine"] as Node3D).global_position + Vector3(0, 0.8, 0),
				Textes.t("telephone.rate"), Palette.DANGER, 44))
	_mini_jeu.tree_exited.connect(func() -> void: _mini_jeu = null)
	add_child(_mini_jeu)


func _sur_contrat_signe(prime: float) -> void:
	var point := (_telephone["racine"] as Node3D).global_position + Vector3(0, 0.8, 0)
	Effets.nombre_flottant(self, point, Textes.t("flottant.contrat", {"montant": FormatNombres.argent(prime)}), Palette.ARGENT, 72)
	Effets.eclats(self, point, Palette.ARGENT, 26)


# =====================================================================
# Salles
# =====================================================================

func _verifier_ouverture(salle: int) -> String:
	var prix := modele.prix_salle(salle)
	if not EtatJeu.portefeuille.peut_payer(prix):
		return Textes.t("bloque.argent", {"montant": FormatNombres.argent(prix - EtatJeu.argent)})
	return ""


var _inspecteur: Personnage
var _etiquettes_guides: Dictionary = {}


## Inspecteur à l'accueil pendant sa visite ; « Guide » au-dessus des élèves missionnés aux portes ouvertes.
func _sur_evenement(type: String, details: Dictionary) -> void:
	var etat := str(details.get("etat", ""))
	if type == "inspection":
		if etat == "arrivee":
			_inspecteur = Personnage.creer(self, PlanNantes.ENTREE + Vector3(2.0, 0, -2.0), "character-male-d")
			_inspecteur.rotation.y = PI
			var l := Label3D.new()
			l.text = Textes.t("evenement.inspecteur_nom")
			l.font = StyleJeu.police_noire
			l.font_size = 40
			l.pixel_size = 0.005
			l.outline_size = 12
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.position = Vector3(0, 2.2, 0)
			_inspecteur.add_child(l)
			Effets.apparition(_inspecteur)
		elif is_instance_valid(_inspecteur):
			_inspecteur.queue_free()
			_inspecteur = null
	elif type == "portes_ouvertes":
		if etat == "debut":
			for id: int in details["guides"]:
				if _eleves.has(id):
					var l := Label3D.new()
					l.text = Textes.t("evenement.guide")
					l.font = StyleJeu.police_noire
					l.font_size = 36
					l.pixel_size = 0.005
					l.outline_size = 12
					l.modulate = Palette.ACCENT
					l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					l.position = Vector3(0, 2.0, 0)
					(_eleves[id] as Node3D).add_child(l)
					_etiquettes_guides[id] = l
		else:
			for l: Node in _etiquettes_guides.values():
				if is_instance_valid(l):
					l.queue_free()
			_etiquettes_guides.clear()


## (Re)pose la décoration intérieure du thème choisi.
func _poser_decor_salles() -> void:
	var ancien := get_node_or_null("DecorSalles")
	if ancien != null:
		ancien.free()
	DecorSalles.construire(self, EtatJeu.perso.theme)


func _sur_salle_debloquee(salle: int) -> void:
	_appliquer_salle_ouverte(salle, true, true)


func _appliquer_salle_ouverte(salle: int, ouverte: bool, animer: bool) -> void:
	for n: Node3D in _lumieres_salles[salle]:
		if n is OmniLight3D:
			(n as OmniLight3D).light_energy = (Ambiance.LAMPE_ENERGIE if ouverte else Ambiance.LAMPE_ETEINTE) * Ambiance.facteur_rendu()
	if ouverte and _barrieres.has(salle):
		var b: Node3D = _barrieres[salle]
		_barrieres.erase(salle)
		if animer:
			var point := b.global_position + Vector3(0, 1.4, 0)
			Effets.nombre_flottant(self, point, Textes.t("flottant.salle_ouverte"), Palette.ACCENT, 84)
			for c: Color in [Palette.ACCENT, Palette.ACCENT_2, Palette.ARGENT]:
				Effets.eclats(self, point, c, 20)
		b.queue_free()

# =====================================================================
# Combo Rush, prospect doré, pauses
# =====================================================================

## Une action réussie par le joueur lui-même (les employés ne comptent pas).
func _action_reussie() -> void:
	var avant := EtatJeu.rush.palier()
	EtatJeu.rush.action()
	if joueur == null or EtatJeu.rush.palier() <= avant:
		return
	var devant := joueur.camera.global_position - joueur.camera.global_transform.basis.z * 2.2
	Effets.nombre_flottant(self, devant, Textes.t("hud.rush", {"facteur": int(EtatJeu.rush.multiplicateur_combo())}),
		Palette.ACCENT, 96)
	for c: Color in [Palette.ACCENT, Palette.DANGER, Palette.ARGENT]:
		Effets.eclats(self, devant, c, 16)


func _sur_dore(present: bool) -> void:
	if not present:
		if _dore != null:
			_dore.queue_free()
			_dore = null
		return
	if _dore != null:
		return
	_dore = Personnage.creer(self, PlanNantes.COMPTOIR + Vector3(2.4, 0.0, 1.8))
	_dore.orienter_vers(PlanNantes.ENTREE)
	_dore.afficher_bulle(Textes.t("dore.bulle"), Palette.ACCENT)
	var dorure := StandardMaterial3D.new()
	dorure.albedo_color = Color(1.0, 0.78, 0.15, 0.7)
	dorure.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dorure.emission_enabled = true
	dorure.emission = Color(1.0, 0.7, 0.1)
	dorure.emission_energy_multiplier = 1.2
	for mi: Node in _dore.modele.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = dorure
	var lumiere := OmniLight3D.new()
	lumiere.light_color = Color(1.0, 0.8, 0.3)
	lumiere.omni_range = 3.5
	lumiere.position = Vector3(0, 1.6, 0)
	_dore.add_child(lumiere)
	var zone := Construction.zone_interaction(_dore, Vector3(1.0, 1.7, 1.0), Vector3(0, 0.8, 0),
		Textes.t("action.dore"), 0.0, _dore.modele)
	zone.interaction_terminee.connect(_attraper_dore)
	Effets.apparition(_dore)
	Effets.eclats(self, _dore.global_position + Vector3(0, 1.5, 0), Palette.ACCENT, 30)


func _attraper_dore(_j: Node) -> void:
	if _dore == null:
		return
	var point := _dore.global_position + Vector3(0, 1.8, 0)
	var r := modele.attraper_dore()
	if r.is_empty():
		return
	_action_reussie()
	Effets.nombre_flottant(self, point, Textes.t("dore." + str(r["type"]),
		{"montant": FormatNombres.argent(float(r["montant"])), "n": int(r["n"])}), Palette.ACCENT, 100)
	for c: Color in [Palette.ACCENT, Color(1.0, 0.85, 0.3), Color.WHITE]:
		Effets.eclats(self, point, c, 30)


func _construire_pauses() -> void:
	_pauses = DecorPauses.construire(self)
	for type: String in _pauses:
		var zone: Interactif = _pauses[type]["zone"]
		zone.verificateur = _verifier_pause.bind(type)
		zone.interaction_terminee.connect(_prendre_pause.bind(type))
	_actualiser_pauses()


## Cendrier et tasse n'apparaissent qu'une fois les pauses découvertes.
func _actualiser_pauses() -> void:
	var visibles := EtatJeu.pauses.debloquees()
	for type: String in _pauses:
		(_pauses[type]["racine"] as Node3D).visible = visibles
		(_pauses[type]["zone"] as Interactif).actif = visibles


func _verifier_pause(type: String) -> String:
	if type == "cafe" and modele.pannes.has("cafe"):
		return Textes.t("bloque.cafe_panne")
	var attente := EtatJeu.pauses.recharge(type)
	return Textes.t("bloque." + type, {"secondes": ceili(attente)}) if attente > 0.0 else ""


func _prendre_pause(_j: Node, type: String) -> void:
	if _verifier_pause(type) != "" or not EtatJeu.pauses.prendre(type):
		return
	var point := (_pauses[type]["racine"] as Node3D).global_position + Vector3(0, 0.5, 0)
	Effets.nombre_flottant(self, point, Textes.t("flottant." + type), Palette.ACCENT_2, 56)
	Effets.eclats(self, point, Color(0.85, 0.85, 0.9) if type == "clope" else Palette.BOIS, 18)
