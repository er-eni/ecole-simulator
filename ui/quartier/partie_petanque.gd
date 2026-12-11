class_name PartiePetanque
extends MiniJeu
## La partie contre Marius, jouée sur le terrain en 3D (règles dans core/petanque.gd).
## Viser : souris ou flèches. Maintenir Espace ou le clic pour doser, relâcher pour lancer.
## T ou clic droit : pointer ou tirer.
## En ligne, la même partie se joue à deux (« duo ») : chaque joueur lance à son tour sur son écran ; le coup est
## relayé par le serveur et rejoué chez l'adversaire, dont l'état final des boules corrige les petits écarts.

enum Phase { CHOIX, VISE, DOSE, ROULE, MARIUS, MENE, FIN }

const COULEURS: Array[Color] = [Color(0.2, 0.45, 0.95), Color(0.95, 0.35, 0.2)]
const VITESSE_VISEE := 0.35     # rad/s aux flèches
const SOURIS_VISEE := 0.0012    # rad par pixel
const VITESSE_JAUGE := 0.75     # allers (0..1) par seconde

## Rond de lancer (monde) et adversaire, fournis par le quartier.
var terrain: Vector3
## Rotation du terrain (le quartier est tourné en ligne).
var lacet: float = 0.0
var marius: Personnage
var modele: ModeleEcole
var partie := Petanque.new()
var phase: Phase = Phase.CHOIX
var angle: float = 0.0
var puissance: float = 0.0
var tir: bool = false
var enjeu: float = 0.0
## Partie à deux : nom de l'adversaire, mon équipe (0 = celui qui a lancé le défi), graine commune, mise de chacun.
var duo: bool = false
var adversaire: String = ""
var mon_equipe: int = 0
var graine: int = 0
var mise_duo: float = 0.0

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
var _case_mise: CheckButton
## Messages reçus de l'adversaire, dans l'ordre (coups et états des boules).
var _file_duel: Array[Dictionary] = []
var _lance_par_moi: bool = false
var _attente_etat: float = 0.0
var _attente_verdict: float = 0.0
var _verdict_recu: bool = false


func construire() -> void:
	panneau.visible = false
	_construire_monde()
	_construire_ecran()
	tree_exiting.connect(_quitter)
	if duo:
		_demarrer_duo()


func _construire_monde() -> void:
	_monde = Node3D.new()
	_monde.position = terrain
	_monde.rotation.y = lacet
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
	if not duo:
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
	if Compte.en_ligne_actif():
		_construire_defis(vb)


## En ligne : un bouton par joueur connecté pour le défier, avec ou sans mise.
func _construire_defis(vb: VBoxContainer) -> void:
	var autres: Array[String] = []
	for p: Dictionary in Compte.parcelles:
		if bool(p["en_ligne"]) and str(p["nom"]) != Compte.nom:
			autres.append(str(p["nom"]))
	if autres.is_empty():
		vb.add_child(StyleJeu.label(Textes.t("petanque.sans_joueur"), 22, Palette.TEXTE_DOUX))
		return
	_case_mise = CheckButton.new()
	_case_mise.text = Textes.t("petanque.mise_duo", {"montant": FormatNombres.argent(mise_proposee())})
	_case_mise.disabled = not EtatJeu.portefeuille.peut_payer(mise_proposee())
	vb.add_child(_case_mise)
	for nom in autres:
		var b := Button.new()
		b.text = Textes.t("petanque.defier", {"nom": nom})
		b.pressed.connect(defier.bind(nom))
		vb.add_child(b)


## Envoie le défi puis ferme la fenêtre : la suite (réponse, début de partie) est gérée par DefisPetanque.
func defier(nom: String) -> void:
	if phase != Phase.CHOIX:
		return
	var mise := mise_proposee() if _case_mise != null and _case_mise.button_pressed else 0.0
	Compte.envoyer_duel(Protocole.message_defi(nom, mise))
	annuler()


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


## Début d'une partie à deux : mise payée, graine commune, c'est l'équipe 0 qui engage.
func _demarrer_duo() -> void:
	partie.regler_graine(graine)
	if mise_duo > 0.0:
		if not EtatJeu.depenser(mise_duo):
			# Plus assez d'argent (dépensé entre le défi et la réponse) : on s'en va, la partie sera annulée.
			enjeu = 0.0
			Compte.envoyer_duel(Protocole.message_petanque_quitter())
			phase = Phase.FIN
			_info.text = Textes.t("petanque.pas_assez")
			_terminer(false, 3.0, true)
			return
		enjeu = mise_duo
	Compte.duel_message.connect(_sur_duel)
	Input.mouse_mode = Parametres.mode_souris_jeu()
	EtatJeu.incrementer_stat("petanques_jouees")
	_bulle.text = Textes.t("petanque.tes_boules_%d" % mon_equipe)
	_passer_au_tour()


func _dire(cle: String) -> void:
	if not duo:
		_bulle.text = Textes.t(cle)


func _texte_score(boules: bool = true) -> String:
	if duo:
		var autre := 1 - mon_equipe
		return Textes.t("petanque.score_duo", {"toi": partie.scores[mon_equipe], "nom": adversaire, "autre": partie.scores[autre],
			"boules": partie.restantes[mon_equipe] if boules else 0, "boules_autre": partie.restantes[autre] if boules else 0})
	return Textes.t("petanque.score", {"toi": partie.scores[0], "marius": partie.scores[1],
		"boules": partie.restantes[0] if boules else 0, "boules_marius": partie.restantes[1] if boules else 0})


func _mon_tour() -> bool:
	return partie.tour == (mon_equipe if duo else Petanque.JOUEUR)


func _passer_au_tour() -> void:
	_score.text = _texte_score()
	_jauge.visible = false
	if _mon_tour():
		phase = Phase.VISE
		var vers := partie.cochonnet()
		angle = atan2(vers.x, vers.y)
		_afficher_mode()
	else:
		phase = Phase.MARIUS
		_attente = 1.4
		_info.text = Textes.t("petanque.a_adversaire", {"nom": adversaire}) if duo else Textes.t("petanque.a_marius")
	_visee.visible = phase == Phase.VISE


func _afficher_mode() -> void:
	_info.text = Textes.t("petanque.mode_tir" if tir else "petanque.mode_pointe")


func changer_mode() -> void:
	tir = not tir
	if phase == Phase.VISE:
		_afficher_mode()


func lancer(p_angle: float, p_puissance: float, p_tir: bool, distant: bool = false) -> void:
	if partie.lancer(p_angle, p_puissance, p_tir):
		phase = Phase.ROULE
		_visee.visible = false
		_jauge.visible = false
		_info.text = " "
		if duo:
			_lance_par_moi = not distant
			_attente_etat = 0.0
			if not distant:
				Compte.envoyer_duel(Protocole.message_petanque_coup(p_angle, p_puissance, p_tir))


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
			if duo:
				_attendre_coup_adversaire()
				_afficher_boules()
				_visee.rotation.y = -angle
				_placer_camera(delta)
				return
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
			if not partie.en_mouvement() and _coup_termine(delta):
				_fin_de_coup()
		Phase.FIN:
			if duo and not _verdict_recu:
				_attente_verdict += delta
				if _attente_verdict >= DonneesReseau.PETANQUE_ATTENTE_VERDICT_S:
					_conclure({"gagnant": -1, "mise": mise_duo, "annule": false, "abandon": false, "litige": true})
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
	var a_moi := gagnant == (mon_equipe if duo else Petanque.JOUEUR)
	if gagnant < 0:
		_info.text = Textes.t("petanque.mene_nulle")
	elif a_moi:
		_info.text = Textes.t("petanque.mene_toi", {"points": r["points"]})
	elif duo:
		_info.text = Textes.t("petanque.mene_adv", {"nom": adversaire, "points": r["points"]})
	else:
		_info.text = Textes.t("petanque.mene_marius", {"points": r["points"]})
	_dire("petanque.perd_mene" if a_moi else "petanque.gagne_mene")
	_score.text = _texte_score(false)
	if partie.terminee():
		_terminer_partie()
	else:
		phase = Phase.MENE
		_attente = 3.0


func _terminer_partie() -> void:
	phase = Phase.FIN
	if duo:
		# Le gain ne se paie qu'au verdict du serveur, quand les deux joueurs sont d'accord sur le score.
		_info.text = Textes.t("petanque.attente_verdict")
		Compte.envoyer_duel(Protocole.message_petanque_fin(partie.scores[0], partie.scores[1]))
		return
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


## --- Partie à deux ---

## Messages de l'adversaire (le serveur les relaie dans l'ordre) : les coups et états attendent leur tour.
func _sur_duel(m: Dictionary) -> void:
	match str(m.get("t", "")):
		"petanque_coup", "petanque_etat":
			_file_duel.append(m)
		"petanque_fin_ok":
			_conclure(Protocole.lire_fin_petanque(m))


## C'est à l'adversaire : on rejoue son coup dès qu'il arrive.
func _attendre_coup_adversaire() -> void:
	for i in _file_duel.size():
		if str(_file_duel[i].get("t", "")) != "petanque_coup":
			continue
		var m: Dictionary = _file_duel.pop_at(i)
		var coup := Protocole.lire_coup(m)
		if not coup.is_empty():
			lancer(float(coup["angle"]), float(coup["puissance"]), bool(coup["tir"]), true)
		return


## Les boules se sont arrêtées : peut-on passer à la suite ? Mon coup : j'envoie l'état final. Coup de l'adversaire :
## on adopte son état final (il fait foi), en l'attendant quelques secondes au plus.
func _coup_termine(delta: float) -> bool:
	if not duo:
		return true
	if _lance_par_moi:
		Compte.envoyer_duel(Protocole.message_petanque_etat(partie.etat()))
		_lance_par_moi = false
		return true
	for i in _file_duel.size():
		if str(_file_duel[i].get("t", "")) == "petanque_etat":
			var m: Dictionary = _file_duel.pop_at(i)
			var boules := Protocole.lire_etat_boules(m)
			if not boules.is_empty():
				partie.appliquer_etat(boules)
			return true
	_attente_etat += delta
	return _attente_etat >= DonneesReseau.PETANQUE_ATTENTE_ETAT_S


## Verdict du serveur (ou abandon de l'adversaire) : paiement et message final.
func _conclure(verdict: Dictionary) -> void:
	if _verdict_recu:
		return
	_verdict_recu = true
	phase = Phase.FIN
	_visee.visible = false
	_jauge.visible = false
	var somme := 0.0
	var gagne := false
	if bool(verdict["annule"]) or bool(verdict["litige"]) or int(verdict["gagnant"]) < 0:
		_rendre_la_mise()
		_info.text = Textes.t("petanque.litige" if bool(verdict["litige"]) else "petanque.annulee")
	elif int(verdict["gagnant"]) == mon_equipe:
		gagne = true
		somme = enjeu * 2.0
		if somme > 0.0:
			EtatJeu.portefeuille.argent += somme
			EtatJeu.portefeuille.change.emit(EtatJeu.argent, somme)
		EtatJeu.incrementer_stat("petanques_gagnees")
		if bool(verdict["abandon"]):
			_info.text = Textes.t("petanque.adversaire_parti", {"nom": adversaire})
		elif somme > 0.0:
			_info.text = Textes.t("petanque.victoire", {"montant": FormatNombres.argent(somme)})
		else:
			_info.text = Textes.t("petanque.victoire_honneur", {"nom": adversaire})
	else:
		_info.text = Textes.t("petanque.defaite_duo", {"nom": adversaire})
	enjeu = 0.0
	_terminer(gagne, 4.0)


func _rendre_la_mise() -> void:
	if enjeu > 0.0:
		EtatJeu.portefeuille.argent += enjeu
		EtatJeu.portefeuille.change.emit(EtatJeu.argent, enjeu)
	enjeu = 0.0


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
	_camera.look_at(_monde.to_global(cible))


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
	if duo:
		if Compte.duel_message.is_connected(_sur_duel):
			Compte.duel_message.disconnect(_sur_duel)
		if not _verdict_recu and phase != Phase.FIN:
			# Je quitte en cours de route : si personne n'a encore lancé, la partie est annulée (mise rendue),
			# sinon c'est un forfait (la mise est perdue).
			Compte.envoyer_duel(Protocole.message_petanque_quitter())
			if partie.boules.size() <= 1:
				_rendre_la_mise()
	elif enjeu > 0.0 and partie.scores[0] + partie.scores[1] == 0:
		EtatJeu.portefeuille.argent += enjeu
		EtatJeu.portefeuille.change.emit(EtatJeu.argent, enjeu)
	enjeu = 0.0
	Input.mouse_mode = Parametres.mode_souris_jeu()
	if joueur != null and is_instance_valid(joueur):
		joueur.attendre_relachement = true
		joueur.camera.make_current()
