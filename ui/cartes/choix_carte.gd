class_name ChoixCarte
extends FenetrePause
## Promotion : une carte parmi trois (clic ou touches 1 à 3).

const COULEURS: Array[Color] = [Color(0.45, 0.55, 0.68), Color(0.55, 0.35, 0.85), Color(0.95, 0.65, 0.1)]

var offre: Array[String] = []


func construire() -> void:
	offre = EtatJeu.cartes.proposer().duplicate()
	texte(Textes.t("cartes.titre"), 48, Palette.ACCENT, true)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 28)
	contenu.add_child(rangee)
	for i in offre.size():
		rangee.add_child(_carte(i, offre[i]))
	texte(Textes.t("cartes.aide"), 22, Palette.TEXTE_DOUX)


func _carte(index: int, id: String) -> Button:
	var rarete := int(DonneesCartes.LISTE[id]["rarete"])
	var b := Button.new()
	b.custom_minimum_size = Vector2(320, 380)
	for etat: String in ["normal", "hover", "pressed", "focus"]:
		var fond := COULEURS[rarete].darkened(0.45 if etat == "normal" else 0.25)
		b.add_theme_stylebox_override(etat, StyleJeu.boite(fond, 20, 18, COULEURS[rarete].lightened(0.25)))
	b.pressed.connect(choisir.bind(index))
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 22)
	b.add_child(vb)
	var possedee := int(EtatJeu.cartes.possedees.get(id, 0))
	var lignes := [
		[str(index + 1), 56, Color.WHITE],
		[Textes.t("cartes.rarete_%d" % rarete), 24, COULEURS[rarete].lightened(0.5)],
		[Textes.t("carte.%s.nom" % id), 34, Color.WHITE],
		[Textes.t("carte.%s.desc" % id), 26, Palette.TEXTE],
		[Textes.t("cartes.possedee", {"nombre": possedee}) if possedee > 0 else "", 20, Palette.TEXTE_DOUX],
	]
	for l: Array in lignes:
		var lbl := StyleJeu.label(l[0], l[1], l[2], true)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(300, 0)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(lbl)
	return b


func choisir(index: int) -> void:
	if index >= 0 and index < offre.size() and EtatJeu.cartes.choisir(offre[index]):
		fermer()


func entree(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
	var code := (event as InputEventKey).physical_keycode
	for i in 3:
		if code == KEY_1 + i or code == KEY_KP_1 + i:
			get_viewport().set_input_as_handled()
			choisir(i)
