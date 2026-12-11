class_name CasinoSite
extends VBoxContainer
## Faux site de casino affiché dans l'ordinateur du bureau : Crash, Mines, Plinko, machine à
## sous et roulette. Toutes les règles et tous les gains viennent de core/casino.gd.

signal ferme

const FOND := Color(0.07, 0.06, 0.13)
const OR := Color(1.0, 0.82, 0.25)
const JEUX: Array[String] = ["crash", "mines", "plinko", "sous", "roulette"]
const CHOIX_MINES: Array[int] = [3, 5, 10]

var casino: Casino
var mise: float = 10.0
## Vrai tant qu'une partie est en cours (on ne change ni de jeu ni de mise).
var en_cours: bool = false
var jeu: String = ""
var nb_mines: int = 3

var _lbl_solde: Label
var _lbl_pertes: Label
var _lbl_mise: Label
var _lbl_resultat: Label
var _zone: VBoxContainer
var _bouton_jouer: Button
## Gain déjà décidé, versé à la fin de l'animation (ou si on ferme avant).
var _gain_du: float = 0.0
var _mise_jouee: float = 0.0
var _temps: float = 0.0

# Crash
var _point_crash: float = 0.0
var _facteur: float = 1.0
var _lbl_crash: Label
var _courbe: Line2D
# Mines
var _mines: Array[int] = []
var _ouvertes: Array[int] = []
var _cases: Array[Button] = []
# Plinko
var _chemin: Array[bool] = []
var _plateau: Control
# Rouleaux et roulette
var _rouleaux: Array[int] = []
var _lbl_rouleaux: Array[Label] = []
var _case_roulette: int = 0
var _pari: String = ""
var _lbl_roulette: Label


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var titre := StyleJeu.label(Textes.t("casino.titre"), 30, OR, true)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(titre)
	var barre := HBoxContainer.new()
	barre.add_theme_constant_override("separation", 20)
	barre.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(barre)
	_lbl_solde = StyleJeu.label("", 26, Palette.ARGENT, true)
	_lbl_pertes = StyleJeu.label("", 22, Palette.DANGER)
	barre.add_child(_lbl_solde)
	barre.add_child(_lbl_pertes)
	var mises := HBoxContainer.new()
	mises.add_theme_constant_override("separation", 10)
	mises.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(mises)
	_lbl_mise = StyleJeu.label("", 28, Color.WHITE, true)
	_lbl_mise.custom_minimum_size = Vector2(260, 0)
	mises.add_child(_lbl_mise)
	_bouton(mises, "10 €", func() -> void: definir_mise(10.0))
	_bouton(mises, "10 %", func() -> void: definir_mise(casino.portefeuille.argent * 0.1))
	_bouton(mises, Textes.t("casino.moitie"), func() -> void: definir_mise(casino.portefeuille.argent * 0.5))
	_bouton(mises, Textes.t("casino.tapis"), func() -> void: definir_mise(casino.portefeuille.argent), Palette.DANGER)
	_zone = VBoxContainer.new()
	_zone.add_theme_constant_override("separation", 8)
	_zone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_zone)
	_lbl_resultat = StyleJeu.label(" ", 28, Color.WHITE, true)
	_lbl_resultat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_lbl_resultat)
	definir_mise(mise)
	accueil()


func _exit_tree() -> void:
	if _gain_du > 0.0:
		casino.payer(_gain_du)
		_gain_du = 0.0


func definir_mise(montant: float) -> void:
	if en_cours:
		return
	mise = maxf(floorf(montant), 1.0)
	_lbl_mise.text = Textes.t("casino.mise", {"montant": FormatNombres.argent(mise)})


func _bouton(parent: Control, texte: String, action: Callable, couleur: Color = Color(0.3, 0.25, 0.55)) -> Button:
	var b := Button.new()
	b.text = texte
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	for etat: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(etat, StyleJeu.boite(couleur.lightened(0.2) if etat == "hover" else couleur, 10, 10))
	b.add_theme_stylebox_override("disabled", StyleJeu.boite(couleur.darkened(0.6), 10, 10))
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	return b


func _vider() -> void:
	for enfant in _zone.get_children():
		_zone.remove_child(enfant)
		enfant.queue_free()
	_cases.clear()
	_lbl_rouleaux.clear()


func _centre(texte: String, taille: int, couleur: Color) -> Label:
	var l := StyleJeu.label(texte, taille, couleur, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone.add_child(l)
	return l


func _rangee() -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_zone.add_child(hb)
	return hb


## Page d'accueil : les cinq jeux et le « bonus de bienvenue ».
func accueil() -> void:
	if en_cours:
		return
	jeu = ""
	_vider()
	_lbl_resultat.text = " "
	var grille := _rangee()
	for id in JEUX:
		var b := _bouton(grille, Textes.t("casino." + id), ouvrir.bind(id), Color(0.45, 0.2, 0.6))
		b.custom_minimum_size = Vector2(180, 150)
	if not casino.bonus_pris:
		var bonus := _bouton(_rangee(), Textes.t("casino.bonus", {"montant": FormatNombres.argent(Equilibrage.CASINO_BONUS)}),
			Callable(), OR.darkened(0.35))
		bonus.pressed.connect(func() -> void:
			if casino.prendre_bonus():
				bonus.visible = false
				definir_mise(casino.portefeuille.argent))   # « pour profiter du bonus » : tapis


func ouvrir(id: String) -> void:
	if en_cours or not JEUX.has(id):
		return
	jeu = id
	_vider()
	_lbl_resultat.text = " "
	var haut := _rangee()
	_bouton(haut, Textes.t("casino.retour"), accueil)
	haut.add_child(StyleJeu.label(Textes.t("casino." + id), 28, OR, true))
	match id:
		"crash":
			_lbl_crash = _centre("x1.00", 64, Color.WHITE)
			var cadre := Control.new()
			cadre.custom_minimum_size = Vector2(900, 150)
			_zone.add_child(cadre)
			_courbe = Line2D.new()
			_courbe.width = 6.0
			_courbe.default_color = OR
			cadre.add_child(_courbe)
			_bouton_jouer = _bouton(_rangee(), Textes.t("casino.jouer"), _clic_crash, Palette.ARGENT.darkened(0.4))
		"mines":
			var reglage := _bouton(_rangee(), Textes.t("casino.mines_nombre", {"nombre": nb_mines}), Callable())
			reglage.pressed.connect(func() -> void:
				if en_cours:
					return
				nb_mines = CHOIX_MINES[(CHOIX_MINES.find(nb_mines) + 1) % CHOIX_MINES.size()]
				reglage.text = Textes.t("casino.mines_nombre", {"nombre": nb_mines}))
			var grille := GridContainer.new()
			grille.columns = 5
			grille.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_zone.add_child(grille)
			for i in Casino.CASES_MINES:
				var b := _bouton(grille, " ", ouvrir_case.bind(i))
				b.custom_minimum_size = Vector2(110, 44)
				_cases.append(b)
			_bouton_jouer = _bouton(_rangee(), Textes.t("casino.jouer"), _clic_mines, Palette.ARGENT.darkened(0.4))
		"plinko":
			_plateau = Control.new()
			_plateau.custom_minimum_size = Vector2(900, 240)
			_plateau.draw.connect(_dessiner_plinko)
			_zone.add_child(_plateau)
			_chemin = []
			_bouton_jouer = _bouton(_rangee(), Textes.t("casino.jouer"), lancer_plinko, Palette.ARGENT.darkened(0.4))
		"sous":
			var hb := _rangee()
			for i in 3:
				var l := StyleJeu.label(Textes.t("casino.symbole_5"), 70, OR, true)
				l.custom_minimum_size = Vector2(240, 170)
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				l.add_theme_stylebox_override("normal", StyleJeu.boite(Color(0.15, 0.13, 0.25), 18, 10, OR))
				hb.add_child(l)
				_lbl_rouleaux.append(l)
			_centre(Textes.t("casino.regle_sous"), 20, Palette.TEXTE_DOUX)
			_bouton_jouer = _bouton(_rangee(), Textes.t("casino.jouer"), lancer_sous, Palette.ARGENT.darkened(0.4))
		"roulette":
			_lbl_roulette = _centre("?", 110, Color.WHITE)
			var hb := _rangee()
			var couleurs := {"rouge": Color(0.7, 0.12, 0.15), "noir": Color(0.12, 0.12, 0.14), "vert": Color(0.1, 0.5, 0.25)}
			for pari: String in couleurs:
				var b := _bouton(hb, Textes.t("casino." + pari), parier_roulette.bind(pari), couleurs[pari])
				b.custom_minimum_size = Vector2(220, 70)
			_bouton_jouer = null


## Débite la mise. Renvoie false si la caisse ne suit pas.
func _engager() -> bool:
	if en_cours:
		return false
	if not casino.miser(mise):
		_lbl_resultat.text = Textes.t("casino.pauvre")
		_lbl_resultat.add_theme_color_override("font_color", Palette.DANGER)
		return false
	en_cours = true
	_mise_jouee = mise
	_temps = 0.0
	_lbl_resultat.text = " "
	return true


func _conclure(gain: float, avant: String = "") -> void:
	en_cours = false
	_gain_du = 0.0
	casino.payer(gain)
	var texte: String
	var couleur := Palette.DANGER
	if gain > _mise_jouee:
		texte = Textes.t("casino.gagne", {"montant": FormatNombres.argent(gain - _mise_jouee)})
		couleur = Palette.ARGENT
	elif gain > 0.0:
		texte = Textes.t("casino.petit", {"montant": FormatNombres.argent(gain)})
		couleur = OR
	else:
		texte = Textes.t("casino.perdu", {"relance": Textes.t("casino.relance_%d" % randi_range(1, 4))})
	_lbl_resultat.text = texte if avant == "" else avant + " · " + texte
	_lbl_resultat.add_theme_color_override("font_color", couleur)
	if is_instance_valid(_bouton_jouer):
		_bouton_jouer.text = Textes.t("casino.jouer")
		_bouton_jouer.disabled = false


# ----- Crash -----

func _clic_crash() -> void:
	if en_cours:
		encaisser_crash()
	else:
		lancer_crash()


func lancer_crash() -> void:
	if not _engager():
		return
	_point_crash = casino.tirer_crash()
	_facteur = 1.0
	_courbe.clear_points()


func encaisser_crash() -> void:
	if en_cours and jeu == "crash":
		_conclure(_mise_jouee * _facteur)


func _avancer_crash() -> void:
	var f := exp(Equilibrage.CASINO_CRASH_VITESSE * _temps)
	if f >= _point_crash:
		_lbl_crash.text = Textes.t("casino.crash_boum", {"facteur": "%.2f" % _point_crash})
		_lbl_crash.add_theme_color_override("font_color", Palette.DANGER)
		_conclure(0.0)
		return
	_facteur = f
	_lbl_crash.text = "x%.2f" % f
	_lbl_crash.add_theme_color_override("font_color", Color.WHITE)
	_bouton_jouer.text = Textes.t("casino.encaisser", {"facteur": "%.2f" % f})
	var n := _courbe.get_point_count()
	_courbe.add_point(Vector2(minf(_temps * 60.0, 900.0), 150.0 - minf((f - 1.0) * 30.0, 145.0)) if n < 2000 else _courbe.get_point_position(n - 1))


# ----- Mines -----

func _clic_mines() -> void:
	if not en_cours:
		lancer_mines()
	elif not _ouvertes.is_empty():
		var gain := _mise_jouee * Casino.multiplicateur_mines(nb_mines, _ouvertes.size())
		_reveler()
		_conclure(gain)


func lancer_mines() -> void:
	if not _engager():
		return
	_mines = casino.tirer_mines(nb_mines)
	_ouvertes.clear()
	for b in _cases:
		b.text = " "
		b.disabled = false
	_bouton_jouer.text = Textes.t("casino.encaisser", {"facteur": "1.00"})


func ouvrir_case(i: int) -> void:
	if not en_cours or jeu != "mines" or _ouvertes.has(i):
		return
	if _mines.has(i):
		_reveler()
		_conclure(0.0)
		return
	_ouvertes.append(i)
	_cases[i].text = "€"
	_cases[i].disabled = true
	var m := Casino.multiplicateur_mines(nb_mines, _ouvertes.size())
	_bouton_jouer.text = Textes.t("casino.encaisser", {"facteur": "%.2f" % m})
	# Au plafond, plus rien à gagner : encaissement d'office.
	if _ouvertes.size() >= Casino.CASES_MINES - nb_mines or m >= Equilibrage.CASINO_MINES_MAX:
		_conclure(_mise_jouee * m)


func _reveler() -> void:
	for i in _cases.size():
		_cases[i].disabled = true
		if _mines.has(i):
			_cases[i].text = Textes.t("casino.mine")


# ----- Plinko -----

func lancer_plinko() -> void:
	if not _engager():
		return
	_chemin = casino.tirer_plinko()
	_gain_du = _mise_jouee * Casino.multiplicateur_plinko(_chemin.count(true))
	_bouton_jouer.disabled = true


## Plateau : les clous en triangle, la bille à son étape, les cases et leurs multiplicateurs.
func _dessiner_plinko() -> void:
	var rangees := Equilibrage.PLINKO_POIDS.size() - 1
	var pas_x := 80.0
	var pas_y := 19.0
	var milieu := 450.0
	for r in rangees:
		for i in r + 1:
			_plateau.draw_circle(Vector2(milieu + (i - r * 0.5) * pas_x, 12.0 + r * pas_y), 4.0, Color(0.7, 0.7, 0.85))
	for k in rangees + 1:
		var x := milieu + (k - rangees * 0.5) * pas_x
		var m := Casino.multiplicateur_plinko(k)
		var couleur := Palette.DANGER if m < 1.0 else Palette.ARGENT
		_plateau.draw_rect(Rect2(x - 36.0, 205.0, 72.0, 32.0), couleur.darkened(0.5))
		_plateau.draw_string(StyleJeu.police_grasse, Vector2(x - 34.0, 228.0), "x%.1f" % m,
			HORIZONTAL_ALIGNMENT_CENTER, 68.0, 20, Color.WHITE)
	if _chemin.is_empty():
		return
	var etape := mini(int(_temps / 0.12), rangees)
	var droites := _chemin.slice(0, etape).count(true)
	_plateau.draw_circle(Vector2(milieu + (droites - etape * 0.5) * pas_x, 4.0 + etape * pas_y), 10.0, OR)


# ----- Machine à sous -----

func lancer_sous() -> void:
	if not _engager():
		return
	_rouleaux = casino.tirer_rouleaux()
	_gain_du = _mise_jouee * Casino.multiplicateur_rouleaux(_rouleaux)
	_bouton_jouer.disabled = true


# ----- Roulette -----

func parier_roulette(pari: String) -> void:
	if not _engager():
		return
	_pari = pari
	_case_roulette = casino.tirer_roulette()
	_gain_du = _mise_jouee * Casino.multiplicateur_roulette(pari, _case_roulette)


func _montrer_roulette(couleur: String) -> void:
	_lbl_roulette.text = Textes.t("casino.sortie_" + couleur)
	var teintes := {"rouge": Color(1.0, 0.3, 0.3), "noir": Color(0.65, 0.65, 0.75), "vert": Color(0.3, 0.95, 0.5)}
	_lbl_roulette.add_theme_color_override("font_color", teintes[couleur])


# ----- Animations -----

func _process(delta: float) -> void:
	_lbl_solde.text = Textes.t("casino.solde", {"montant": FormatNombres.argent(casino.portefeuille.argent)})
	var perte := casino.perte_nette()
	_lbl_pertes.text = Textes.t("casino.pertes" if perte >= 0.0 else "casino.gains", {"montant": FormatNombres.argent(absf(perte))})
	if not en_cours:
		return
	_temps += delta
	match jeu:
		"crash":
			_avancer_crash()
		"plinko":
			_plateau.queue_redraw()
			if _temps >= 0.12 * (_chemin.size() + 2):
				_conclure(_gain_du)
		"sous":
			for i in 3:
				var arret := 0.7 + 0.5 * i
				var s := _rouleaux[i] if _temps >= arret else randi() % Equilibrage.SOUS_FREQUENCES.size()
				_lbl_rouleaux[i].text = Textes.t("casino.symbole_%d" % s)
			if _temps >= 1.9:
				_conclure(_gain_du)
		"roulette":
			if _temps >= 1.6:
				_montrer_roulette(Casino.couleur_roulette(_case_roulette))
				_conclure(_gain_du)
			else:
				_montrer_roulette(Casino.couleur_roulette(randi() % Casino.CASES_ROULETTE))
