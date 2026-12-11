class_name ChoixCircuit
extends MiniJeu
## La borne des essais : piste d'essai ou rond-point d'Armor.

const DESTINATIONS_SOLO: Array[String] = ["piste", "rondpoint"]

## Choisie en fermant la fenêtre ("" = on reste en ville).
var destination: String = ""


## En ligne, une troisième destination : la course à plusieurs.
static func destinations() -> Array[String]:
	var liste: Array[String] = []
	liste.append_array(DESTINATIONS_SOLO)
	if MondeJeu.en_ligne:
		liste.append("course")
	return liste


func construire() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree_exiting.connect(func() -> void: Input.mouse_mode = Parametres.mode_souris_jeu())
	panneau.custom_minimum_size = Vector2(900, 0)
	titre(Textes.t("circuits.titre"))
	var liste := destinations()
	for i in liste.size():
		var b := Button.new()
		b.text = Textes.t("circuits." + liste[i])
		b.custom_minimum_size = Vector2(0, 90)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(choisir.bind(liste[i]))
		contenu.add_child(b)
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
