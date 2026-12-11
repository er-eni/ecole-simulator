class_name VitrineBoulangerie
extends MiniJeu
## La vitrine de la Maison Beurre-Salé : cliquer (ou touches 1 à 5) pour acheter. Le jeu continue.

var modele: ModeleEcole
var _lignes: Dictionary = {}   # id -> Button
var _message: Label
var _fournee: Label


func construire() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree_exiting.connect(func() -> void: Input.mouse_mode = Parametres.mode_souris_jeu())
	panneau.custom_minimum_size = Vector2(1000, 0)
	titre(Textes.t("boulangerie.enseigne"))
	_fournee = ligne("", 22, Palette.TEXTE_DOUX)
	var i := 1
	for id in DonneesQuartier.PATISSERIES:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 68)
		b.add_theme_font_size_override("font_size", 22)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(acheter.bind(id))
		b.set_meta("rang", i)
		contenu.add_child(b)
		_lignes[id] = b
		i += 1
	_message = ligne(" ", 26, Palette.ACCENT_2)
	ligne(Textes.t("boulangerie.aide"), 20, Palette.TEXTE_DOUX)
	_actualiser()


func prix(id: String) -> float:
	return Boulangerie.prix(id, Economie.revenu_de_base(), float(modele.definition["facteur_prix"]))


func acheter(id: String) -> void:
	var r := EtatJeu.boulangerie.acheter(id, prix(id), modele)
	var bon := r == "ok" or r == "foie"
	_message.text = Textes.t("boulangerie.foie") if r == "foie" else Textes.t("boulangerie.%s.%s" % ["merci" if bon else "refus", id if bon else r])
	_message.add_theme_color_override("font_color", Palette.ARGENT if r == "ok" else Palette.DANGER)
	if not bon:
		secouer()
	_actualiser()
	if bon and id == "flan":
		# On ferme la vitrine pour que la nausée se voie.
		GrosseAlerte.afficher(get_parent(), Textes.t("boulangerie.chiasse"), Equilibrage.FLAN_NAUSEE_S)
		annuler()


func _process(_delta: float) -> void:
	_actualiser()


func _actualiser() -> void:
	var b := EtatJeu.boulangerie
	_fournee.text = Textes.t("boulangerie.fournee", {"secondes": ceili(b.fournee_s)})
	for id: String in _lignes:
		var bouton: Button = _lignes[id]
		var reste := int(b.stock[id])
		bouton.text = Textes.t("boulangerie.ligne", {"touche": bouton.get_meta("rang"), "nom": Textes.t("patisserie." + id),
			"effet": Textes.t("patisserie." + id + ".effet"), "prix": FormatNombres.argent(prix(id)), "stock": reste})
		bouton.modulate.a = 1.0 if b.refus(id, prix(id), modele) == "" else 0.55


func entree(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code >= KEY_1 and code <= KEY_5:
			get_viewport().set_input_as_handled()
			acheter(DonneesQuartier.PATISSERIES[code - KEY_1])
