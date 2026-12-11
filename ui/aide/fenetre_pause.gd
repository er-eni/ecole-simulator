class_name FenetrePause
extends CanvasLayer
## Base des fenêtres qui mettent le jeu en pause (fiche « Nouveau ! », choix d'une carte).

signal fermee

var panneau: PanelContainer
var contenu: VBoxContainer


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var racine := Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.theme = StyleJeu.theme
	add_child(racine)
	var voile := ColorRect.new()
	voile.color = Color(0.05, 0.04, 0.1, 0.65)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.add_child(centre)
	panneau = PanelContainer.new()
	panneau.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.PANNEAU, 24, 30, Palette.ACCENT))
	centre.add_child(panneau)
	contenu = VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 20)
	panneau.add_child(contenu)
	construire()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panneau.scale = Vector2(0.7, 0.7)
	panneau.pivot_offset = Vector2(450, 250)
	panneau.create_tween().tween_property(panneau, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## À redéfinir.
func construire() -> void:
	pass


## À redéfinir : touches propres à la fenêtre.
func entree(_event: InputEvent) -> void:
	pass


func _input(event: InputEvent) -> void:
	# La fenêtre garde la main : ni tablette, ni menu pause, ni debug par-dessus.
	if event.is_action_pressed("pause") or event.is_action_pressed("tablette") or event.is_action_pressed("debug"):
		get_viewport().set_input_as_handled()
		return
	entree(event)


func texte(t: String, taille: int, couleur: Color = Palette.TEXTE, gras: bool = false) -> Label:
	var l := StyleJeu.label(t, taille, couleur, gras)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenu.add_child(l)
	return l


func fermer() -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = false
	Input.mouse_mode = Parametres.mode_souris_jeu()
	fermee.emit()
	queue_free()
