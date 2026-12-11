class_name MiniJeuTelephone
extends MiniJeu
## Tâche F : démarchage téléphonique. On choisit un palier (contrat direct ou OPCO débloqué), puis
## on tape la séquence avant la fin du temps. Plus d'erreurs que tolérées : contrat perdu.
## Les touches sont des positions PHYSIQUES (affichées Z/Q/S/D en AZERTY, W/A/S/D en QWERTY).

const TOUCHES: Array[Key] = [KEY_W, KEY_A, KEY_S, KEY_D]

const CHIFFRES: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4]
const CHIFFRES_PAVE: Array[Key] = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4]

## Renseigné par l'école avant l'ouverture : donne les paliers débloqués et les primes.
var modele: ModeleEcole
## Palier démarché (0 = contrat direct).
var palier: int = 0

var _en_choix: bool = false
var _choix: VBoxContainer
var _erreurs: int = 0
var _sequence: Array[Key] = []
var _cases: Array[Label] = []
var _index: int = 0
var _temps_restant: float = 0.0
var _jauge: ProgressBar
var _etat: Label


func construire() -> void:
	titre(Textes.t("telephone.titre"))
	if modele.palier_max <= 0:
		_lancer_appel(0)
	else:
		_construire_choix()


func _construire_choix() -> void:
	_en_choix = true
	_choix = VBoxContainer.new()
	_choix.add_theme_constant_override("separation", 10)
	contenu.add_child(_choix)
	_ligne_choix(Textes.t("contrat.choisir"), Palette.TEXTE)
	for i in Equilibrage.CONTRATS.size():
		var nom := Textes.t("contrat.palier_%d" % i)
		if i <= modele.palier_max:
			_ligne_choix(Textes.t("contrat.ligne", {"numero": i + 1, "nom": nom,
				"prime": FormatNombres.argent(modele.prime_contrat(i)),
				"touches": int(Equilibrage.CONTRATS[i]["touches"])}), Palette.ARGENT)
		else:
			_ligne_choix(Textes.t("contrat.ligne_verrouillee", {"nom": nom,
				"seuil": int(Equilibrage.CONTRATS[i]["satisfaction"])}), Palette.TEXTE_DOUX)
	_ligne_choix(Textes.t("mini_jeu.annuler"), Palette.TEXTE_DOUX)


func _ligne_choix(texte: String, couleur: Color) -> void:
	var l := StyleJeu.label(texte, 30, couleur, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_choix.add_child(l)


func _lancer_appel(p: int) -> void:
	palier = p
	_en_choix = false
	if _choix != null:
		_choix.queue_free()
	var contrat: Dictionary = Equilibrage.CONTRATS[p]
	_temps_restant = float(contrat["delai_s"])
	var entreprise: String = Textes.ENTREPRISES.pick_random()
	ligne(Textes.t("contrat.palier_%d" % p), 30, Palette.ACCENT_2)
	ligne(Textes.t("telephone.consigne", {"entreprise": entreprise}), 30)
	if modele.palier_max < Equilibrage.CONTRATS.size() - 1 and modele.palier_max <= 0:
		ligne(Textes.t("contrat.prochain", {"nom": Textes.t("contrat.palier_1"),
			"seuil": int(Equilibrage.CONTRATS[1]["satisfaction"])}), 22, Palette.TEXTE_DOUX)
	var rangee := HBoxContainer.new()
	rangee.alignment = BoxContainer.ALIGNMENT_CENTER
	rangee.add_theme_constant_override("separation", 10)
	contenu.add_child(rangee)
	for i in int(contrat["touches"]):
		var touche: Key = TOUCHES.pick_random()
		_sequence.append(touche)
		var case := PanelContainer.new()
		case.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.PANNEAU_CLAIR, 14, 10))
		case.custom_minimum_size = Vector2(86, 100)
		var l := StyleJeu.label(_nom_physique(touche), 50, Palette.TEXTE, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		case.add_child(l)
		rangee.add_child(case)
		_cases.append(l)
	_jauge = ProgressBar.new()
	_jauge.show_percentage = false
	_jauge.custom_minimum_size = Vector2(0, 18)
	_jauge.max_value = _temps_restant
	_jauge.add_theme_stylebox_override("background", StyleJeu.boite(Palette.FOND_SOMBRE, 8, 0))
	_jauge.add_theme_stylebox_override("fill", StyleJeu.boite(Palette.ACCENT_2, 8, 0))
	contenu.add_child(_jauge)
	_etat = ligne(" ", 30)
	ligne(Textes.t("mini_jeu.annuler"), 22, Palette.TEXTE_DOUX)
	_marquer_courante()


func _process(delta: float) -> void:
	if _fini or _en_choix:
		return
	_temps_restant -= delta
	_jauge.value = _temps_restant
	if _temps_restant <= 0.0:
		_etat.text = Textes.t("telephone.rate")
		_etat.add_theme_color_override("font_color", Palette.DANGER)
		secouer()
		_terminer(false, 0.9)


func entree(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var touche := (event as InputEventKey).physical_keycode
	if _en_choix:
		var i := maxi(CHIFFRES.find(touche), CHIFFRES_PAVE.find(touche))
		if i >= 0 and i <= modele.palier_max:
			get_viewport().set_input_as_handled()
			_lancer_appel(i)
		return
	if not TOUCHES.has(touche):
		return
	get_viewport().set_input_as_handled()
	var case := _cases[_index]
	if touche == _sequence[_index]:
		(case.get_parent() as PanelContainer).add_theme_stylebox_override("panel", StyleJeu.boite(Palette.ARGENT, 14, 10))
		case.add_theme_color_override("font_color", Palette.FOND_SOMBRE)
		_pop(case.get_parent() as Control)
		_index += 1
		if _index >= _sequence.size():
			_etat.text = Textes.t("telephone.reussi")
			_etat.add_theme_color_override("font_color", Palette.ARGENT)
			_terminer(true, 0.6)
		else:
			_marquer_courante()
	else:
		# La première erreur est tolérée (on garde la progression), la suivante perd le contrat.
		_erreurs += 1
		var parent := case.get_parent() as Control
		parent.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.DANGER, 14, 10))
		secouer()
		_etat.add_theme_color_override("font_color", Palette.DANGER)
		if _erreurs > Equilibrage.TELEPHONE_ERREURS_TOLEREES:
			_etat.text = Textes.t("telephone.rate")
			_terminer(false, 0.9)
			return
		_etat.text = Textes.t("contrat.erreur")
		var tw := create_tween()
		tw.tween_interval(0.2)
		tw.tween_callback(_marquer_courante)


func _marquer_courante() -> void:
	if _index < _cases.size():
		(_cases[_index].get_parent() as PanelContainer).add_theme_stylebox_override("panel",
			StyleJeu.boite(Palette.PANNEAU_SURVOL, 14, 10, Palette.ACCENT))


func _pop(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(1.2, 1.2), 0.06)
	tw.tween_property(c, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Nom affiché d'une touche physique selon la disposition du clavier (Z en AZERTY pour KEY_W).
static func _nom_physique(touche: Key) -> String:
	return Parametres.nom_touche_physique(touche)
