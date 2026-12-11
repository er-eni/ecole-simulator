class_name PanneauAdmin
extends CanvasLayer
## Panneau de l'administrateur (F2, en ligne seulement) : liste des joueurs, argent, niveau d'école,
## suppression d'un compte. Chaque action part au serveur, qui vérifie que le compte est bien administrateur.

const MONTANTS: Array[float] = [10_000.0, 1_000_000.0, 100_000_000.0]
const MONTANT_RETRAIT: float = 10_000.0

var _liste: VBoxContainer
var _actions: VBoxContainer
var _etat: Label
var _joueurs: Array[Dictionary] = []
var _choisi: String = ""
var _suppression_armee: bool = false


func _ready() -> void:
	layer = 85
	process_mode = Node.PROCESS_MODE_ALWAYS
	var racine := Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.theme = StyleJeu.theme
	add_child(racine)
	var panneau := PanelContainer.new()
	panneau.position = Vector2(560, 150)
	racine.add_child(panneau)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panneau.add_child(vb)
	vb.add_child(StyleJeu.label(Textes.t("admin.titre"), 28, Palette.DANGER, true))
	var colonnes := HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 24)
	vb.add_child(colonnes)
	_liste = VBoxContainer.new()
	_liste.custom_minimum_size = Vector2(420, 0)
	_liste.add_theme_constant_override("separation", 6)
	colonnes.add_child(_liste)
	_actions = VBoxContainer.new()
	_actions.custom_minimum_size = Vector2(380, 0)
	_actions.add_theme_constant_override("separation", 6)
	colonnes.add_child(_actions)
	_etat = StyleJeu.label("", 22, Palette.TEXTE_DOUX)
	_etat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etat.custom_minimum_size = Vector2(820, 0)
	vb.add_child(_etat)
	var bas := HBoxContainer.new()
	vb.add_child(bas)
	_bouton(bas, Textes.t("admin.actualiser"), Compte.demander_joueurs)
	_bouton(bas, Textes.t("admin.fermer"), func() -> void: afficher(false))
	Compte.admin_joueurs_recus.connect(_sur_joueurs)
	Compte.admin_ok.connect(_sur_confirmation)
	_reconstruire()
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("admin") and Compte.est_admin:
		afficher(not visible)
		get_viewport().set_input_as_handled()


func afficher(oui: bool) -> void:
	visible = oui
	if oui:
		_suppression_armee = false
		Compte.demander_joueurs()
	if not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if oui else Parametres.mode_souris_jeu()


func _sur_joueurs(liste: Array) -> void:
	_joueurs = []
	for e: Variant in liste:
		_joueurs.append(e)
	_reconstruire()


func _sur_confirmation(action: String, nom: String, livre: bool) -> void:
	match action:
		"ordre":
			_etat.text = Textes.t("admin.livre" if livre else "admin.en_attente", {"nom": nom})
		"supprimer":
			_etat.text = Textes.t("admin.supprime", {"nom": nom})
			_choisi = ""
			Compte.demander_joueurs()
		"erreur":
			_etat.text = Textes.t("admin.erreur", {"raison": nom})   # « nom » porte ici le texte du refus


func _reconstruire() -> void:
	for n in _liste.get_children():
		n.queue_free()
	var trouve := false
	for j in _joueurs:
		var nom := str(j["nom"])
		trouve = trouve or nom == _choisi
		var jours := int((Time.get_unix_time_from_system() * 1000.0 - float(j["activite"])) / 86_400_000.0)
		var ecole := str(DonneesEcoles.ECOLES[str(j["ecole"])]["nom"]) if DonneesEcoles.ECOLES.has(str(j["ecole"])) else "-"
		var etat := Textes.t("admin.en_ligne") if bool(j["en_ligne"]) else Textes.t("admin.hors_ligne", {"jours": maxi(jours, 0)})
		var texte := Textes.t("admin.joueur", {"nom": nom, "ecole": ecole, "etat": etat})
		if bool(j["admin"]):
			texte += Textes.t("admin.admin")
		var b := _bouton(_liste, texte, func() -> void:
			_choisi = nom
			_suppression_armee = false
			_reconstruire())
		b.toggle_mode = true
		b.button_pressed = nom == _choisi
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not trouve:
		_choisi = ""
	_reconstruire_actions()


func _reconstruire_actions() -> void:
	for n in _actions.get_children():
		n.queue_free()
	if _choisi == "":
		_actions.add_child(StyleJeu.label(Textes.t("admin.choisir"), 22, Palette.TEXTE_DOUX))
		return
	var cible := _choisi
	for montant in MONTANTS:
		_bouton(_actions, Textes.t("admin.argent", {"montant": FormatNombres.argent_compact(montant)}),
			func() -> void: Compte.donner_ordre(cible, Protocole.ordre_argent(montant)))
	_bouton(_actions, Textes.t("admin.retirer", {"montant": FormatNombres.argent_compact(MONTANT_RETRAIT)}),
		func() -> void: Compte.donner_ordre(cible, Protocole.ordre_argent(-MONTANT_RETRAIT)))
	for id_ecole: String in DonneesEcoles.ORDRE:
		_bouton(_actions, Textes.t("admin.ecole", {"ville": str(DonneesEcoles.ECOLES[id_ecole]["nom"])}),
			func() -> void: Compte.donner_ordre(cible, Protocole.ordre_ecole(id_ecole)))
	var suppr := _bouton(_actions, Textes.t("admin.confirmer", {"nom": cible}) if _suppression_armee else Textes.t("admin.supprimer"),
		func() -> void:
			if _suppression_armee:
				_suppression_armee = false
				Compte.supprimer_joueur(cible)
			else:
				_suppression_armee = true
				_reconstruire_actions())
	suppr.add_theme_color_override("font_color", Palette.DANGER)


func _bouton(parent: Control, texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.add_theme_font_size_override("font_size", 22)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b