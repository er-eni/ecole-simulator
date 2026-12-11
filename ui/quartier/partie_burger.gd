class_name PartieBurger
extends MiniJeu
## Burger Bazar en trois écrans : la règle, le service (recopier le burger modèle de bas en haut
## avec quatre gros boutons), puis le résultat.

enum Etape { REGLE, SERVICE, RESULTAT }

const COULEURS: Dictionary = {
	"steak": Color(0.45, 0.23, 0.12), "cheddar": Color(0.85, 0.58, 0.04), "salade": Color(0.22, 0.55, 0.2),
	"tomate": Color(0.78, 0.16, 0.13),
}
const PAIN := Color(0.72, 0.47, 0.17)

var modele: ModeleEcole
var jeu := Burger.new()
var etape: Etape = Etape.REGLE

var _regle: VBoxContainer
var _service: VBoxContainer
var _resultat: VBoxContainer
var _score: Label
var _chrono: ProgressBar
var _a_preparer: VBoxContainer
var _prepare: VBoxContainer
var _message: Label


func construire() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree_exiting.connect(func() -> void: Input.mouse_mode = Parametres.mode_souris_jeu())
	panneau.custom_minimum_size = Vector2(1100, 0)
	titre(Textes.t("burger.titre"), Color(1.0, 0.4, 0.35))
	_construire_regle()
	_construire_service()
	_resultat = _bloc(contenu)
	_resultat.visible = false


func _bloc(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	parent.add_child(v)
	return v


func _texte(parent: Control, texte: String, taille: int = 28, couleur: Color = Palette.TEXTE) -> Label:
	var l := StyleJeu.label(texte, taille, couleur)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func _bouton(parent: Control, texte: String, fond: Color, taille: Vector2, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = taille
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 28)
	for etat: String in ["normal", "hover", "pressed"]:
		var teinte := fond if etat == "normal" else fond.lightened(0.18)
		b.add_theme_stylebox_override(etat, StyleJeu.boite(teinte, 16, 10))
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _construire_regle() -> void:
	_regle = _bloc(contenu)
	for i in 3:
		_texte(_regle, Textes.t("burger.regle_%d" % (i + 1), {"menu": int(Equilibrage.MENU_PAR_BURGER_S)}))
	_bouton(_regle, Textes.t("burger.commencer"), Color(0.75, 0.1, 0.12), Vector2(420, 76), commencer)


func _construire_service() -> void:
	_service = _bloc(contenu)
	_service.visible = false
	_score = _texte(_service, "", 30, Palette.ACCENT)
	_chrono = ProgressBar.new()
	_chrono.show_percentage = false
	_chrono.max_value = Equilibrage.BURGER_DUREE_S
	_chrono.step = 0.01
	_chrono.custom_minimum_size = Vector2(700, 16)
	_chrono.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_chrono.add_theme_stylebox_override("background", StyleJeu.boite(Palette.FOND_SOMBRE, 8, 0))
	_chrono.add_theme_stylebox_override("fill", StyleJeu.boite(Palette.ACCENT, 8, 0))
	_service.add_child(_chrono)
	var colonnes := HBoxContainer.new()
	colonnes.alignment = BoxContainer.ALIGNMENT_CENTER
	colonnes.add_theme_constant_override("separation", 100)
	_service.add_child(colonnes)
	var piles: Array[VBoxContainer] = []
	for cle: String in ["burger.modele", "burger.le_tien"]:
		var colonne := _bloc(colonnes)
		_texte(colonne, Textes.t(cle), 26, Palette.TEXTE_DOUX)
		var pile := _bloc(colonne)
		pile.custom_minimum_size = Vector2(380, 300)
		pile.alignment = BoxContainer.ALIGNMENT_END
		pile.add_theme_constant_override("separation", 4)
		piles.append(pile)
	_a_preparer = piles[0]
	_prepare = piles[1]
	_message = _texte(_service, " ", 30, Palette.ACCENT_2)
	var boutons := HBoxContainer.new()
	boutons.alignment = BoxContainer.ALIGNMENT_CENTER
	boutons.add_theme_constant_override("separation", 16)
	_service.add_child(boutons)
	for i in Burger.INGREDIENTS.size():
		var id := Burger.INGREDIENTS[i]
		_bouton(boutons, "%d  %s" % [i + 1, Textes.t("burger." + id)], COULEURS[id], Vector2(240, 90), poser.bind(id))


## Une tranche du dessin ; « bord » entoure celle qu'il faut poser maintenant.
func _tranche(parent: VBoxContainer, texte: String, couleur: Color, bord: Color = Color.TRANSPARENT) -> void:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(340, 44)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := StyleJeu.boite(couleur, 12, 4, bord)
	if bord.a > 0.0:
		style.set_border_width_all(5)
	p.add_theme_stylebox_override("panel", style)
	_texte(p, texte, 24, Color.WHITE)
	parent.add_child(p)


func _dessiner() -> void:
	for pile: VBoxContainer in [_a_preparer, _prepare]:
		for enfant in pile.get_children():
			pile.remove_child(enfant)
			enfant.queue_free()
	var prochaine := jeu.pile.size()
	# De haut en bas à l'écran : la dernière garniture d'abord.
	_tranche(_a_preparer, Textes.t("burger.pain"), PAIN)
	_tranche(_prepare, Textes.t("burger.pain"), PAIN.darkened(0.55))
	for i in range(jeu.commande.size() - 1, -1, -1):
		var id := jeu.commande[i]
		var nom := Textes.t("burger." + id)
		_tranche(_a_preparer, "▶  %s  ◀" % nom if i == prochaine else nom, COULEURS[id],
			Color.WHITE if i == prochaine else Color.TRANSPARENT)
		if i < prochaine:
			_tranche(_prepare, nom, COULEURS[id])
		else:
			_tranche(_prepare, "?" if i == prochaine else " ", Palette.FOND_SOMBRE,
				Color.WHITE if i == prochaine else Color.TRANSPARENT)
	_tranche(_a_preparer, Textes.t("burger.pain"), PAIN)
	_tranche(_prepare, Textes.t("burger.pain"), PAIN)


func commencer() -> void:
	if etape != Etape.REGLE:
		return
	etape = Etape.SERVICE
	_regle.visible = false
	_service.visible = true
	_dessiner()
	_actualiser_score()


func poser(id: String) -> void:
	if etape != Etape.SERVICE:
		return
	var voulu := jeu.commande[jeu.pile.size()]
	match jeu.poser(id):
		"servi":
			_message.text = Textes.t("burger.servi", {"menu": int(Equilibrage.MENU_PAR_BURGER_S)})
			_message.add_theme_color_override("font_color", Palette.ARGENT)
		"faux":
			_message.text = Textes.t("burger.faux", {"voulu": Textes.t("burger." + voulu),
				"secondes": int(Equilibrage.BURGER_PENALITE_S)})
			_message.add_theme_color_override("font_color", Palette.DANGER)
			secouer()
		"ok":
			_message.text = " "
	_dessiner()
	_actualiser_score()


func _actualiser_score() -> void:
	_score.text = Textes.t("burger.score", {"servis": jeu.servis, "secondes": ceili(jeu.temps),
		"bonus": int(minf(jeu.servis * Equilibrage.MENU_PAR_BURGER_S, Equilibrage.MENU_MAX_S))})
	_chrono.value = jeu.temps


func _process(delta: float) -> void:
	if _fini or etape != Etape.SERVICE:
		return
	jeu.avancer(delta)
	_actualiser_score()
	if jeu.terminee():
		_conclure()


func _conclure() -> void:
	etape = Etape.RESULTAT
	_service.visible = false
	_resultat.visible = true
	var duree := EtatJeu.fast_food.terminer(jeu.servis)
	EtatJeu.incrementer_stat("burgers_servis", jeu.servis)
	var salis := modele.salir(mini(1 + jeu.servis / 2, Equilibrage.CACAHUETES_MAX))
	_texte(_resultat, Textes.t("burger.fin", {"servis": jeu.servis}), 40, Palette.ACCENT)
	_texte(_resultat, Textes.t("burger.fin_bonus" if duree > 0.0 else "burger.fin_rien", {"secondes": int(duree)}),
		30, Palette.ARGENT if duree > 0.0 else Palette.DANGER)
	if salis > 0:
		_texte(_resultat, Textes.t("burger.cacahuetes", {"dechets": salis}), 26, Palette.TEXTE_DOUX)
	_bouton(_resultat, Textes.t("burger.fermer"), Color(0.75, 0.1, 0.12), Vector2(320, 70), annuler)


## Partir en plein service compte comme un service (sinon on rejouerait à l'infini).
func annuler() -> void:
	if not _fini and etape == Etape.SERVICE:
		EtatJeu.fast_food.terminer(0)
	super()


func entree(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
	var code := (event as InputEventKey).physical_keycode
	if code == KEY_SPACE or code == KEY_ENTER:
		get_viewport().set_input_as_handled()
		if etape == Etape.REGLE:
			commencer()
		elif etape == Etape.RESULTAT:
			annuler()
		return
	for i in Burger.INGREDIENTS.size():
		if code == KEY_1 + i or code == KEY_KP_1 + i:
			get_viewport().set_input_as_handled()
			poser(Burger.INGREDIENTS[i])
