class_name ChoixCircuit
extends MiniJeu
## La borne des essais : piste d'essai, grand circuit (en ligne), rond-point d'Armor, courses à plusieurs (en ligne).
## Chaque destination est un id de circuit (piste, grand), « rondpoint », ou « course » / « course_grand ».

## Choisie en fermant la fenêtre ("" = on reste en ville).
var destination: String = ""


static func destinations() -> Array[String]:
	var liste: Array[String] = ["piste"]
	if MondeJeu.en_ligne:
		liste.append("grand")
	liste.append("rondpoint")
	if MondeJeu.en_ligne:
		liste.append_array(["course", "course_grand"])
	return liste


## Le circuit d'une destination (« course_grand » -> « grand »), ou "" pour le rond-point.
static func circuit_de(destination_choisie: String) -> String:
	if destination_choisie == "rondpoint":
		return ""
	return destination_choisie.trim_prefix("course_") if destination_choisie.begins_with("course_") \
		else ("piste" if destination_choisie == "course" else destination_choisie)


func construire() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree_exiting.connect(func() -> void: Input.mouse_mode = Parametres.mode_souris_jeu())
	panneau.custom_minimum_size = Vector2(900, 0)
	titre(Textes.t("circuits.titre"))
	var liste := destinations()
	for i in liste.size():
		var b := Button.new()
		b.text = "%d · %s" % [i + 1, Textes.t("circuits." + liste[i])]
		b.custom_minimum_size = Vector2(0, 90)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(choisir.bind(liste[i]))
		contenu.add_child(b)
	if MondeJeu.en_ligne:
		for id in DonneesCircuits.disponibles():
			ligne(TableauRecords.texte(id), 20, Palette.TEXTE_DOUX)
	var voiture := EtatJeu.garage.active
	ligne(Textes.t("circuits.voiture", {"voiture": Textes.t("voiture." + voiture)}) if voiture != ""
		else Textes.t("circuits.pret"), 22, Palette.TEXTE_DOUX)


func choisir(id: String) -> void:
	destination = id
	annuler()


func entree(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
	var code := (event as InputEventKey).physical_keycode
	var liste := destinations()
	for i in liste.size():
		if code == KEY_1 + i or code == KEY_KP_1 + i:
			get_viewport().set_input_as_handled()
			choisir(liste[i])
