class_name MiniJeu
extends CanvasLayer
## Base des mini-jeux (réparation, téléphone) : panneau centré, contrôles du joueur suspendus,
## Échap pour annuler. Le jeu continue de tourner pendant le mini-jeu (pas de pause).

signal termine(reussi: bool)

var joueur: Joueur
var panneau: PanelContainer
var contenu: VBoxContainer
var _fini: bool = false


func _ready() -> void:
	layer = 40
	var racine := Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.theme = StyleJeu.theme
	add_child(racine)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(centre)
	panneau = PanelContainer.new()
	panneau.custom_minimum_size = Vector2(820, 0)
	panneau.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.PANNEAU, 24, 26, Palette.ACCENT))
	centre.add_child(panneau)
	contenu = VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 18)
	panneau.add_child(contenu)
	if joueur != null:
		joueur.controles_actifs = false
	construire()
	# Apparition « pop »
	panneau.pivot_offset = panneau.custom_minimum_size * 0.5
	panneau.scale = Vector2(0.6, 0.6)
	panneau.create_tween().tween_property(panneau, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## À redéfinir : construit le contenu du mini-jeu dans « contenu ».
func construire() -> void:
	pass


func _input(event: InputEvent) -> void:
	if _fini:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		annuler()
		return
	if event.is_action_pressed("tablette") or event.is_action_pressed("debug"):
		get_viewport().set_input_as_handled()
		return
	entree(event)


## À redéfinir : gestion des touches du mini-jeu.
func entree(_event: InputEvent) -> void:
	pass


func annuler() -> void:
	_terminer(false, 0.0, true)


## Termine le mini-jeu après un court délai (laisse voir le résultat).
func _terminer(reussi: bool, delai: float = 0.45, annule: bool = false) -> void:
	if _fini:
		return
	_fini = true
	var tw := create_tween()
	tw.tween_interval(delai)
	tw.tween_property(panneau, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func() -> void:
		if joueur != null and is_instance_valid(joueur):
			joueur.controles_actifs = true
		if not annule:
			termine.emit(reussi)
		queue_free())


func secouer() -> void:
	var x := panneau.position.x
	var tw := panneau.create_tween()
	for i in 4:
		tw.tween_property(panneau, "position:x", x + (14.0 if i % 2 == 0 else -14.0), 0.04)
	tw.tween_property(panneau, "position:x", x, 0.04)


func titre(texte: String, couleur: Color = Palette.ACCENT) -> Label:
	var l := StyleJeu.label(texte, 44, couleur, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenu.add_child(l)
	return l


func ligne(texte: String, taille: int = 28, couleur: Color = Palette.TEXTE) -> Label:
	var l := StyleJeu.label(texte, taille, couleur)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contenu.add_child(l)
	return l
