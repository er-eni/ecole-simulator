class_name EcranAssomme
extends CanvasLayer
## L'écran quand un autre joueur m'a écrasé ou touché d'une balle : des taches de sang sur tout l'écran,
## « Vous êtes assommé(e) ! », qui m'a eu, et le temps avant le réveil. Pas de son : tout passe par le visuel.

const NB_TACHES := 26

var _fond: Control
var _compte: Label
var _reste: float = 0.0
var _duree: float = 1.0
var _taches: Array[Dictionary] = []


## « mode » : "voiture" ou "balle" ; « duree » en secondes.
func montrer(par: String, mode: String, duree: float) -> void:
	layer = 80
	_duree = maxf(duree, 0.1)
	_reste = _duree
	var hasard := RandomNumberGenerator.new()
	hasard.randomize()
	for i in NB_TACHES:
		# Plus de taches vers les bords qu'au centre, pour qu'on voie encore un peu devant soi.
		var bord := hasard.randf() < 0.7
		var position_tache := Vector2(hasard.randf(), hasard.randf())
		if bord:
			position_tache = position_tache.lerp(Vector2(roundf(hasard.randf()), roundf(hasard.randf())), 0.55)
		var gouttes: Array[Vector3] = []
		for k in hasard.randi_range(4, 9):
			gouttes.append(Vector3(hasard.randf_range(-1.0, 1.0), hasard.randf_range(-1.0, 1.0), hasard.randf_range(0.12, 0.4)))
		_taches.append({"pos": position_tache, "rayon": hasard.randf_range(28.0, 95.0), "gouttes": gouttes,
			"coulure": hasard.randf_range(30.0, 220.0) if hasard.randf() < 0.55 else 0.0})
	_fond = Control.new()
	_fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fond.draw.connect(_dessiner)
	add_child(_fond)
	var centre := VBoxContainer.new()
	centre.set_anchors_preset(Control.PRESET_CENTER)
	centre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	centre.grow_vertical = Control.GROW_DIRECTION_BOTH
	centre.alignment = BoxContainer.ALIGNMENT_CENTER
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	for ligne: Array in [[Textes.t("pvp.titre"), 72, Color.WHITE],
			[Textes.t("pvp.voiture" if mode == "voiture" else "pvp.balle", {"nom": par}), 40, Color(1.0, 0.86, 0.82)]]:
		var l := StyleJeu.label(str(ligne[0]), int(ligne[1]), ligne[2] as Color, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color(0.25, 0.0, 0.02, 0.95))
		l.add_theme_constant_override("outline_size", 12)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		centre.add_child(l)
	_compte = StyleJeu.label("", 30, Palette.TEXTE_DOUX, true)
	_compte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(_compte)
	_fond.modulate.a = 0.0
	create_tween().tween_property(_fond, "modulate:a", 1.0, 0.12)
	_actualiser()


func _process(delta: float) -> void:
	_reste -= delta
	if _reste <= 0.0:
		queue_free()
		return
	_actualiser()
	# Le sang s'efface doucement avant le réveil.
	if _reste < 0.8:
		_fond.modulate.a = _reste / 0.8
		for enfant in get_children():
			if enfant is Control and enfant != _fond:
				(enfant as Control).modulate.a = _reste / 0.8


func _actualiser() -> void:
	_compte.text = Textes.t("pvp.reveil", {"secondes": ceili(_reste)})


func _dessiner() -> void:
	var taille := _fond.size
	# Voile rouge sombre sur tout l'écran.
	_fond.draw_rect(Rect2(Vector2.ZERO, taille), Color(0.35, 0.0, 0.02, 0.38))
	for t: Dictionary in _taches:
		var centre: Vector2 = (t["pos"] as Vector2) * taille
		var rayon: float = t["rayon"]
		_fond.draw_circle(centre, rayon, Color(0.55, 0.02, 0.05, 0.82))
		_fond.draw_circle(centre, rayon * 0.62, Color(0.4, 0.0, 0.03, 0.9))
		for g: Vector3 in t["gouttes"]:
			var point := centre + Vector2(g.x, g.y).normalized() * rayon * (0.9 + absf(g.x) * 0.6)
			_fond.draw_circle(point, rayon * g.z, Color(0.5, 0.02, 0.05, 0.85))
		var coulure: float = t["coulure"]
		if coulure > 0.0:
			var largeur := maxf(rayon * 0.16, 5.0)
			_fond.draw_rect(Rect2(centre + Vector2(-largeur * 0.5, 0.0), Vector2(largeur, coulure)), Color(0.5, 0.02, 0.05, 0.85))
			_fond.draw_circle(centre + Vector2(0.0, coulure), largeur * 0.8, Color(0.5, 0.02, 0.05, 0.85))