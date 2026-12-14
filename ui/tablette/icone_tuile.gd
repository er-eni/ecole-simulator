class_name IconeTuile
extends Control
## Petit pictogramme dessiné d'une tuile de la tablette (la police n'a pas d'icônes).

const TAILLE := 76.0
const TRAIT := 6.0

var id: String
var couleur: Color = Palette.TEXTE


func _init(p_id: String = "") -> void:
	id = p_id
	custom_minimum_size = Vector2(TAILLE, TAILLE)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	match id:
		"acheter":   # un chariot
			draw_polyline(PackedVector2Array([Vector2(6, 10), Vector2(17, 10), Vector2(27, 50), Vector2(62, 50), Vector2(71, 22), Vector2(22, 22)]), couleur, TRAIT, true)
			draw_circle(Vector2(32, 64), 6.0, couleur)
			draw_circle(Vector2(57, 64), 6.0, couleur)
		"equipe":   # deux personnes
			draw_arc(Vector2(28, 24), 11.0, 0.0, TAU, 24, couleur, TRAIT, true)
			draw_arc(Vector2(28, 66), 22.0, PI, TAU, 24, couleur, TRAIT, true)
			draw_arc(Vector2(55, 29), 8.0, 0.0, TAU, 24, couleur, TRAIT, true)
			draw_arc(Vector2(55, 66), 17.0, PI * 1.35, TAU, 16, couleur, TRAIT, true)
		"ameliorer":   # une flèche qui monte dans un rond
			draw_arc(Vector2(38, 38), 31.0, 0.0, TAU, 40, couleur, TRAIT, true)
			draw_line(Vector2(38, 56), Vector2(38, 23), couleur, TRAIT, true)
			draw_polyline(PackedVector2Array([Vector2(24, 36), Vector2(38, 21), Vector2(52, 36)]), couleur, TRAIT, true)
		"decor":   # une palette de peintre
			draw_arc(Vector2(38, 38), 31.0, 0.6, TAU - 0.1, 40, couleur, TRAIT, true)
			draw_arc(Vector2(60, 52), 11.0, PI * 0.55, PI * 1.6, 16, couleur, TRAIT, true)
			for p: Vector2 in [Vector2(23, 30), Vector2(38, 21), Vector2(54, 29), Vector2(25, 50)]:
				draw_circle(p, 5.0, couleur)
		"renaissance":   # une flèche qui fait le tour
			draw_arc(Vector2(38, 38), 28.0, -0.35, TAU - 1.35, 40, couleur, TRAIT, true)
			draw_colored_polygon(PackedVector2Array([Vector2(44, 2), Vector2(62, 15), Vector2(42, 23)]), couleur)
		"infos":   # des barres de statistiques
			draw_rect(Rect2(10, 42, 12, 26), couleur)
			draw_rect(Rect2(32, 10, 12, 58), couleur)
			draw_rect(Rect2(54, 28, 12, 40), couleur)
