class_name InstrumentsVol
extends Control
## Les instruments de bord, dessinés : horizon artificiel, vitesse, altitude, variomètre, cap, manette des gaz,
## position du manche et, en vue cockpit, la planche de bord.

const CIEL := Color(0.28, 0.58, 0.9)
const TERRE := Color(0.55, 0.37, 0.2)
const FOND := Color(0.04, 0.05, 0.09, 0.78)
const TRAIT := Color(0.95, 0.97, 1.0)
const AMBRE := Color(1.0, 0.82, 0.2)
const VERT := Color(0.4, 0.95, 0.55)
const RAYON := 84.0
## Pixels par radian de tangage sur l'horizon artificiel.
const ECHELLE_TANGAGE := 130.0

var vitesse_kmh: float = 0.0
var altitude: float = 0.0
var vario: float = 0.0
var cap_deg: float = 0.0
var tangage: float = 0.0
var roulis: float = 0.0
var gaz: float = 0.0
var manche: Vector2 = Vector2.ZERO
var helico: bool = false
var volets: bool = false
var freins: bool = false
var cockpit: bool = false
var alerte: String = ""
var message: String = ""


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := Vector2(size.x * 0.5, size.y - RAYON - 18.0)
	if cockpit:
		_planche_de_bord()
	_horizon(c)
	_bande(Vector2(c.x - RAYON - 128.0, c.y - 74.0), vitesse_kmh, 20.0, 1.4, Textes.t("vol.vitesse"), false)
	_bande(Vector2(c.x + RAYON + 22.0, c.y - 74.0), altitude, 20.0, 1.2, Textes.t("vol.altitude"), true)
	_boussole(Vector2(c.x, c.y - RAYON - 30.0))
	_texte(Vector2(c.x + RAYON + 136.0, c.y - 52.0), Textes.t("vol.vario"), 16, Palette.TEXTE_DOUX)
	_texte(Vector2(c.x + RAYON + 136.0, c.y - 28.0), "%+.1f" % vario, 24, VERT if vario >= -0.5 else AMBRE)
	if not helico:
		_gaz(Vector2(c.x - RAYON - 168.0, c.y - 74.0))
	_manche(Vector2(c.x + RAYON + 136.0, c.y - 8.0))
	var etats: Array[String] = []
	if volets:
		etats.append(Textes.t("vol.volets"))
	if freins:
		etats.append(Textes.t("vol.freins"))
	if not etats.is_empty():
		_texte(Vector2(c.x - RAYON - 128.0, c.y + 92.0), " · ".join(etats), 20, AMBRE)
	if alerte != "" and int(Time.get_ticks_msec() / 280) % 2 == 0:
		_centre(Vector2(size.x * 0.5, size.y * 0.3), alerte, 52, Palette.DANGER)
	if message != "":
		_centre(Vector2(size.x * 0.5, size.y * 0.38), message, 30, Color.WHITE)


## La planche de bord et les montants de la verrière.
func _planche_de_bord() -> void:
	var h := 2.0 * RAYON + 66.0
	var bas := size.y
	draw_colored_polygon(PackedVector2Array([Vector2(0, bas), Vector2(0, bas - h * 0.55), Vector2(size.x * 0.22, bas - h),
		Vector2(size.x * 0.78, bas - h), Vector2(size.x, bas - h * 0.55), Vector2(size.x, bas)]), Color(0.09, 0.1, 0.13))
	draw_polyline(PackedVector2Array([Vector2(0, bas - h * 0.55), Vector2(size.x * 0.22, bas - h), Vector2(size.x * 0.78, bas - h),
		Vector2(size.x, bas - h * 0.55)]), Color(0.3, 0.33, 0.4), 6.0, true)
	for s: float in [0.0, 1.0]:
		var x := size.x * s
		var dx := (1.0 - s * 2.0) * 70.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + dx * 0.55, 0), Vector2(x + dx * 2.0, bas - h * 0.75),
			Vector2(x, bas - h * 0.5)]), Color(0.11, 0.12, 0.16))


func _horizon(c: Vector2) -> void:
	draw_circle(c, RAYON + 6.0, FOND)
	draw_circle(c, RAYON, CIEL)
	var sens := Vector2(cos(roulis), sin(roulis))
	var bas := Vector2(-sin(roulis), cos(roulis))
	var origine := c + bas * clampf(tangage * ECHELLE_TANGAGE, -RAYON * 1.2, RAYON * 1.2)
	# La partie du disque sous la ligne d'horizon.
	var disque: Array[Vector2] = []
	for i in 48:
		disque.append(c + Vector2.from_angle(TAU * i / 48.0) * RAYON)
	var sol := PackedVector2Array()
	for i in disque.size():
		var a := disque[i]
		var b := disque[(i + 1) % disque.size()]
		var da := (a - origine).dot(bas)
		var db := (b - origine).dot(bas)
		if da >= 0.0:
			sol.append(a)
		if (da >= 0.0) != (db >= 0.0):
			sol.append(a.lerp(b, da / (da - db)))
	if sol.size() >= 3:
		draw_colored_polygon(sol, TERRE)
	for deg: int in [-30, -20, -10, 0, 10, 20, 30]:
		var p := origine - bas * deg_to_rad(float(deg)) * ECHELLE_TANGAGE
		var demi := 34.0 if deg == 0 else (22.0 if deg % 20 == 0 else 14.0)
		if deg == 0:
			demi = RAYON
		if p.distance_to(c) < RAYON - 8.0:
			var long := minf(demi, sqrt(maxf(RAYON * RAYON - p.distance_squared_to(c), 0.0)))
			draw_line(p - sens * long, p + sens * long, TRAIT, 3.0 if deg == 0 else 1.5, true)
	# La maquette de l'appareil, fixe au milieu.
	for s: float in [-1.0, 1.0]:
		draw_line(c + Vector2(s * 46.0, 0), c + Vector2(s * 16.0, 0), AMBRE, 5.0)
		draw_line(c + Vector2(s * 16.0, 0), c + Vector2(s * 16.0, 9.0), AMBRE, 5.0)
	draw_circle(c, 4.0, AMBRE)
	draw_arc(c, RAYON + 3.0, 0.0, TAU, 64, Color(0.35, 0.38, 0.48), 6.0, true)


## Une bande graduée qui défile, avec la valeur en gros au milieu.
func _bande(coin: Vector2, valeur: float, pas: float, echelle: float, titre: String, a_gauche: bool) -> void:
	var taille := Vector2(106.0, 148.0)
	draw_rect(Rect2(coin, taille), FOND)
	var milieu := coin.y + taille.y * 0.5
	var v := floorf(valeur / pas - 4.0) * pas
	while v <= valeur + pas * 5.0:
		var y := milieu - (v - valeur) * echelle
		if v >= 0.0 and y > coin.y + 14.0 and y < coin.y + taille.y - 4.0 and absf(y - milieu) > 20.0:
			var x := coin.x if a_gauche else coin.x + taille.x - 12.0
			draw_line(Vector2(x, y), Vector2(x + 12.0, y), Palette.TEXTE_DOUX, 2.0)
			_texte(Vector2(coin.x + (18.0 if a_gauche else 46.0), y + 6.0), str(int(v)), 16, Palette.TEXTE_DOUX)
		v += pas
	draw_rect(Rect2(coin.x + 4.0, milieu - 19.0, taille.x - 8.0, 38.0), Color(0.0, 0.0, 0.0, 0.85))
	draw_rect(Rect2(coin.x + 4.0, milieu - 19.0, taille.x - 8.0, 38.0), VERT, false, 2.0)
	_centre(Vector2(coin.x + taille.x * 0.5, milieu + 10.0), str(roundi(valeur)), 28, Color.WHITE)
	_centre(Vector2(coin.x + taille.x * 0.5, coin.y - 6.0), titre, 16, Palette.TEXTE_DOUX)


func _boussole(c: Vector2) -> void:
	var demi := 120.0
	draw_rect(Rect2(c.x - demi, c.y - 18.0, demi * 2.0, 32.0), FOND)
	var cles := {0: "vol.nord", 90: "vol.est", 180: "vol.sud", 270: "vol.ouest"}
	for k in 24:
		var deg := k * 15
		var ecart := wrapf(float(deg) - cap_deg, -180.0, 180.0)
		var x := c.x + ecart * 2.2
		if absf(x - c.x) > demi - 12.0:
			continue
		if cles.has(deg):
			_centre(Vector2(x, c.y + 7.0), Textes.t(str(cles[deg])), 22, AMBRE)
		else:
			draw_line(Vector2(x, c.y - 6.0), Vector2(x, c.y + 4.0), Palette.TEXTE_DOUX, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(c.x - 7.0, c.y - 24.0), Vector2(c.x + 7.0, c.y - 24.0), Vector2(c.x, c.y - 14.0)]), AMBRE)


func _gaz(coin: Vector2) -> void:
	var taille := Vector2(26.0, 148.0)
	draw_rect(Rect2(coin, taille), FOND)
	var h := (taille.y - 8.0) * gaz
	draw_rect(Rect2(coin.x + 4.0, coin.y + taille.y - 4.0 - h, taille.x - 8.0, h), VERT if gaz < 0.95 else AMBRE)
	_centre(Vector2(coin.x + 13.0, coin.y - 6.0), Textes.t("vol.gaz"), 16, Palette.TEXTE_DOUX)
	_centre(Vector2(coin.x + 13.0, coin.y + taille.y + 20.0), "%d %%" % roundi(gaz * 100.0), 18, Color.WHITE)


func _manche(coin: Vector2) -> void:
	var taille := Vector2(74.0, 74.0)
	draw_rect(Rect2(coin, taille), FOND)
	var m := coin + taille * 0.5
	draw_line(Vector2(m.x, coin.y + 6.0), Vector2(m.x, coin.y + taille.y - 6.0), Color(1, 1, 1, 0.18), 1.0)
	draw_line(Vector2(coin.x + 6.0, m.y), Vector2(coin.x + taille.x - 6.0, m.y), Color(1, 1, 1, 0.18), 1.0)
	draw_circle(m + manche * 30.0, 6.0, AMBRE)


func _texte(point: Vector2, texte: String, taille: int, couleur: Color) -> void:
	draw_string(StyleJeu.police_noire, point, texte, HORIZONTAL_ALIGNMENT_LEFT, -1.0, taille, couleur)


## Texte centré sur « point », avec un contour sombre pour rester lisible sur le ciel.
func _centre(point: Vector2, texte: String, taille: int, couleur: Color) -> void:
	var largeur := StyleJeu.police_noire.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1.0, taille).x
	var p := point - Vector2(largeur * 0.5, 0.0)
	draw_string_outline(StyleJeu.police_noire, p, texte, HORIZONTAL_ALIGNMENT_LEFT, -1.0, taille, 8, Color(0.04, 0.06, 0.12, 0.9))
	draw_string(StyleJeu.police_noire, p, texte, HORIZONTAL_ALIGNMENT_LEFT, -1.0, taille, couleur)
