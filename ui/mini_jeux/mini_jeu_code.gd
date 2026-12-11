class_name MiniJeuCode
extends MiniJeu
## Le code de la route : 10 questions absurdes, il en faut 8 justes.

var examen := ExamenCode.new()

var _lbl_numero: Label
var _lbl_question: Label
var _boutons: Array[Button] = []


func construire() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree_exiting.connect(func() -> void: Input.mouse_mode = Parametres.mode_souris_jeu())
	panneau.custom_minimum_size = Vector2(1100, 0)
	titre(Textes.t("quiz.titre"))
	_lbl_numero = ligne("", 24, Palette.TEXTE_DOUX)
	_lbl_question = ligne("", 36)
	_lbl_question.custom_minimum_size = Vector2(1040, 110)
	for i in 3:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(1040, 72)
		b.pressed.connect(repondre.bind(i))
		contenu.add_child(b)
		_boutons.append(b)
	ligne(Textes.t("quiz.aide", {"minimum": Equilibrage.QUIZ_NOTE_MINIMALE, "total": Equilibrage.QUIZ_NB_QUESTIONS}),
		22, Palette.TEXTE_DOUX)
	_afficher()


func _afficher() -> void:
	var n := examen.questions[examen.rang]
	_lbl_numero.text = Textes.t("quiz.numero", {"n": examen.rang + 1, "total": examen.questions.size(), "note": examen.note})
	_lbl_question.text = Textes.t("quiz.%d.q" % n)
	var ordre: Array = examen.ordres[examen.rang]
	for i in 3:
		_boutons[i].text = "%d.  %s" % [i + 1, Textes.t("quiz.%d.%s" % [n, ["a", "b", "c"][int(ordre[i])]])]


## Les touches 1, 2, 3 répondent aussi (pratique en bureau à distance).
func entree(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var touche := (event as InputEventKey).physical_keycode
		var i := [KEY_1, KEY_2, KEY_3].find(touche)
		if i < 0:
			i = [KEY_KP_1, KEY_KP_2, KEY_KP_3].find(touche)
		if i >= 0:
			get_viewport().set_input_as_handled()
			repondre(i)


func repondre(position: int) -> void:
	if examen.fini():
		return
	if not examen.repondre(position):
		secouer()
	if not examen.fini():
		_afficher()
		return
	for b in _boutons:
		b.visible = false
	_lbl_numero.text = ""
	_lbl_question.text = Textes.t("quiz.reussi" if examen.reussi() else "quiz.rate",
		{"note": examen.note, "total": examen.questions.size()})
	_lbl_question.add_theme_color_override("font_color", Palette.ARGENT if examen.reussi() else Palette.DANGER)
	_terminer(examen.reussi(), 2.2)
