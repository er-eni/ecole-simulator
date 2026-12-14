class_name Bandeau
extends CanvasLayer
## Une notification en haut de l'écran (message reçu, contrat qui me vise…) : elle glisse, reste quelques secondes puis part.

static var _actif: Bandeau


static func afficher(parent: Node, titre: String, texte: String, couleur: Color = Palette.ACCENT, duree: float = 4.5) -> Bandeau:
	if is_instance_valid(_actif):
		_actif.queue_free()
	var b := Bandeau.new()
	b.layer = 60
	parent.add_child(b)
	_actif = b
	var panneau := PanelContainer.new()
	panneau.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.FOND_SOMBRE, 22, 16, couleur))
	panneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	panneau.add_child(vb)
	var t := StyleJeu.label(titre, 26, couleur, true)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t)
	if texte != "":
		var corps := StyleJeu.label(texte, 22, Palette.TEXTE)
		corps.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		corps.custom_minimum_size.x = 520
		corps.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(corps)
	var centre := CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(centre)
	centre.set_anchors_preset(Control.PRESET_TOP_WIDE)
	centre.offset_top = -160.0
	centre.offset_bottom = -30.0
	centre.add_child(panneau)
	var tw := b.create_tween()
	tw.tween_property(centre, "position:y", 18.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(duree)
	tw.tween_property(centre, "modulate:a", 0.0, 0.4)
	tw.tween_callback(b.queue_free)
	return b
