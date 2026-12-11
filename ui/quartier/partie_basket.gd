class_name PartieBasket
extends MiniJeu3D
## Concours de paniers. On déplace le cercle de visée (souris ou flèches) et on tire (clic ou
## Espace) : le ballon part exactement là où est le cercle. Cercle vert = panier.

const HAUTEUR_PANIER := 3.05
const RAYON_BALLON := 0.13
const CLAVIER_PX_S := 650.0
const DUREE_VOL := 0.7
const DUREE_CHUTE := 0.35

var partie := Basket.new()
## Point désigné à l'écran (le cercle tremble autour).
var curseur: Vector2

var _ballon: MeshInstance3D
var _anneau: Control
var _vol_s: float = 0.0
var _depart: Vector3
var _arrivee: Vector3
var _chute: Vector3
var _score: Label
var _info: Label


func preparer() -> void:
	# Le curseur du système est caché : seul le cercle compte.
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_ballon = Construction.sphere(monde, RAYON_BALLON, Vector3.ZERO, Color(0.95, 0.5, 0.1))
	_score = texte_ecran(haut, 40, Palette.ACCENT)
	_info = texte_ecran(haut, 36, Color.WHITE)
	texte_ecran(bas, 26, Color.WHITE).text = Textes.t("basket.consigne")
	texte_ecran(bas, 20, Palette.TEXTE_DOUX).text = Textes.t("basket.aide")
	_anneau = Control.new()
	_anneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anneau.draw.connect(_dessiner_anneau)
	ecran.add_child(_anneau)
	curseur = get_viewport().get_visible_rect().size * Vector2(0.5, 0.68)
	_replacer()


## Position du joueur par rapport au panier (vu de dos).
func _place_monde() -> Vector3:
	return Vector3(-partie.place.x, 0, -partie.place.y)


func _replacer() -> void:
	var place := _place_monde()
	var vers := -place.normalized()
	camera.position = place - vers * 1.8 + Vector3(0, 2.3, 0)
	# La caméra ne vise pas pile le panier : il faut le chercher à chaque position.
	var cote := vers.cross(Vector3.UP)
	camera.look_at(monde.to_global(Vector3(0, 2.7 + randf_range(-0.5, 0.3), 0)) + cote * randf_range(-1.1, 1.1))
	_ballon.position = place + vers * 0.5 + Vector3(0, 1.5, 0)


func point_du_panier() -> Vector3:
	return monde.to_global(Vector3(0, HAUTEUR_PANIER, 0))


## Le tir se fait dans le plan vertical du panier, face au joueur.
func _face() -> Vector3:
	var d := point_du_panier() - camera.global_position
	return Vector3(d.x, 0, d.z).normalized()


func point_du_plan(ecart: Vector2) -> Vector3:
	return point_du_panier() + _face().cross(Vector3.UP) * ecart.x + Vector3.UP * ecart.y


## Écart entre le point désigné à l'écran et le panier, en mètres.
func ecart_vise() -> Vector2:
	var origine := camera.project_ray_origin(curseur)
	var rayon := camera.project_ray_normal(curseur)
	var face := _face()
	var avance := rayon.dot(face)
	if avance < 0.01:
		return Vector2(0, -3)
	var touche := origine + rayon * ((point_du_panier() - origine).dot(face) / avance) - point_du_panier()
	return Vector2(touche.dot(face.cross(Vector3.UP)), touche.y)


## Là où partira réellement le ballon : le point désigné plus le tremblement.
func ecart_tir() -> Vector2:
	return ecart_vise() + partie.tremblement()


func _dessiner_anneau() -> void:
	if _vol_s > 0.0 or partie.terminee():
		return
	var ecart := ecart_tir()
	var centre := camera.unproject_position(point_du_plan(ecart))
	var rayon := maxf(centre.distance_to(camera.unproject_position(point_du_plan(ecart + Vector2(RAYON_BALLON * 1.6, 0)))), 18.0)
	var couleur := Palette.ARGENT if Basket.dans_le_panier(ecart) else Color.WHITE
	_anneau.draw_arc(centre, rayon + 2.0, 0, TAU, 48, Color(0, 0, 0, 0.7), 10.0, true)
	_anneau.draw_arc(centre, rayon + 2.0, 0, TAU, 48, couleur, 6.0, true)
	_anneau.draw_circle(centre, 4.0, couleur)


func lancer() -> void:
	if _vol_s > 0.0 or partie.terminee():
		return
	var ecart := ecart_tir()
	_depart = _ballon.position
	_arrivee = monde.to_local(point_du_plan(ecart))
	var r := partie.lancer(ecart)
	# Dans le filet, il tombe droit ; à côté, il retombe jusqu'au sol.
	_chute = Vector3(0, HAUTEUR_PANIER - 0.7, 0) if r["panier"] else Vector3(_arrivee.x, RAYON_BALLON, _arrivee.z)
	_vol_s = DUREE_VOL + DUREE_CHUTE
	_info.text = Textes.t("basket.panier", {"points": r["points"]}) if r["panier"] else Textes.t("basket.rate")
	_info.add_theme_color_override("font_color", Palette.ARGENT if r["panier"] else Palette.DANGER)


func _process(delta: float) -> void:
	if _fini:
		return
	partie.avancer(delta)
	var clavier := Vector2(
		Input.get_axis("regarder_gauche", "regarder_droite") + Input.get_axis("gauche", "droite"),
		Input.get_axis("regarder_haut", "regarder_bas") + Input.get_axis("avancer", "reculer"))
	var taille := get_viewport().get_visible_rect().size
	curseur = (curseur + clavier.limit_length(1.0) * CLAVIER_PX_S * delta).clamp(Vector2.ZERO, taille)
	if _vol_s > 0.0:
		_vol_s -= delta
		var ecoule := DUREE_VOL + DUREE_CHUTE - _vol_s
		if ecoule < DUREE_VOL:
			var t := ecoule / DUREE_VOL
			_ballon.position = _depart.lerp(_arrivee, t) + Vector3(0, sin(t * PI) * 0.9, 0)
		else:
			_ballon.position = _arrivee.lerp(_chute, clampf((ecoule - DUREE_VOL) / DUREE_CHUTE, 0.0, 1.0))
		if _vol_s <= 0.0:
			_replacer()
	_score.text = Textes.t("basket.score", {"points": partie.points, "secondes": ceili(partie.temps),
		"feu": Textes.t("basket.en_feu") if partie.en_feu() else ""})
	_anneau.queue_redraw()
	if partie.terminee() and _vol_s <= 0.0:
		_conclure()


func _conclure() -> void:
	var gain := prime(Equilibrage.BASKET_PRIME_S, Equilibrage.BASKET_PRIME_MINI) * partie.points
	verser(gain)
	EtatJeu.statistiques["record_basket"] = maxf(float(EtatJeu.statistiques.get("record_basket", 0.0)), partie.points)
	_info.text = Textes.t("basket.fin", {"points": partie.points, "montant": FormatNombres.argent(gain),
		"record": int(EtatJeu.statistiques["record_basket"])})
	_terminer(true, 3.0)


func entree(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		curseur = (event as InputEventMouseMotion).position
		return
	var tir := false
	if event is InputEventMouseButton:
		var clic := event as InputEventMouseButton
		tir = clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT
		if tir:
			curseur = clic.position
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		tir = (event as InputEventKey).physical_keycode == KEY_SPACE
	if tir:
		get_viewport().set_input_as_handled()
		lancer()
