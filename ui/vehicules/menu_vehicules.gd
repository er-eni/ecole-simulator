class_name MenuVehicules
extends CanvasLayer
## Le menu de mes véhicules [G] : faire venir près de soi une voiture ou un aéronef possédé, ou le ranger.
## Le jeu continue pendant qu'il est ouvert ; seuls les déplacements sont suspendus.

static var ouvert: bool = false

var joueur: Joueur
var flotte: Flotte

var _racine: Control
var _liste: VBoxContainer
var _info: Label
var _compte: Label


func _ready() -> void:
	layer = 32
	_racine = Control.new()
	_racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.theme = StyleJeu.theme
	add_child(_racine)
	var voile := ColorRect.new()
	voile.color = Color(0.03, 0.04, 0.08, 0.5)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(centre)
	var panneau := PanelContainer.new()
	panneau.custom_minimum_size = Vector2(820, 600)
	panneau.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.FOND_SOMBRE, 30, 26, Palette.PANNEAU_SURVOL))
	centre.add_child(panneau)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panneau.add_child(vb)
	var entete := HBoxContainer.new()
	vb.add_child(entete)
	var titre := StyleJeu.label(Textes.t("vehicules.titre"), 40, Palette.ACCENT, true)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entete.add_child(titre)
	_compte = StyleJeu.label(" ", 24, Palette.ACCENT_2, true)
	entete.add_child(_compte)
	entete.add_child(StyleJeu.label("   ", 22, Palette.TEXTE_DOUX))
	entete.add_child(StyleJeu.label(Textes.t("tablette.fermer", {"touche": Parametres.nom_touche("vehicules")}), 22, Palette.TEXTE_DOUX))
	var defilement := ScrollContainer.new()
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(defilement)
	_liste = VBoxContainer.new()
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 10)
	defilement.add_child(_liste)
	_info = StyleJeu.label(" ", 24, Palette.ACCENT_2, true)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_info)
	visible = false


func _exit_tree() -> void:
	ouvert = false


func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if event.is_action_pressed("vehicules"):
		get_viewport().set_input_as_handled()
		fermer()
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		# Comme la tablette : dans un navigateur, Échap ne peut pas rendre la vue, il ne ferme donc pas.
		if OS.has_feature("web"):
			_info.text = Textes.t("tablette.fermer_avec", {"touche": Parametres.nom_touche("vehicules")})
		else:
			fermer()


func _unhandled_input(event: InputEvent) -> void:
	if visible or get_tree().paused or not event.is_action_pressed("vehicules"):
		return
	if joueur != null and joueur.controles_actifs and not Tablette.ouverte and not TelephoneUI.ouvert:
		get_viewport().set_input_as_handled()
		ouvrir()


func ouvrir() -> void:
	visible = true
	ouvert = true
	_info.text = " "
	_dessiner()
	if joueur != null:
		joueur.controles_actifs = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fermer() -> void:
	visible = false
	ouvert = false
	if joueur != null:
		joueur.controles_actifs = true
	Input.mouse_mode = Parametres.mode_souris_jeu()


## Les véhicules possédés : voitures d'abord, puis aéronefs.
func possedes() -> Array[String]:
	var liste: Array[String] = []
	for id: String in EtatJeu.garage.voitures:
		liste.append(id)
	for id: String in Equilibrage.AERONEFS_ORDRE:
		if EtatJeu.aviation.possede(id):
			liste.append(id)
	return liste


func _dessiner() -> void:
	for n in _liste.get_children():
		_liste.remove_child(n)
		n.queue_free()
	var liste := possedes()
	_compte.text = Textes.t("vehicules.compte", {"n": flotte.nombre_sortis() if flotte != null else 0, "max": Equilibrage.VEHICULES_SORTIS_MAX})
	if liste.is_empty():
		var vide := StyleJeu.label(Textes.t("vehicules.aucun"), 26, Palette.TEXTE_DOUX)
		vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_liste.add_child(vide)
	for id: String in liste:
		_ligne(id)


func _ligne(id: String) -> void:
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.PANNEAU_CLAIR, 16, 12))
	_liste.add_child(cadre)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	cadre.add_child(hb)
	var nom := StyleJeu.label(Textes.t(("aero." if Equilibrage.AERONEFS.has(id) else "voiture.") + id), 28, Palette.TEXTE, true)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(nom)
	var sorti := flotte != null and flotte.est_sorti(id)
	hb.add_child(StyleJeu.label(Textes.t("vehicules.dehors_etat" if sorti else "vehicules.range_etat"), 22,
		Palette.ACCENT_2 if sorti else Palette.TEXTE_DOUX))
	var venir := _bouton(hb, Textes.t("vehicules.faire_venir"), 220)
	venir.pressed.connect(func() -> void: _faire_venir(id))
	var ranger := _bouton(hb, Textes.t("vehicules.ranger"), 130)
	ranger.disabled = not (flotte != null and (flotte.aeronefs.has(id) or flotte.voitures.has(id)))
	ranger.pressed.connect(func() -> void:
		flotte.ranger(id)
		_dessiner())


func _bouton(parent: Control, texte: String, largeur: int) -> Button:
	var b := Button.new()
	b.text = texte
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(largeur, 54)
	b.add_theme_font_size_override("font_size", 22)
	parent.add_child(b)
	return b


func _faire_venir(id: String) -> void:
	if flotte == null:
		return
	# Le joueur est immobile tant que le menu est ouvert : la flotte vérifie tout depuis sa position.
	var refus := flotte.faire_venir(id)
	if refus == "":
		fermer()
		return
	_info.text = Textes.t(refus, {"max": Equilibrage.VEHICULES_SORTIS_MAX})
