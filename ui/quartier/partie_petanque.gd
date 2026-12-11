class_name PartiePetanque
extends MiniJeu
## La partie contre Marius, jouée sur le terrain en 3D (règles dans core/petanque.gd).
## Viser : souris ou flèches. Maintenir Espace ou le clic pour doser, relâcher pour lancer.
## T ou clic droit : pointer ou tirer.

enum Phase { CHOIX, VISE, DOSE, ROULE, MARIUS, MENE, FIN }

const COULEURS: Array[Color] = [Color(0.2, 0.45, 0.95), Color(0.95, 0.35, 0.2)]
const VITESSE_VISEE := 0.35     # rad/s aux flèches
const SOURIS_VISEE := 0.0012    # rad par pixel
const VITESSE_JAUGE := 0.75     # allers (0..1) par seconde

## Rond de lancer (monde) et adversaire, fournis par le quartier.
var terrain: Vector3
var marius: Personnage
var modele: ModeleEcole
var partie := Petanque.new()
var phase: Phase = Phase.CHOIX
var angle: float = 0.0
var puissance: float = 0.0
var tir: bool = false
var enjeu: float = 0.0

var _sens: float = 1.0
var _attente: float = 0.0
var _camera: Camera3D
var _monde: Node3D
var _meshes: Array[MeshInstance3D] = []
var _visee: Node3D
var _ecran: Control
var _score: Label
var _info: Label
var _bulle: Label
var _jauge: ProgressBar
var _choix: PanelContainer


func construire() -> void:
	panneau.visible = false
	_construire_monde()
	_construire_ecran()
	tree_exiting.connect(_quitter)


func _construire_monde() -> void:
	_monde = Node3D.new()
	_monde.position = terrain
	add_child(_monde)
	_visee = Node3D.new()
	_monde.add_child(_visee)
	for i in 10:
		Construction.boite(_visee, Vector3(0.04, 0.01, 0.16), Vector3(0, 0.045, 0.6 + i * 0.3), Color.WHITE, 0.8)
	_visee.visible = false
	_camera = Camera3D.new()
	_camera.fov = 62.0
	_monde.add_child(_camera)
	_placer_camera(1000.0)
	_camera.make_current()


func _construire_ecran() -> void:
	_ecran = Control.new()
	_ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ecran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ecran.theme = StyleJeu.theme
	add_child(_ecran)
	var haut := VBoxContainer.new()
	haut.set_anchors_preset(Control.PRESET_TOP_WIDE)
	haut.offset_top = 110.0
	haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ecran.add_child(haut)
	_score = _texte_ecran(haut, 40, Palette.ACCENT)
	_bulle = _texte_ecran(haut, 30, Color.WHITE)
	var bas := VBoxContainer.new()
	bas.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bas.offset_top = -170.0
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ecran.add_child(bas)
	_info = _texte_ecran(bas, 28, Color.WHITE)
	_jauge = ProgressBar.new()
	_jauge.show_percentage = false
	_jauge.max_value = 1.0
	_jauge.step = 0.001
	_jauge.custom_minimum_size = Vector2(640, 30)
	_jauge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_jauge.add_theme_stylebox_override("background", StyleJeu.boite(Palette.FOND_SOMBRE, 10, 0))
	_jauge.add_theme_stylebox_override("fill", StyleJeu.boite(Palette.ACCENT, 10, 0))
	_jauge.visible = false
	bas.add_child(_jauge)
	_texte_ecran(bas, 20, Palette.TEXTE_DOUX).text = Textes.t("petanque.aide")
	_construire_choix()


func _texte_ecran(parent: Control, taille: int, couleur: Color) -> Label:
	var l := StyleJeu.label("", taille, couleur, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l


func _construire_choix() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ecran.add_child(centre)
	_choix = PanelContainer.new()
	_choix.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.PANNEAU, 24, 26, Palette.ACCENT))
	centre.add_child(_choix)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_choix.add_child(vb)
	vb.add_child(StyleJeu.label(Textes.t("petanque.titre", {"points": Equilibrage.PETANQUE_POINTS}), 34, Palette.ACCENT, true))
	var honneur := Button.new()
	honneur.text = Textes.t("petanque.honneur", {"montant": FormatNombres.argent(prime())})
	honneur.pressed.connect(commencer.bind(false))
	vb.add_child(honneur)
	var argent := Button.new()
	argent.text = Textes.t("petanque.argent", {"montant": FormatNombres.argent(mise_proposee())})
	argent.disabled = not EtatJeu.portefeuille.peut_payer(mise_proposee())
	argent.pressed.connect(commencer.bind(true))
	vb.add_child(argent)


## Gain d'une victoire pour l'honneur.
func prime() -> float:
	return roundf(maxf(Equilibrage.PETANQUE_PRIME_MINI * float(modele.definition["facteur_prix"]),
		Economie.revenu_de_base() * Equilibrage.PETANQUE_PRIME_S))


func mise_proposee() -> float:
	return roundf(prime() * Equilibrage.PETANQUE_ENJEU_S / Equilibrage.PETANQUE_PRIME_S)


func commencer(pour_argent: bool) -> void:
	if phase != Phase.CHOIX:
		return
	if pour_argent:
		var m := mise_proposee()
		if not EtatJeu.depenser(m):
			return
		enjeu = m
	_choix.get_parent().queue_free()
	Input.mouse_mode = Parametres.mode_souris_jeu()
	EtatJeu.incrementer_stat("petanques_jouees")
	_dire("petanque.debut")
	_passer_au_tour()


func _dire(cle: String) -> void:
	_bulle.text = Textes.t(cle)


func _passer_au_tour() -> void:
	_score.text = Textes.t("petanque.score", {"toi": partie.scores[0], "marius": partie.scores[1],
		"boules": partie.restantes[0], "boules_marius": partie.restantes[1]})
	_jauge.visible = false
	if partie.tour == Petanque.JOUEUR:
		phase = Phase.VISE
		var vers := partie.cochonnet()
		angle = atan2(vers.x, vers.y)
		_afficher_mode()
	else:
		phase = Phase.MARIUS
		_attente = 1.4
		_info.text = Textes.t("petanque.a_marius")
	_visee.visible = phase == Phase.VISE


func _afficher_mode() -> void:
	_info.text = Textes.t("petanque.mode_tir" if tir else "petanque.mode_pointe")


func changer_mode() -> void:
	tir = not tir
	if phase == Phase.VISE:
		_afficher_mode()


func lancer(p_angle: float, p_puissance: float, p_tir: bool) -> void:
	if partie.lancer(p_angle, p_puissance, p_tir):
		phase = Phase.ROULE
		_visee.visible = false
		_jauge.visible = false
		_info.text = " "


func _process(delta: float) -> void:
	match phase:
		Phase.VISE, Phase.DOSE:
			angle = clampf(angle + Input.get_axis("regarder_gauche", "regarder_droite") * VITESSE_VISEE * delta, -0.7, 0.7)
			if phase == Phase.DOSE:
				puissance += _sens * VITESSE_JAUGE * delta
				if puissance >= 1.0 or puissance <= 0.0:
					_sens = -_sens
					puissance = clampf(puissance, 0.0, 1.0)
				_jauge.value = puissance
		Phase.MARIUS:
			_attente -= delta
			if _attente <= 0.0:
				var coup := partie.coup_marius()
				if is_instance_valid(marius):
					marius.geste("interact-right")
				_dire("petanque.soleil" if partie.coup_de_soleil else ("petanque.je_tire" if coup["tir"]
					else "petanque.je_pointe_%d" % randi_range(1, 3)))
				lancer(float(coup["angle"]), float(coup["puissance"]), bool(coup["tir"]))
		Phase.ROULE:
			partie.avancer(delta)
			if not partie.en_mouvement():
				_fin_de_coup()
		Phase.MENE:
			_attente -= delta
			if _attente <= 0.0:
				partie.nouvelle_mene()
				_vider_boules()
				_passer_au_tour()
	_afficher_boules()
	_visee.rotation.y = -angle
	_placer_camera(delta)


func _fin_de_coup() -> void:
	var r := partie.suite()
	if r.is_empty():
		_passer_au_tour()
		return
	var gagnant := int(r["gagnant"])
	_info.text = Textes.t("petanque.mene_nulle") if gagnant < 0 else Textes.t(
		"petanque.mene_toi" if gagnant == Petanque.JOUEUR else "petanque.mene_marius", {"points": r["points"]})
	_dire("petanque.perd_mene" if gagnant == Petanque.JOUEUR else "petanque.gagne_mene")
	_score.text = Textes.t("petanque.score", {"toi": partie.scores[0], "marius": partie.scores[1], "boules": 0, "boules_marius": 0})
	if partie.terminee():
		_terminer_partie()
	else:
		phase = Phase.MENE
		_attente = 3.0


func _terminer_partie() -> void:
	phase = Phase.FIN
	var gagne := partie.scores[Petanque.JOUEUR] > partie.scores[Petanque.MARIUS]
	var fanny := partie.scores[Petanque.JOUEUR if not gagne else Petanque.MARIUS] == 0
	if gagne:
		var somme := enjeu * 2.0 if enjeu > 0.0 else prime()
		EtatJeu.portefeuille.argent += somme
		EtatJeu.portefeuille.change.emit(EtatJeu.argent, somme)
		EtatJeu.incrementer_stat("petanques_gagnees")
		_info.text = Textes.t("petanque.victoire", {"montant": FormatNombres.argent(somme)})
		_dire("petanque.marius_perd")
	else:
		_info.text = Textes.t("petanque.defaite")
		_dire("petanque.marius_gagne")
	enjeu = 0.0
	if fanny:
		var l := _texte_ecran(_ecran, 200, Palette.DANGER)
		l.text = Textes.t("petanque.fanny")
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_terminer(gagne, 4.0)


func _vider_boules() -> void:
	for m in _meshes:
		m.queue_free()
	_meshes.clear()


## Terrain vu de derrière le rond : x du modèle vers la droite de l'écran (donc -x dans le monde).
func _position(p: Vector2, hauteur: float) -> Vector3:
	return Vector3(-p.x, hauteur, p.y)


func _afficher_boules() -> void:
	if phase == Phase.CHOIX:
		return
	while _meshes.size() < partie.boules.size():
		var equipe := int(partie.boules[_meshes.size()]["equipe"])
		var rayon := Petanque.RAYON_COCHONNET if equipe < 0 else Petanque.RAYON_BOULE
		_meshes.append(Construction.sphere(_monde, rayon, Vector3.ZERO, Palette.ACCENT if equipe < 0 else COULEURS[equipe]))
	for i in _meshes.size():
		var b := partie.boules[i]
		var rayon := Petanque.RAYON_COCHONNET if int(b["equipe"]) < 0 else Petanque.RAYON_BOULE
		_meshes[i].visible = not b["morte"]
		var vol := float(b["vol"])
		if vol > 0.0:
			var t := 1.0 - vol / float(b["duree_vol"])
			var depart := _position(b["depart"], 1.0)
			_meshes[i].position = depart.lerp(_position(b["pos"], rayon), t) + Vector3(0, sin(t * PI) * 1.6, 0)
		else:
			_meshes[i].position = _position(b["pos"], rayon + 0.03)


## Derrière le rond pour viser ; au-dessus du cochonnet quand les boules roulent.
func _placer_camera(delta: float) -> void:
	var cible := Vector3(0, 0, 5.5)
	var place := Vector3(0, 2.6, -2.6)
	if phase in [Phase.ROULE, Phase.MENE, Phase.FIN]:
		cible = _position(partie.cochonnet(), 0.0)
		place = cible + Vector3(0, 3.4, -2.6)
	var f := 1.0 - exp(-4.0 * delta)
	_camera.position = _camera.position.lerp(place, f)
	_camera.look_at(terrain + cible)


func entree(event: InputEvent) -> void:
	if phase != Phase.VISE and phase != Phase.DOSE:
		return
	if event is InputEventMouseMotion:
		angle = clampf(angle + (event as InputEventMouseMotion).relative.x * SOURIS_VISEE, -0.7, 0.7)
		return
	var appui := false
	var relache := false
	if event is InputEventKey and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code == KEY_T and event.is_pressed():
			changer_mode()
		elif code == KEY_SPACE or event.is_action("interagir"):
			appui = event.is_pressed()
			relache = not event.is_pressed()
	elif event is InputEventMouseButton:
		var bouton := (event as InputEventMouseButton).button_index
		if bouton == MOUSE_BUTTON_RIGHT and event.is_pressed():
			changer_mode()
		elif bouton == MOUSE_BUTTON_LEFT:
			appui = event.is_pressed()
			relache = not event.is_pressed()
	if appui and phase == Phase.VISE:
		get_viewport().set_input_as_handled()
		phase = Phase.DOSE
		puissance = 0.0
		_sens = 1.0
		_jauge.value = 0.0
		_jauge.visible = true
	elif relache and phase == Phase.DOSE:
		get_viewport().set_input_as_handled()
		lancer(angle, puissance, tir)


## Rend la mise si on abandonne avant la fin du premier point, puis la vue au joueur.
func _quitter() -> void:
	if enjeu > 0.0 and partie.scores[0] + partie.scores[1] == 0:
		EtatJeu.portefeuille.argent += enjeu
		EtatJeu.portefeuille.change.emit(EtatJeu.argent, enjeu)
	enjeu = 0.0
	Input.mouse_mode = Parametres.mode_souris_jeu()
	if joueur != null and is_instance_valid(joueur):
		joueur.attendre_relachement = true
		joueur.camera.make_current()
