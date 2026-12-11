class_name FenetreKevin
extends MiniJeu
## Kévin présente son idée, prend l'argent, et le dépense sous les yeux du joueur.

const PARTS: Array[float] = [0.1, 0.5, 1.0]
const CONFIRMATIONS := 3
const LIGNES_RELEVE := 6

var _zone: VBoxContainer
var _lbl_valeur: Label
var _releve: VBoxContainer
var _terrain: Control
var _retirer: Button
var _confirmations: int = 0
var _minuteur: float = 0.0


func construire() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree_exiting.connect(func() -> void: Input.mouse_mode = Parametres.mode_souris_jeu())
	panneau.custom_minimum_size = Vector2(1000, 0)
	titre(Textes.t("kevin.titre"), Color(0.5, 1.0, 0.8))
	_zone = VBoxContainer.new()
	_zone.add_theme_constant_override("separation", 12)
	contenu.add_child(_zone)
	_afficher_pitch()


func _vider() -> void:
	for enfant in _zone.get_children():
		_zone.remove_child(enfant)
		enfant.queue_free()


func _label(texte: String, taille: int, couleur: Color = Palette.TEXTE, gras: bool = false, parent: Control = null) -> Label:
	var l := StyleJeu.label(texte, taille, couleur, gras)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	(parent if parent != null else _zone).add_child(l)
	return l


func _bouton(texte: String, action: Callable, parent: Control, taille: int = 26) -> Button:
	var b := Button.new()
	b.text = texte
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", taille)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func montant(part: float) -> float:
	return floorf(EtatJeu.argent * part)


func _afficher_pitch() -> void:
	_vider()
	_label(Textes.t("kevin.idee_%d" % randi_range(1, DonneesQuartier.NB_IDEES)), 32, Palette.ACCENT, true)
	_label(Textes.t("kevin.pitch", {"mini": FormatNombres.argent(Equilibrage.KEVIN_MISE_MINI),
		"frais": roundi(Equilibrage.KEVIN_FRAIS * 100.0)}), 24)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 24)
	_zone.add_child(hb)
	for i in PARTS.size():
		var b := _bouton(Textes.t("kevin.mise_%d" % i, {"montant": FormatNombres.argent(montant(PARTS[i]))}),
			investir.bind(PARTS[i]), hb, 44 if i == 2 else 24)
		b.disabled = montant(PARTS[i]) < Equilibrage.KEVIN_MISE_MINI
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_label(Textes.t("kevin.bilan", {"investi": FormatNombres.argent(EtatJeu.startup.investi_total),
		"recupere": FormatNombres.argent(EtatJeu.startup.recupere_total), "nombre": EtatJeu.startup.monuments.size(),
		"total": DonneesQuartier.MONUMENTS.size()}), 20, Palette.TEXTE_DOUX)


func investir(part: float) -> void:
	if not EtatJeu.startup.investir(montant(part)):
		secouer()
		return
	_vider()
	_confirmations = 0
	_minuteur = Equilibrage.KEVIN_RYTHME_S
	_lbl_valeur = _label("", 60, Palette.ARGENT, true)
	_releve = VBoxContainer.new()
	_releve.custom_minimum_size = Vector2(0, LIGNES_RELEVE * 34)
	_zone.add_child(_releve)
	_ajouter_ligne(Textes.t("kevin.frais", {"frais": roundi(Equilibrage.KEVIN_FRAIS * 100.0)}), Palette.DANGER)
	_terrain = Control.new()
	_terrain.custom_minimum_size = Vector2(960, 130)
	_zone.add_child(_terrain)
	_retirer = _bouton(Textes.t("kevin.retirer"), demander_retrait, _terrain)
	_retirer.position = Vector2(350, 40)
	_actualiser_valeur()


func _actualiser_valeur() -> void:
	_lbl_valeur.text = FormatNombres.argent(EtatJeu.startup.valeur)


func _ajouter_ligne(texte: String, couleur: Color) -> void:
	_label(texte, 24, couleur, false, _releve)
	while _releve.get_child_count() > LIGNES_RELEVE:
		var vieille := _releve.get_child(0)
		_releve.remove_child(vieille)
		vieille.queue_free()


func _process(delta: float) -> void:
	if not EtatJeu.startup.en_cours:
		return
	_minuteur -= delta
	if _minuteur <= 0.0:
		_minuteur = Equilibrage.KEVIN_RYTHME_S
		tour()


## Une dépense (ou une bonne surprise) de plus.
func tour() -> void:
	var r := EtatJeu.startup.tour()
	if r.is_empty():
		return
	var variation := float(r["variation"])
	_ajouter_ligne(Textes.t("kevin.%s_%d" % [r["type"], r["variante"]], {
		"montant": ("+" if variation >= 0.0 else "-") + FormatNombres.argent(absf(variation))}),
		Palette.ARGENT if variation >= 0.0 else Palette.DANGER)
	_actualiser_valeur()
	if r["fini"] == "faillite":
		_conclure(Textes.t("kevin.faillite"), r["monument"], Palette.DANGER)
	elif r["fini"] == "rachat":
		_conclure(Textes.t("kevin.jackpot"), "", Palette.ARGENT)


## Il faut insister : Kévin le prend mal, et le bouton se sauve.
func demander_retrait() -> void:
	if not EtatJeu.startup.en_cours:
		return
	_confirmations += 1
	if _confirmations < CONFIRMATIONS:
		_retirer.text = Textes.t("kevin.supplie_%d" % _confirmations)
		_retirer.reset_size()
		var place := _terrain.custom_minimum_size - _retirer.size
		_retirer.position = Vector2(randf_range(0.0, maxf(place.x, 0.0)), randf_range(0.0, maxf(place.y, 0.0)))
		return
	var somme := EtatJeu.startup.retirer()
	_conclure(Textes.t("kevin.retire", {"montant": FormatNombres.argent(somme)}), "", Palette.ACCENT)


func _conclure(texte: String, monument: String, couleur: Color) -> void:
	_terrain.visible = false
	_label(texte, 30, couleur, true)
	if monument != "":
		_label(Textes.t("kevin.monument", {"monument": Textes.t("monument." + monument)}), 24, Palette.ACCENT)
	_bouton(Textes.t("kevin.fermer"), annuler, _zone)


## Partir en pleine partie : Kévin garde tout.
func annuler() -> void:
	EtatJeu.startup.abandonner()
	super()


func entree(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
	var code := (event as InputEventKey).physical_keycode
	if EtatJeu.startup.en_cours and code == KEY_R:
		get_viewport().set_input_as_handled()
		demander_retrait()
