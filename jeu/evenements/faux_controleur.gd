class_name FauxControleur
extends Node3D
## Un « inspecteur » à la toque ridicule me court après pour un contrôle inopiné : une question absurde, trois réponses.
## Bonne réponse : il repart déçu. Mauvaise : petite amende. Pot-de-vin : il est content. Si je le sème pendant toute la durée,
## il m'envoie une amende pour refus de contrôle.

signal termine(issue: String)

const BONNES_REPONSES: Array[int] = [1, 0, 2, 1]

var joueur: Joueur
var _perso: Personnage
var _temps: float = 0.0
var _repath: float = 0.0
var _dialogue: CanvasLayer
var _en_dialogue: bool = false
var _parti: bool = false


static func creer(parent: Node3D, p_joueur: Joueur) -> FauxControleur:
	var c := FauxControleur.new()
	c.joueur = p_joueur
	parent.add_child(c)
	c._construire()
	return c


func _construire() -> void:
	var a := randf() * TAU
	var depart := joueur.global_position + Vector3(sin(a), 0.0, cos(a)) * 28.0
	depart.y = 0.0
	_perso = Personnage.creer(self, depart, "character-male-a")
	_perso.mettre_toque()
	Construction.boite(_perso, Vector3(0.3, 0.4, 0.04), Vector3(0.26, 0.9, 0.22), Color(0.95, 0.95, 0.9))   # presse-papiers
	_perso.afficher_bulle(Textes.t("controleur.bulle"), Palette.ACCENT)


func _process(delta: float) -> void:
	if _parti or _en_dialogue:
		return
	_temps += delta
	if _temps >= Equilibrage.CONTROLEUR_DUREE_S:
		_refus()
		return
	_repath -= delta
	var vers := joueur.global_position - _perso.global_position
	vers.y = 0.0
	if vers.length() > 2.6:
		if _repath <= 0.0:
			_repath = 0.4
			_perso.aller([joueur.global_position] as Array[Vector3], 3.6)
	elif _peut_interroger():
		_perso.arreter()
		_interroger()
	else:
		_perso.arreter()
		_perso.orienter_vers(joueur.global_position)


func _peut_interroger() -> bool:
	return joueur.controles_actifs and Voiture.en_cours() == null and not Tablette.ouverte and not get_tree().paused


func _interroger() -> void:
	_en_dialogue = true
	var q := randi() % BONNES_REPONSES.size()
	joueur.controles_actifs = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_dialogue = CanvasLayer.new()
	_dialogue.layer = 46
	add_child(_dialogue)
	var racine := Control.new()
	racine.theme = StyleJeu.theme
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialogue.add_child(racine)
	var fond := ColorRect.new()
	fond.color = Color(0.05, 0.06, 0.1, 0.5)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.add_child(fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.add_child(centre)
	var panneau := PanelContainer.new()
	panneau.custom_minimum_size = Vector2(760, 0)
	panneau.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.FOND_SOMBRE, 30, 28, Palette.ACCENT))
	centre.add_child(panneau)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panneau.add_child(vb)
	vb.add_child(StyleJeu.label(Textes.t("controleur.titre"), 38, Palette.ACCENT, true))
	var question := StyleJeu.label(Textes.t("controleur.q_%d" % q), 28, Palette.TEXTE)
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(question)
	for r in 3:
		var b := Button.new()
		b.text = Textes.t("controleur.r_%d_%d" % [q, r])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 54)
		b.pressed.connect(_repondre.bind(r == BONNES_REPONSES[q]))
		vb.add_child(b)
	var pot := Button.new()
	pot.text = Textes.t("controleur.pot_de_vin", {"prix": int(Equilibrage.CONTROLEUR_POT_DE_VIN)})
	pot.focus_mode = Control.FOCUS_NONE
	pot.custom_minimum_size = Vector2(0, 54)
	pot.disabled = not EtatJeu.portefeuille.peut_payer(Equilibrage.CONTROLEUR_POT_DE_VIN)
	pot.pressed.connect(_corrompre)
	vb.add_child(pot)


func _fermer_dialogue() -> void:
	_en_dialogue = false
	if is_instance_valid(_dialogue):
		_dialogue.queue_free()
	if is_instance_valid(joueur):
		joueur.controles_actifs = true
	Input.mouse_mode = Parametres.mode_souris_jeu()


func _repondre(juste: bool) -> void:
	_fermer_dialogue()
	if juste:
		_perso.afficher_bulle(Textes.t("controleur.decu"), Palette.ACCENT_2)
		_partir("reussi")
	else:
		var amende := EtatJeu.telephone.prelever(Equilibrage.CONTROLEUR_MAUVAISE_REPONSE)
		_perso.afficher_bulle(Textes.t("controleur.faux"), Palette.DANGER)
		Bandeau.afficher(self, Textes.t("controleur.amende_titre"), Textes.t("controleur.amende", {"montant": int(amende)}), Palette.DANGER)
		_partir("amende")


func _corrompre() -> void:
	if not EtatJeu.portefeuille.depenser(Equilibrage.CONTROLEUR_POT_DE_VIN):
		return
	_fermer_dialogue()
	_perso.afficher_bulle(Textes.t("controleur.content"), Palette.ARGENT)
	_partir("pot_de_vin")


func _refus() -> void:
	var amende := EtatJeu.telephone.prelever(Equilibrage.CONTROLEUR_AMENDE)
	Bandeau.afficher(self, Textes.t("controleur.refus_titre"), Textes.t("controleur.refus", {"montant": int(amende)}), Palette.DANGER)
	_partir("refus")


func _partir(issue: String) -> void:
	if _parti:
		return
	_parti = true
	var sortie := _perso.global_position + (_perso.global_position - joueur.global_position).normalized() * 60.0
	sortie.y = 0.0
	_perso.aller([sortie] as Array[Vector3], 3.4)
	termine.emit(issue)
	Compte.envoyer_contrat_fin("controleur")
	get_tree().create_timer(18.0).timeout.connect(queue_free)


func _exit_tree() -> void:
	if _en_dialogue and is_instance_valid(joueur):
		joueur.controles_actifs = true
		Input.mouse_mode = Parametres.mode_souris_jeu()
