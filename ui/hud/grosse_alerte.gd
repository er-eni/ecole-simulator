class_name GrosseAlerte
extends CanvasLayer
## Message énorme au milieu de l'écran, qui disparaît tout seul.


static func afficher(parent: Node, texte: String, duree: float) -> GrosseAlerte:
	var alerte := GrosseAlerte.new()
	alerte.layer = 45
	parent.add_child(alerte)
	var l := StyleJeu.label(texte, 84, Palette.ACCENT, true)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_outline_color", Color(0.25, 0.12, 0.02))
	l.add_theme_constant_override("outline_size", 20)
	alerte.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2(0.3, 0.3)
	var tw := alerte.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(duree - 0.6, 0.1))
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(alerte.queue_free)
	return alerte
