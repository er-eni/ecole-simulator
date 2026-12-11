class_name FicheNouveau
extends FenetrePause
## Fiche « Nouveau ! » : explique une mécanique au moment où elle apparaît.

var id: String = "rush"


func construire() -> void:
	EtatJeu.aides.marquer(id)
	texte(Textes.t("fiche.nouveau"), 30, Palette.ACCENT_2, true)
	texte(Textes.t("fiche.%s.titre" % id), 50, Palette.ACCENT, true)
	var corps := texte(Textes.t("fiche.%s.texte" % id), 28)
	corps.custom_minimum_size = Vector2(900, 0)
	corps.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var compris := Button.new()
	compris.text = Textes.t("fiche.compris")
	compris.custom_minimum_size = Vector2(360, 70)
	compris.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	compris.pressed.connect(fermer)
	contenu.add_child(compris)
	var couper := Button.new()
	couper.text = Textes.t("fiche.couper")
	couper.flat = true
	couper.add_theme_font_size_override("font_size", 20)
	couper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	couper.pressed.connect(func() -> void:
		EtatJeu.aides.actives = false
		fermer())
	contenu.add_child(couper)


func entree(event: InputEvent) -> void:
	# Entrée seulement : E ou Espace pourraient être encore enfoncées à l'ouverture.
	if event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		fermer()
