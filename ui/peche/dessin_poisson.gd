class_name DessinPoisson
extends Control
## Un poisson dessiné à plat, aux couleurs de son espèce ; en ombre tant qu'on ne l'a pas attrapé.

var id: String
var connu: bool = true


func _init(p_id: String, taille: Vector2, p_connu: bool = true) -> void:
	id = p_id
	connu = p_connu
	custom_minimum_size = taille
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var donnees: Dictionary = DonneesPoissons.POISSONS[id]
	var couleur: Color = donnees["couleur"] if connu else Color(0.18, 0.2, 0.3)
	var c := size * 0.5
	# L'anguille est longue et fine, le silure massif, la carpe ronde.
	var allonge := 1.0
	var haut := 1.0
	match id:
		"anguille":
			haut = 0.4
		"brochet", "esturgeon", "ablette":
			haut = 0.7
		"carpe", "carpe_doree", "tanche":
			haut = 1.3
		"silure_geant":
			haut = 1.15
			allonge = 1.1
	var demi := Vector2(size.x * 0.34 * allonge, size.y * 0.24 * haut)
	var corps := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		corps.append(c + Vector2(cos(a) * demi.x, sin(a) * demi.y))
	var q := c + Vector2(-demi.x * 0.85, 0)
	draw_colored_polygon(PackedVector2Array([q, q + Vector2(-size.x * 0.14, -demi.y * 1.05), q + Vector2(-size.x * 0.09, 0),
		q + Vector2(-size.x * 0.14, demi.y * 1.05)]), couleur.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-demi.x * 0.35, -demi.y * 0.85), c + Vector2(demi.x * 0.05, -demi.y * 1.55),
		c + Vector2(demi.x * 0.35, -demi.y * 0.85)]), couleur.darkened(0.3))
	draw_colored_polygon(corps, couleur)
	if not connu:
		return
	var ventre := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		ventre.append(c + Vector2(cos(a) * demi.x * 0.9, sin(a) * demi.y * 0.9))
	draw_colored_polygon(ventre, couleur.lightened(0.3))
	var oeil := c + Vector2(demi.x * 0.62, -demi.y * 0.22)
	draw_circle(oeil, maxf(size.y * 0.055, 2.0), Color.WHITE)
	draw_circle(oeil, maxf(size.y * 0.03, 1.2), Color.BLACK)
	draw_line(c + Vector2(demi.x * 0.98, demi.y * 0.18), c + Vector2(demi.x * 0.75, demi.y * 0.25), couleur.darkened(0.5), 2.0)
	match id:
		"silure_geant":
			for s: float in [-1.0, 1.0]:
				draw_line(c + Vector2(demi.x * 0.9, demi.y * 0.2), c + Vector2(demi.x * 1.3, demi.y * (0.2 + s * 0.7)), couleur.lightened(0.2), 2.0)
		"perche":
			for k in 4:
				var x := -demi.x * 0.45 + k * demi.x * 0.28
				draw_line(c + Vector2(x, -demi.y * 0.8), c + Vector2(x, demi.y * 0.3), couleur.darkened(0.45), 3.0)
		"poisson_diplome":
			# La toque et son pompon.
			var t := c + Vector2(demi.x * 0.45, -demi.y * 0.95)
			var l := size.x * 0.13
			draw_colored_polygon(PackedVector2Array([t + Vector2(-l, 0), t + Vector2(0, -l * 0.45), t + Vector2(l, 0), t + Vector2(0, l * 0.45)]),
				Color(0.08, 0.08, 0.1))
			draw_line(t, t + Vector2(l * 0.8, l * 0.7), Palette.ACCENT, 2.0)