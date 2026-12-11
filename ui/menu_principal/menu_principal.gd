extends Control
## Menu principal (jalon 1) : 3 emplacements de sauvegarde avec aperçu.
## L'écran titre cinématique arrive au jalon 6.

const SCENE_JEU := "res://jeu/jeu.tscn"

var _cartes: HBoxContainer
var _lbl_erreur: Label


func _ready() -> void:
	theme = StyleJeu.theme
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	_construire()
	if Reseau.configure():
		_construire_compte()
	else:
		_rafraichir()   # pas de serveur : mode solo, 3 emplacements locaux
	if Compte.message_menu != "":
		_lbl_erreur.text = Compte.message_menu
		Compte.message_menu = ""


func _construire() -> void:
	var fond := TextureRect.new()
	var degrade := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.18, 0.24, 0.45))
	g.set_color(1, Palette.FOND_SOMBRE)
	degrade.gradient = g
	degrade.fill_from = Vector2(0.5, 0.0)
	degrade.fill_to = Vector2(0.5, 1.0)
	fond.texture = degrade
	fond.stretch_mode = TextureRect.STRETCH_SCALE
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 28)
	add_child(vb)

	var titre := StyleJeu.label(Textes.t("jeu.titre"), 96, Palette.ACCENT)
	titre.add_theme_font_override("font", StyleJeu.police_noire)
	titre.add_theme_constant_override("outline_size", 18)
	titre.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(titre)
	var sous_titre := StyleJeu.label(Textes.t("jeu.sous_titre"), 34, Palette.TEXTE_DOUX)
	sous_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sous_titre)

	_cartes = HBoxContainer.new()
	_cartes.alignment = BoxContainer.ALIGNMENT_CENTER
	_cartes.add_theme_constant_override("separation", 28)
	vb.add_child(_cartes)

	_lbl_erreur = StyleJeu.label("", 26, Palette.DANGER)
	_lbl_erreur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_lbl_erreur)

	var quitter := Button.new()
	quitter.text = Textes.t("menu.quitter")
	quitter.custom_minimum_size = Vector2(260, 64)
	quitter.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quitter.pressed.connect(func() -> void: get_tree().quit())
	vb.add_child(quitter)

	var version := StyleJeu.label(Textes.t("menu.version", {"version": ProjectSettings.get_setting("application/config/version", "")}), 20, Palette.TEXTE_DOUX)
	version.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	version.position = Vector2(-220, -48)
	add_child(version)


## Mode en ligne : l'écran de compte remplace les 3 emplacements.
func _construire_compte() -> void:
	var ecran := EcranCompte.new()
	ecran.partie_prete.connect(func() -> void: get_tree().change_scene_to_file(SCENE_JEU))
	_cartes.add_child(ecran)


func _rafraichir() -> void:
	for enfant in _cartes.get_children():
		enfant.queue_free()
	for i in range(1, Sauvegarde.NB_EMPLACEMENTS + 1):
		_cartes.add_child(_carte(i))


func _carte(emplacement: int) -> PanelContainer:
	var a := Sauvegarde.apercu(emplacement)
	var carte := PanelContainer.new()
	carte.custom_minimum_size = Vector2(440, 360)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	carte.add_child(vb)
	vb.add_child(StyleJeu.label(Textes.t("menu.emplacement", {"numero": emplacement}), 36, Palette.ACCENT, true))

	var existe: bool = a.get("existe", false)
	var valide: bool = a.get("valide", false)
	if existe and valide:
		var nom_ecole := str(a.get("ecole", "nantes")).capitalize()
		vb.add_child(StyleJeu.label(Textes.t("menu.ecole", {"ecole": nom_ecole}), 26))
		vb.add_child(StyleJeu.label(Textes.t("menu.argent", {"argent": FormatNombres.argent(float(a.get("argent", 0.0)))}), 26, Palette.ARGENT))
		vb.add_child(StyleJeu.label(Textes.t("menu.temps_jeu", {"temps": FormatNombres.duree(float(a.get("temps_jeu_s", 0.0)))}), 26))
		var date := _date_fr(str(a.get("date", "")))
		if date != "":
			vb.add_child(StyleJeu.label(Textes.t("menu.date", {"date": date}), 22, Palette.TEXTE_DOUX))
	elif existe:
		vb.add_child(StyleJeu.label(Textes.t("menu.illisible"), 26, Palette.DANGER))
	else:
		vb.add_child(StyleJeu.label(Textes.t("menu.vide"), 26, Palette.TEXTE_DOUX))

	var espace := Control.new()
	espace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(espace)

	var principal := Button.new()
	principal.custom_minimum_size = Vector2(0, 68)
	if existe and valide:
		principal.text = Textes.t("menu.continuer")
		principal.pressed.connect(func() -> void: _continuer(emplacement))
	else:
		principal.text = Textes.t("menu.nouvelle_partie")
		principal.pressed.connect(func() -> void: _nouvelle_partie(emplacement))
	vb.add_child(principal)

	if existe:
		var supprimer := Button.new()
		supprimer.text = Textes.t("menu.supprimer")
		supprimer.custom_minimum_size = Vector2(0, 52)
		supprimer.add_theme_font_size_override("font_size", 22)
		supprimer.pressed.connect(func() -> void:
			# Double confirmation : le premier clic arme le bouton.
			if supprimer.has_meta("arme"):
				Sauvegarde.supprimer(emplacement)
				_rafraichir()
			else:
				supprimer.set_meta("arme", true)
				supprimer.text = Textes.t("menu.confirmer_suppression")
				supprimer.add_theme_color_override("font_color", Palette.DANGER))
		vb.add_child(supprimer)
	return carte


## « 2026-12-07 14:05:09 » -> « 07/12/2026 à 14:05 ».
func _date_fr(iso: String) -> String:
	if iso.length() < 16:
		return ""
	return "%s/%s/%s à %s" % [iso.substr(8, 2), iso.substr(5, 2), iso.substr(0, 4), iso.substr(11, 5)]


func _continuer(emplacement: int) -> void:
	if Sauvegarde.charger(emplacement):
		EcranChargement.changer_scene(get_tree(), SCENE_JEU)
	else:
		_lbl_erreur.text = Textes.t("menu.erreur_chargement")


func _nouvelle_partie(emplacement: int) -> void:
	Sauvegarde.nouvelle_partie(emplacement)
	EcranChargement.changer_scene(get_tree(), SCENE_JEU)
