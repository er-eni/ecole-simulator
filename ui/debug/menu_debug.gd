class_name MenuDebug
extends CanvasLayer
## Menu de débogage (F1), uniquement dans les builds debug (OS.is_debug_build()).
## Ajout d'argent/élèves, accélération du temps, sauvegarde forcée.

var _panneau: PanelContainer
var _lbl_vitesse: Label


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	var racine := Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.theme = StyleJeu.theme
	add_child(racine)
	_panneau = PanelContainer.new()
	_panneau.position = Vector2(28, 296)
	racine.add_child(_panneau)
	var colonnes := HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 24)
	_panneau.add_child(colonnes)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	colonnes.add_child(vb)
	vb.add_child(StyleJeu.label(Textes.t("debug.titre"), 28, Palette.DANGER, true))
	var hb_argent := HBoxContainer.new()
	vb.add_child(hb_argent)
	for montant: float in [100.0, 1_000.0, 100_000.0]:
		_bouton(hb_argent, Textes.t("debug.ajouter_argent", {"montant": FormatNombres.argent_compact(montant)}),
			func() -> void: EtatJeu.ajouter_argent(montant))
	_bouton(vb, Textes.t("debug.prospect"), func() -> void: DebugEcole.ajouter_prospect(EtatJeu.ecole()))
	_bouton(vb, Textes.t("debug.panne"), func() -> void: DebugEcole.provoquer_panne(EtatJeu.ecole()))
	_bouton(vb, Textes.t("debug.dechet"), func() -> void: DebugEcole.provoquer_dechet(EtatJeu.ecole()))
	_bouton(vb, Textes.t("debug.diplome"), func() -> void: DebugEcole.diplomer_tous(EtatJeu.ecole()))
	var hb := HBoxContainer.new()
	vb.add_child(hb)
	for facteur: float in [1.0, 5.0, 20.0]:
		_bouton(hb, "x%d" % int(facteur), func() -> void: _vitesse(facteur))
	_lbl_vitesse = StyleJeu.label("", 22, Palette.TEXTE_DOUX)
	vb.add_child(_lbl_vitesse)
	_bouton(vb, Textes.t("debug.sauver"), func() -> void: Sauvegarde.sauvegarder())
	_vitesse(1.0)

	var v3 := VBoxContainer.new()
	v3.add_theme_constant_override("separation", 8)
	colonnes.add_child(v3)
	v3.add_child(StyleJeu.label(Textes.t("debug.nouveautes"), 28, Palette.ACCENT, true))
	_bouton(v3, Textes.t("debug.tout_debloquer"), tout_debloquer)
	_bouton(v3, Textes.t("debug.examen"), examen)
	_bouton(v3, Textes.t("debug.tacot"), func() -> void: donner_voiture("tacot"))
	_bouton(v3, Textes.t("debug.ferrari"), func() -> void: donner_voiture("ferrari"))
	_bouton(v3, Textes.t("debug.ville_suivante"), func() -> void: changer_ville(1))
	_bouton(v3, Textes.t("debug.ville_precedente"), func() -> void: changer_ville(-1))
	_bouton(v3, Textes.t("debug.agent"), func() -> void:
		EtatJeu.ajouter_argent(maxf(EtatJeu.ecole().prix_agent(), 0.0))
		EtatJeu.ecole().ameliorer_agent())
	_bouton(v3, Textes.t("debug.sieste"), func() -> void: EtatJeu.ecole().agent_sieste_s = 0.0)
	_bouton(v3, Textes.t("debug.manif"), func() -> void: DebugEcole.provoquer_manifestation(EtatJeu.ecole()))
	_bouton(v3, Textes.t("debug.carte"), offrir_carte)
	_bouton(v3, Textes.t("debug.dore"), func() -> void: EtatJeu.ecole().faire_venir_dore())
	_bouton(v3, Textes.t("debug.rush"), rush_maximum)
	_bouton(v3, Textes.t("debug.fiches"), func() -> void:
		EtatJeu.aides.vues.clear()
		EtatJeu.aides.actives = true)
	_bouton(v3, Textes.t("debug.quimper"), func() -> void: aller_a("quimper"))
	_bouton(v3, Textes.t("debug.fournee"), func() -> void: EtatJeu.boulangerie.nouvelle_fournee())
	_bouton(v3, Textes.t("debug.quartier"), voir_quartier)
	for ville: String in ["bordeaux", "lyon"]:
		_bouton(v3, Textes.t("debug." + ville), aller_a.bind(ville))
	visible = false

## Fait apparaître tous les onglets et le concessionnaire sans jouer les étapes.
func tout_debloquer() -> void:
	for cle: String in ["eleves_accueillis", "eleves_diplomes", "employes_embauches", "salles_debloquees", "agents_embauches"]:
		EtatJeu.statistiques[cle] = maxf(float(EtatJeu.statistiques.get(cle, 0.0)), 1.0)


## Compte assez de diplômés pour la prochaine carte (le choix s'ouvre en fermant le menu).
func offrir_carte() -> void:
	EtatJeu.statistiques["eleves_diplomes"] = maxf(float(EtatJeu.statistiques.get("eleves_diplomes", 0.0)),
		float(Cartes.seuil(EtatJeu.cartes.choisies)))
	visible = false
	Input.mouse_mode = Parametres.mode_souris_jeu()


func rush_maximum() -> void:
	EtatJeu.statistiques["eleves_diplomes"] = maxf(float(EtatJeu.statistiques.get("eleves_diplomes", 0.0)), 1.0)
	for i in Equilibrage.RUSH_SEUILS[Equilibrage.RUSH_SEUILS.size() - 1]:
		EtatJeu.rush.action()


## Lance l'examen du permis (code puis rond-point) depuis n'importe où.
func examen() -> void:
	var ecole: Node = get_parent().get("ecole")
	if ecole == null or EtatJeu.garage.permis:
		return
	visible = false
	Input.mouse_mode = Parametres.mode_souris_jeu()
	EtatJeu.ajouter_argent(Equilibrage.PERMIS_PRIX)
	(ecole.get("route") as RouteEcole).demander_examen()


## Permis et voiture offerts, garée devant l'école.
func donner_voiture(id: String) -> void:
	var g := EtatJeu.garage
	g.permis = true
	if not g.voitures.has(id):
		g.voitures.append(id)
	g.active = id
	g.change.emit()


## Téléporte devant les commerces (à Quimper et au-delà).
func voir_quartier() -> void:
	if not DonneesQuartier.ouvert(EtatJeu.ecole_actuelle):
		aller_a("quimper")
		return
	var joueur: Joueur = get_parent().get("joueur")
	joueur.global_position = Vector3(2.5, 0.1, 21.0)
	joueur.rotation.y = PI
	visible = false
	Input.mouse_mode = Parametres.mode_souris_jeu()


func aller_a(ville: String) -> void:
	EtatJeu.ecole_actuelle = ville
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://jeu/jeu.tscn")


func changer_ville(sens: int) -> void:
	var suivante := DonneesEcoles.voisine(EtatJeu.ecole_actuelle, sens)
	if suivante == "":
		return
	EtatJeu.ecole_actuelle = suivante
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://jeu/jeu.tscn")


func _bouton(parent: Control, texte: String, action: Callable) -> void:
	var b := Button.new()
	b.text = texte
	b.add_theme_font_size_override("font_size", 22)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)


func _vitesse(facteur: float) -> void:
	Engine.time_scale = facteur
	_lbl_vitesse.text = Textes.t("debug.vitesse", {"facteur": int(facteur)})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug"):
		visible = not visible
		if not get_tree().paused:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Parametres.mode_souris_jeu()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
