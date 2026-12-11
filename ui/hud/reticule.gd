class_name Reticule
extends Control
## Réticule central : point au repos, anneau quand on vise un objet interactif,
## jauge circulaire pendant un maintien, rouge si l'action est impossible.

var survol: bool = false
var bloque: bool = false
## Progression du maintien (0..1), négatif = pas de jauge.
var progression: float = -1.0

var _rayon: float = 3.0
var _secousse: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func secouer() -> void:
	_secousse = 1.0


func _process(delta: float) -> void:
	var cible := 13.0 if survol else 3.0
	_rayon = lerpf(_rayon, cible, 1.0 - exp(-20.0 * delta))
	_secousse = maxf(_secousse - delta * 3.0, 0.0)
	queue_redraw()


func _draw() -> void:
	var centre := size * 0.5
	if _secousse > 0.0:
		centre.x += sin(_secousse * 40.0) * 8.0 * _secousse
	var couleur := Palette.DANGER if bloque else (Palette.ACCENT if survol else Color(1, 1, 1, 0.9))
	var ombre := Color(0, 0, 0, 0.45)
	if survol:
		draw_arc(centre, _rayon, 0.0, TAU, 48, ombre, 6.0, true)
		draw_arc(centre, _rayon, 0.0, TAU, 48, couleur, 3.0, true)
		draw_circle(centre, 2.5, couleur)
	else:
		draw_circle(centre, _rayon + 1.5, ombre)
		draw_circle(centre, _rayon, couleur)
	if progression >= 0.0:
		var r := 30.0
		draw_arc(centre, r, 0.0, TAU, 64, Color(0, 0, 0, 0.45), 9.0, true)
		draw_arc(centre, r, -PI * 0.5, -PI * 0.5 + TAU * progression, 64, Palette.ACCENT, 7.0, true)
