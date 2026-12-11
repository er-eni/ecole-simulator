class_name RouletteVue
extends Control
## La roulette dessinée : une roue de 42 cases (18 rouges, 18 noires, 6 vertes) qui tourne, une bille qui part vite
## en sens inverse, ralentit, tombe et rebondit avant de se poser dans la case tirée ; à droite le numéro sorti et
## les derniers numéros. Les règles et les gains restent dans core/casino.gd : ici, seulement l'image.

signal terminee

const RAYON := 150.0
const CENTRE := Vector2(175.0, 170.0)
const TEINTES := {"rouge": Color(0.75, 0.08, 0.12), "noir": Color(0.07, 0.07, 0.09), "vert": Color(0.1, 0.6, 0.28)}
const OR := Color(1.0, 0.82, 0.25)

## Case tirée (-1 : rien n'a été lancé), durée du lancer, historique (le plus récent à la fin).
var case_tiree: int = -1
var duree: float = 4.5
var historique: Array[int] = []

var _temps: float = 0.0
var _etat: int = 0   # 0 : au repos, 1 : la bille tourne, 2 : la bille est posée
var _roue: float = 0.0
var _tours_bille: float = 5.0


func _init() -> void:
	custom_minimum_size = Vector2(900.0, 340.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func lancer(case_: int, d: float) -> void:
	case_tiree = case_
	duree = maxf(d, 0.5)
	_temps = 0.0
	_etat = 1
	_tours_bille = float(randi_range(4, 6))


func en_cours() -> bool:
	return _etat == 1


## Fait avancer la roue (appelé à chaque image par le casino).
func avancer(delta: float) -> void:
	if _etat == 1:
		_temps += delta
		var s := clampf(_temps / duree, 0.0, 1.0)
		_roue += delta * 1.1 * (1.0 - 0.7 * s)
		if _temps >= duree:
			_etat = 2
			historique.append(case_tiree)
			if historique.size() > 10:
				historique.pop_front()
			terminee.emit()
	else:
		_roue += delta * 0.3
	queue_redraw()


## Angle de la bille par rapport à la roue (elle se pose dans la case « case_tiree »), en radians.
func angle_bille_relatif() -> float:
	var pas := TAU / Casino.CASES_ROULETTE
	var cible := (float(case_tiree) + 0.5) * pas
	if _etat != 1:
		return cible
	var s := clampf(_temps / duree, 0.0, 1.0)
	return cible + pow(1.0 - s, 3.0) * _tours_bille * TAU


func _point(angle: float, rayon: float) -> Vector2:
	return CENTRE + Vector2(sin(angle), -cos(angle)) * rayon


func _draw() -> void:
	var pas := TAU / Casino.CASES_ROULETTE
	var police := StyleJeu.police_grasse
	# Cadre en bois, rail doré, piste de la bille
	draw_circle(CENTRE, RAYON + 16.0, Color(0.25, 0.14, 0.08))
	draw_circle(CENTRE, RAYON + 8.0, OR.darkened(0.2))
	draw_circle(CENTRE, RAYON, Color(0.12, 0.09, 0.07))
	# Les cases : un secteur par numéro, avec son numéro écrit dans le sens de la roue
	for i in Casino.CASES_ROULETTE:
		var a0 := _roue + i * pas
		var a1 := a0 + pas
		var sommets := PackedVector2Array([_point(a0, RAYON * 0.56), _point(a0, RAYON * 0.88), _point(a1, RAYON * 0.88), _point(a1, RAYON * 0.56)])
		draw_colored_polygon(sommets, TEINTES[Casino.couleur_roulette(i)])
		draw_line(_point(a0, RAYON * 0.56), _point(a0, RAYON * 0.88), OR.darkened(0.3), 1.5)
		var milieu := a0 + pas * 0.5
		draw_set_transform(_point(milieu, RAYON * 0.77), milieu)
		draw_string(police, Vector2(-9.0, 5.0), str(i), HORIZONTAL_ALIGNMENT_CENTER, 18.0, 13, Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0.0)
	# Le moyeu doré
	draw_circle(CENTRE, RAYON * 0.56, OR.darkened(0.45))
	draw_circle(CENTRE, RAYON * 0.4, OR.darkened(0.15))
	for k in 4:
		var a := _roue + k * PI * 0.5
		draw_line(CENTRE, _point(a, RAYON * 0.5), OR.lightened(0.3), 5.0)
	draw_circle(CENTRE, RAYON * 0.1, OR.lightened(0.4))
	# La bille
	if _etat != 0:
		var rel := angle_bille_relatif()
		var s := clampf(_temps / duree, 0.0, 1.0) if _etat == 1 else 1.0
		var rayon := lerpf(RAYON * 0.94, RAYON * 0.77, smoothstep(0.55, 0.8, s))
		if s > 0.8 and s < 1.0:
			rayon += sin((s - 0.8) * 70.0) * RAYON * 0.03 * (1.0 - s) * 5.0
		var p := _point(_roue + rel, rayon)
		draw_circle(p + Vector2(2.0, 3.0), 7.0, Color(0, 0, 0, 0.4))
		draw_circle(p, 7.0, Color.WHITE)
	# À droite : le numéro sorti et les derniers numéros
	var x0 := 420.0
	draw_string(police, Vector2(x0, 40.0), Textes.t("casino.derniers"), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 24, Palette.TEXTE_DOUX)
	for k in historique.size():
		var n: int = historique[historique.size() - 1 - k]
		var c := Vector2(x0 + 24.0 + k * 46.0, 88.0)
		draw_circle(c, 20.0, TEINTES[Casino.couleur_roulette(n)])
		draw_arc(c, 20.0, 0.0, TAU, 24, OR.darkened(0.3), 2.0)
		draw_string(police, c + Vector2(-20.0, 7.0), str(n), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 20, Color.WHITE)
	if _etat == 2 and case_tiree >= 0:
		var grand := Vector2(x0 + 110.0, 230.0)
		draw_circle(grand, 64.0, TEINTES[Casino.couleur_roulette(case_tiree)])
		draw_arc(grand, 64.0, 0.0, TAU, 40, OR, 5.0)
		draw_string(police, grand + Vector2(-64.0, 24.0), str(case_tiree), HORIZONTAL_ALIGNMENT_CENTER, 128.0, 70, Color.WHITE)