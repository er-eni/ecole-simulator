class_name MenuPause
extends CanvasLayer
## Menu pause (Échap) : reprendre, sauvegarder, options rapides, menu principal, quitter.

const SCENE_MENU := "res://ui/menu_principal/menu_principal.tscn"

var _fond: ColorRect
var _panneau_principal: PanelContainer
var _panneau_options: PanelContainer
var _bouton_reprendre: Button
var _lbl_info: Label


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var racine := Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.theme = StyleJeu.theme
	add_child(racine)
	_fond = ColorRect.new()
	_fond.color = Color(0.05, 0.06, 0.1, 0.6)
	_fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.add_child(_fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.add_child(centre)
	_panneau_principal = _construire_principal()
	centre.add_child(_panneau_principal)
	_panneau_options = PanneauOptions.new()
	_panneau_options.ferme.connect(_afficher_principal)
	centre.add_child(_panneau_options)
	visible = false


func _construire_principal() -> PanelContainer:
	var panneau := PanelContainer.new()
	panneau.custom_minimum_size = Vector2(520, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panneau.add_child(vb)
	var titre := StyleJeu.label(Textes.t("pause.titre"), 56, Palette.ACCENT, true)
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(titre)
	_bouton_reprendre = _bouton(vb, Textes.t("pause.reprendre"), fermer)
	var bouton_sauver := _bouton(vb, Textes.t("pause.sauvegarder"), _sur_sauvegarder)
	bouton_sauver.disabled = EtatJeu.emplacement <= 0
	_bouton(vb, Textes.t("pause.options"), _afficher_options)
	_bouton(vb, Textes.t("pause.menu_principal"), _sur_menu_principal)
	_bouton(vb, Textes.t("pause.quitter"), _sur_quitter)
	_lbl_info = StyleJeu.label("", 22, Palette.ACCENT_2)
	_lbl_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_lbl_info)
	return panneau


func _bouton(parent: Control, texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(0, 64)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if visible:
		if _panneau_options.visible:
			_afficher_principal()
		else:
			fermer()
		get_viewport().set_input_as_handled()
	elif not get_tree().paused:
		ouvrir()
		get_viewport().set_input_as_handled()


func ouvrir() -> void:
	visible = true
	_lbl_info.text = ""
	_afficher_principal()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fermer() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Parametres.mode_souris_jeu()


func _afficher_principal() -> void:
	_panneau_options.visible = false
	_panneau_principal.visible = true
	_bouton_reprendre.grab_focus()


func _afficher_options() -> void:
	_panneau_principal.visible = false
	_panneau_options.visible = true


func _sur_sauvegarder() -> void:
	var ok := Sauvegarde.sauvegarder()
	_lbl_info.text = Textes.t("hud.sauvegarde") if ok else Textes.t("hud.sauvegarde_echec")


func _sur_menu_principal() -> void:
	Sauvegarde.quitter_partie()
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_MENU)


func _sur_quitter() -> void:
	Sauvegarde.quitter_partie()
	get_tree().quit()
