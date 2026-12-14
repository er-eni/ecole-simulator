class_name MiniCarte
extends CanvasLayer
## Mini-carte en 3D, en bas à droite : une caméra en plongée oblique derrière le joueur (le haut de la carte est
## devant lui) filme le vrai décor dans une petite fenêtre ronde. [M] l'agrandit : vue plus haute et plus large.
## Les autres joueurs et ma parcelle sont repérés par des pastilles posées par-dessus. Rafraîchie ~10 fois par seconde
## pour ne pas coûter cher ; masquée dans les maisons, les visites d'école et la tablette.

const PETITE := 230
const GRANDE := 560
## Caméra : (hauteur, recul, champ de vision) pour la petite et la grande carte.
const VUE_PETITE := Vector3(42.0, 26.0, 55.0)
const VUE_GRANDE := Vector3(170.0, 90.0, 55.0)
const PERIODE_S := 0.1

var joueur: Joueur
var monde: MondePartage

var _cadre: Control
var _vue: SubViewport
var _camera: Camera3D
var _pastilles: Control
var _grande: bool = false
var _lacet: float = 0.0
var _depuis: float = 0.0
var _env: Environment
var _ambiance_s: float = 99.0


func _ready() -> void:
	layer = 9
	_cadre = Control.new()
	_cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cadre)
	# Disque : un Panel arrondi qui découpe ses enfants.
	var disque := Panel.new()
	disque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disque.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	disque.set_anchors_preset(Control.PRESET_FULL_RECT)
	disque.add_theme_stylebox_override("panel", _style(Color(0.07, 0.09, 0.14), 0, 1000))
	_cadre.add_child(disque)
	_vue = SubViewport.new()
	_vue.disable_3d = false
	_vue.transparent_bg = false
	_vue.msaa_3d = Viewport.MSAA_DISABLED
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vue)
	_camera = Camera3D.new()
	_camera.far = 600.0
	_camera.near = 1.0
	# Environnement propre à la carte : pas de brume de distance, fond sombre, ambiance suivant l'heure.
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.1, 0.13, 0.2)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_camera.environment = _env
	_vue.add_child(_camera)
	var image := TextureRect.new()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.texture = _vue.get_texture()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.set_anchors_preset(Control.PRESET_FULL_RECT)
	disque.add_child(image)
	_pastilles = Control.new()
	_pastilles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pastilles.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pastilles.draw.connect(_dessiner)
	_cadre.add_child(_pastilles)
	var bord := Panel.new()
	bord.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bord.set_anchors_preset(Control.PRESET_FULL_RECT)
	bord.add_theme_stylebox_override("panel", _style(Color(0, 0, 0, 0), 4, 1000, Palette.PANNEAU_SURVOL))
	_cadre.add_child(bord)
	_placer()


static func _style(fond: Color, bordure: int, rayon: int, couleur_bord: Color = Color.WHITE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.set_corner_radius_all(rayon)
	s.set_border_width_all(bordure)
	s.border_color = couleur_bord
	return s


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("carte"):
		_grande = not _grande
		_placer()


func _placer() -> void:
	var t := GRANDE if _grande else PETITE
	_vue.size = Vector2i(t, t)
	_cadre.size = Vector2(t, t)
	_cadre.anchor_left = 1.0
	_cadre.anchor_right = 1.0
	_cadre.anchor_top = 0.5 if _grande else 1.0
	_cadre.anchor_bottom = 0.5 if _grande else 1.0
	_cadre.offset_left = -t - 24.0
	_cadre.offset_right = -24.0
	_cadre.offset_top = -t * 0.5 if _grande else -t - 80.0
	_cadre.offset_bottom = t * 0.5 if _grande else -80.0
	_depuis = PERIODE_S


func _process(delta: float) -> void:
	var cache := Tablette.ouverte or EntreeMaison.dedans or joueur == null or not is_instance_valid(joueur)
	_cadre.visible = not cache
	if cache:
		_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	# La caméra suit chaque image (fluide) ; seule l'image 3D est rafraîchie par à-coups.
	var vue := VUE_GRANDE if _grande else VUE_PETITE
	var cap := _cap_suivi()
	_lacet = lerp_angle(_lacet, cap, clampf(delta * 6.0, 0.0, 1.0))
	var arriere := Vector3(sin(_lacet), 0.0, cos(_lacet))
	var cible := _suivi().global_position + (-arriere) * (vue.y * 0.35)
	_camera.fov = vue.z
	_camera.global_position = cible + arriere * vue.y + Vector3.UP * vue.x
	_camera.look_at(cible, Vector3.UP)
	_ambiance_s += delta
	if _ambiance_s >= 1.0:
		_ambiance_s = 0.0
		var etat := Ambiance.etat(Ambiance.heure_actuelle())
		_env.ambient_light_color = etat["ambiante"]
		_env.ambient_light_energy = maxf(float(etat["ambiante_facteur"]), 0.35) * 1.2
	_depuis += delta
	if _depuis >= PERIODE_S:
		_depuis = 0.0
		_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
	_pastilles.queue_redraw()


## Ce que la carte suit : ma voiture quand je conduis (mon personnage reste alors, désactivé, là où je suis monté).
func _suivi() -> Node3D:
	var v := Voiture.en_cours()
	return v if v != null else joueur


## Cap au sens du personnage (il regarde vers -Z, l'avant d'une voiture est vers +Z).
func _cap_suivi() -> float:
	var v := Voiture.en_cours()
	return v.global_rotation.y + PI if v != null else joueur.global_rotation.y


## Pastille d'un point du monde (repère local), ou (-1,-1) s'il est hors du disque.
func _projeter(p: Vector3) -> Vector2:
	if _camera.is_position_behind(p):
		return Vector2(-1, -1)
	var q := _camera.unproject_position(p)
	var t := _pastilles.size.x
	if q.distance_to(Vector2(t, t) * 0.5) > t * 0.47:
		return Vector2(-1, -1)
	return q


func _dessiner() -> void:
	var t := _pastilles.size.x
	var c := Vector2(t, t) * 0.5
	# Ma parcelle (en ligne) et les autres joueurs
	if MondeJeu.en_ligne:
		for p in DonneesReseau.NB_PARCELLES:
			var q := _projeter(MondeJeu.place_parcelle(p) + Vector3(0, 6.0, 0))
			if q.x >= 0.0:
				_pastilles.draw_circle(q, 5.0 if p == MondeJeu.ma_parcelle else 3.0, Palette.ACCENT if p == MondeJeu.ma_parcelle else Palette.TEXTE_DOUX)
		if monde != null:
			for w: Vector3 in monde.positions_distantes():
				var q2 := _projeter(MondeJeu.vers_local(w) + Vector3(0, 3.0, 0))
				if q2.x >= 0.0:
					_pastilles.draw_circle(q2, 6.0, Color(0, 0, 0, 0.6))
					_pastilles.draw_circle(q2, 4.5, Palette.ACCENT_2)
	# Moi : triangle au centre de la vue, pointé vers le haut (la carte tourne avec le joueur)
	var moi := _projeter(_suivi().global_position + Vector3(0, 1.0, 0))
	if moi.x < 0.0:
		moi = c
	_pastilles.draw_colored_polygon(PackedVector2Array([moi + Vector2(0, -11), moi + Vector2(-8, 8), moi + Vector2(8, 8)]), Color(0, 0, 0, 0.6))
	_pastilles.draw_colored_polygon(PackedVector2Array([moi + Vector2(0, -9), moi + Vector2(-6, 6), moi + Vector2(6, 6)]), Palette.ACCENT)
	# Nord : tourne en sens inverse du joueur
	var ang := -_lacet + PI * 0.0
	var pn := c + Vector2(sin(ang), -cos(ang)) * (t * 0.5 - 16.0) * Vector2(1, 1)
	_pastilles.draw_circle(pn, 11.0, Color(0.07, 0.09, 0.14, 0.85))
	_pastilles.draw_string(ThemeDB.fallback_font, pn + Vector2(-5, 6), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Palette.TEXTE)
	var h := Ambiance.heure_actuelle()
	var texte := "%02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]
	_pastilles.draw_string(ThemeDB.fallback_font, Vector2(t * 0.5 - 22.0, t - 12.0), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Palette.ACCENT_2)
