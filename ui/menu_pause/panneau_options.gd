class_name PanneauOptions
extends PanelContainer
## Options rapides (jalon 1) : sensibilité, FOV, inversion Y, volume.
## Les options graphiques complètes arrivent au jalon 6.

signal ferme


func _ready() -> void:
	custom_minimum_size = Vector2(640, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	add_child(vb)
	var titre := StyleJeu.label(Textes.t("options.titre"), 48, Palette.ACCENT, true)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(titre)

	_curseur(vb, Textes.t("options.sensibilite"), 0.1, 3.0, 0.05, Parametres.sensibilite_souris,
		func(v: float) -> void: Parametres.sensibilite_souris = v, "%.2f")
	_curseur(vb, Textes.t("options.fov"), 60.0, 110.0, 1.0, Parametres.fov,
		func(v: float) -> void: Parametres.fov = v, "%d°")
	_curseur(vb, Textes.t("options.volume"), 0.0, 1.0, 0.05, Parametres.volume,
		func(v: float) -> void: Parametres.volume = v, "%d %%", 100.0)

	var case := CheckBox.new()
	case.text = Textes.t("options.inverser_y")
	case.button_pressed = Parametres.inverser_y
	case.toggled.connect(func(v: bool) -> void:
		Parametres.inverser_y = v
		Parametres.enregistrer())
	vb.add_child(case)

	var distance := CheckBox.new()
	distance.text = Textes.t("options.souris_distance")
	distance.button_pressed = Parametres.souris_distance
	distance.toggled.connect(func(v: bool) -> void:
		Parametres.souris_distance = v
		Parametres.enregistrer())
	vb.add_child(distance)
	var aide := StyleJeu.label(Textes.t("options.souris_distance_aide"), 20, Palette.TEXTE_DOUX)
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(aide)

	_case(vb, "options.graphismes", Parametres.graphismes_eleves, func(v: bool) -> void: Parametres.graphismes_eleves = v)
	_case(vb, "options.ips", Parametres.afficher_ips, func(v: bool) -> void: Parametres.afficher_ips = v)
	_case(vb, "options.qualite_auto", Parametres.qualite_auto, func(v: bool) -> void: Parametres.qualite_auto = v)

	var retour := Button.new()
	retour.text = Textes.t("options.retour")
	retour.custom_minimum_size = Vector2(0, 60)
	retour.pressed.connect(func() -> void: ferme.emit())
	vb.add_child(retour)
	visible = false


func _case(parent: Control, cle: String, valeur: bool, appliquer: Callable) -> void:
	var c := CheckBox.new()
	c.text = Textes.t(cle)
	c.button_pressed = valeur
	c.toggled.connect(func(v: bool) -> void:
		appliquer.call(v)
		Parametres.enregistrer())
	parent.add_child(c)


func _curseur(parent: Control, texte: String, mini: float, maxi: float, pas: float, valeur: float,
		appliquer: Callable, format: String, facteur_affichage: float = 1.0) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	parent.add_child(hb)
	var l := StyleJeu.label(texte, 24)
	l.custom_minimum_size = Vector2(300, 0)
	hb.add_child(l)
	var s := HSlider.new()
	s.min_value = mini
	s.max_value = maxi
	s.step = pas
	s.value = valeur
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(200, 32)
	hb.add_child(s)
	var v := StyleJeu.label("", 24, Palette.ACCENT)
	v.custom_minimum_size = Vector2(80, 0)
	hb.add_child(v)
	var maj := func(x: float) -> void:
		v.text = format % (x * facteur_affichage)
	maj.call(valeur)
	s.value_changed.connect(func(x: float) -> void:
		appliquer.call(x)
		maj.call(x))
	s.drag_ended.connect(func(_c: bool) -> void: Parametres.enregistrer())
