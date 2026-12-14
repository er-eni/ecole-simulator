class_name PorteCanne
extends Node
## La canne à pêche en main (touche 5). Au bord de mon lac : on repère une ombre, on lance devant elle, le poisson
## tâte le bouchon (pas touche !) puis mord : là, on clique vite pour ferrer. Les règles sont dans Peche.

enum Etat {REPOS, LANCE, ATTENTE, MORD}

const DUREE_LANCER_S := 0.55

var joueur: Joueur
var sortie: bool = false
var etat: Etat = Etat.REPOS

var _visuel: Node3D
var _flotteur: Node3D
var _fil: MeshInstance3D
var _consigne: Label
var _alerte: Label3D
var _temps: float = 0.0
var _horloge: float = 0.0
## Message passager (« le poisson s'est échappé ») : texte et durée restante.
var _message: String = ""
var _message_reste: float = 0.0
var _hasard := RandomNumberGenerator.new()
## Le poisson qui s'intéresse à mon bouchon.
var _ombre: OmbrePoisson
## Point visé, départ du lancer et secousse du bouchon.
var _but: Vector3
var _depart: Vector3
var _secousse: float = 0.0
var _viseur: MeshInstance3D


func _ready() -> void:
	_hasard.randomize()
	var couche := CanvasLayer.new()
	couche.layer = 11
	add_child(couche)
	_consigne = StyleJeu.label("", 34, Palette.TEXTE, true)
	_consigne.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_consigne.offset_top = -130.0
	_consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_consigne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_consigne.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12))
	_consigne.add_theme_constant_override("outline_size", 10)
	couche.add_child(_consigne)


## La canne : poignée, moulinet et long scion vers l'avant et le haut. Sert aussi aux autres joueurs.
static func modele(parent: Node3D) -> Node3D:
	var c := Node3D.new()
	parent.add_child(c)
	var direction := Vector3(0.0, 0.5, -0.866)
	var liege := Construction.cylindre(c, 0.035, 0.34, direction * 0.1, Color(0.72, 0.52, 0.3))
	liege.rotation_degrees.x = -60.0
	var scion := Construction.cylindre(c, 0.016, 1.9, direction * 1.2, Color(0.16, 0.18, 0.24))
	scion.rotation_degrees.x = -60.0
	var moulinet := Construction.cylindre(c, 0.06, 0.07, direction * 0.3 + Vector3(0, -0.07, 0), Palette.METAL)
	moulinet.rotation_degrees.z = 90.0
	return c


## Bout du scion, dans le repère de la canne.
const BOUT := Vector3(0.0, 1.075, -1.862)


func sortir() -> void:
	if sortie or joueur == null or not EtatJeu.peche.possede_canne():
		return
	sortie = true
	joueur.canne_en_main = true
	_visuel = modele(joueur.camera)
	_visuel.position = Vector3(0.3, -0.42, -0.5)


func ranger() -> void:
	if not sortie:
		return
	sortie = false
	joueur.canne_en_main = false
	remonter()
	_message_reste = 0.0
	_consigne.text = ""
	_viser(null)
	_visuel.queue_free()
	_visuel = null


func _lac() -> LacEcole:
	return get_tree().get_first_node_in_group("mon_lac") as LacEcole


func _process(delta: float) -> void:
	if not sortie or joueur == null:
		return
	_horloge += delta
	_message_reste = maxf(_message_reste - delta, 0.0)
	_consigne.visible = joueur.controles_actifs
	_avancer(delta)
	_dessiner_fil()
	if joueur.controles_actifs and Input.is_action_just_pressed("action_principale"):
		clic()


func _avancer(delta: float) -> void:
	var lac := _lac()
	var vise: Variant = null
	match etat:
		Etat.REPOS:
			var pres := lac != null and lac.pres_du_bord(joueur.global_position)
			if _message_reste > 0.0:
				_consigne.text = _message
			else:
				_consigne.text = Textes.t("peche.lancer" if pres else "peche.approche")
			if pres and joueur.controles_actifs:
				var point := _point_vise(lac)
				if lac.dans_l_eau(point):
					vise = point
		Etat.LANCE:
			_temps += delta
			var k := minf(_temps / DUREE_LANCER_S, 1.0)
			_flotteur.global_position = _depart.lerp(_but, k) + Vector3(0, sin(k * PI) * 1.6, 0)
			if k >= 1.0:
				etat = Etat.ATTENTE
				_temps = 0.0
				if lac != null:
					lac.eclabousser(_but, true)
		Etat.ATTENTE:
			_temps += delta
			_secousse = maxf(_secousse - delta, 0.0)
			_flotteur.position.y = lac.surface_y() + 0.03 + sin(_horloge * 3.0) * 0.012 - _secousse * 0.35
			if _ombre == null or not is_instance_valid(_ombre):
				chercher_poisson()
			if _ombre == null:
				_consigne.text = Textes.t("peche.attente")
			elif _ombre.humeur == OmbrePoisson.Humeur.APPROCHE:
				_consigne.text = Textes.t("peche.arrive")
			else:
				_consigne.text = Textes.t("peche.grignote")
		Etat.MORD:
			_consigne.text = Textes.t("peche.mord")
			_temps -= delta
			_flotteur.position.y = lac.surface_y() - 0.13 + sin(_horloge * 22.0) * 0.015
			if _temps <= 0.0:
				_dire(Textes.t("peche.rate"))
				_effrayer()
				remonter()
	_viser(vise)
	# En s'éloignant trop, la ligne revient.
	if etat != Etat.REPOS and joueur.global_position.distance_to(_but) > Equilibrage.PECHE_PORTEE_M + 4.0:
		remonter()


## Un rond sur l'eau montre où la ligne tomberait.
func _viser(point: Variant) -> void:
	if point == null:
		if _viseur != null:
			_viseur.visible = false
		return
	if _viseur == null:
		var tore := TorusMesh.new()
		tore.inner_radius = 0.22
		tore.outer_radius = 0.28
		tore.rings = 24
		tore.ring_segments = 4
		var matiere := StandardMaterial3D.new()
		matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		matiere.albedo_color = Color(1, 1, 1, 0.6)
		_viseur = MeshInstance3D.new()
		_viseur.mesh = tore
		_viseur.material_override = matiere
		_viseur.scale = Vector3(1.0, 0.1, 1.0)
		_viseur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_viseur.top_level = true
		add_child(_viseur)
	_viseur.visible = true
	_viseur.global_position = (point as Vector3) + Vector3(0, 0.02, 0)


## Le bouchon attire le poisson le plus proche qui le voit ; si l'attente dure, le plus proche vient quand même.
func chercher_poisson() -> void:
	var lac := _lac()
	if lac == null:
		return
	var portee := Equilibrage.PECHE_VUE_M if _temps < Equilibrage.PECHE_PATIENCE_S else 100.0
	var o := lac.ombre_proche(_but, portee)
	if o == null:
		return
	_ombre = o
	o.touche.connect(_sur_touche.bind(o))
	o.mord.connect(_sur_mord.bind(o))
	o.approcher(lac.to_local(_but))


func _sur_touche(o: OmbrePoisson) -> void:
	if o != _ombre or etat != Etat.ATTENTE:
		return
	_secousse = 0.18
	var lac := _lac()
	if lac != null:
		lac.eclabousser(_flotteur.global_position, false)


func _sur_mord(o: OmbrePoisson) -> void:
	if o == _ombre and etat == Etat.ATTENTE:
		mordre()


## Le clic : lancer, remonter ou ferrer selon le moment.
func clic() -> void:
	match etat:
		Etat.REPOS:
			var lac := _lac()
			if lac == null or not lac.pres_du_bord(joueur.global_position):
				return
			var point := _point_vise(lac)
			if not lac.dans_l_eau(point):
				_dire(Textes.t("peche.vise"))
				return
			lancer(point)
		Etat.ATTENTE:
			# Trop tôt : le poisson qui tâtait l'appât s'enfuit.
			if _ombre != null and is_instance_valid(_ombre) and _ombre.humeur == OmbrePoisson.Humeur.GRIGNOTE:
				_dire(Textes.t("peche.trop_tot"))
				_effrayer()
			remonter()
		Etat.MORD:
			attraper()

## Là où le regard touche la surface de l'eau, sans dépasser la portée d'un lancer.
func _point_vise(lac: LacEcole) -> Vector3:
	var camera := joueur.camera
	var origine := camera.global_position
	var direction := -camera.global_transform.basis.z
	var plat := Vector2(direction.x, direction.z).normalized()
	var distance := Equilibrage.PECHE_PORTEE_M
	if direction.y < -0.02:
		var t := (lac.surface_y() - origine.y) / direction.y
		distance = minf(Vector2(direction.x, direction.z).length() * t, distance)
	return Vector3(origine.x + plat.x * distance, lac.surface_y(), origine.z + plat.y * distance)


func lancer(point: Vector3) -> void:
	etat = Etat.LANCE
	_temps = 0.0
	_but = point
	_depart = _visuel.to_global(BOUT) if _visuel != null else point
	_flotteur = Node3D.new()
	add_child(_flotteur)
	Construction.boite(_flotteur, Vector3(0.14, 0.09, 0.14), Vector3(0, -0.02, 0), Color.WHITE)
	Construction.boite(_flotteur, Vector3(0.14, 0.09, 0.14), Vector3(0, 0.07, 0), Color(0.9, 0.1, 0.1), 0.4)
	Construction.cylindre(_flotteur, 0.012, 0.18, Vector3(0, 0.2, 0), Color(0.9, 0.1, 0.1))
	_flotteur.global_position = _depart
	_fil = Construction.boite(self_3d(), Vector3(0.006, 0.006, 1.0), Vector3.ZERO, Color(0.95, 0.95, 0.95), 0.4)
	_fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dessiner_fil()


## Le nœud 3D qui porte le fil (la scène de l'école, à côté du joueur).
func self_3d() -> Node3D:
	return joueur.get_parent() as Node3D


func mordre() -> void:
	etat = Etat.MORD
	_temps = Equilibrage.PECHE_FERRAGE_S
	_alerte = Label3D.new()
	_alerte.text = "!"
	_alerte.font = StyleJeu.police_noire
	_alerte.font_size = 160
	_alerte.outline_size = 30
	_alerte.modulate = Palette.ACCENT
	_alerte.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alerte.pixel_size = 0.006
	_alerte.position = Vector3(0, 0.9, 0)
	_flotteur.add_child(_alerte)


func attraper() -> void:
	# On remonte le poisson qui a mordu (celui dont on voyait l'ombre).
	var mienne: Dictionary = _ombre.prise if _ombre != null and is_instance_valid(_ombre) else Peche.tirer(_hasard, EtatJeu.peche.niveau())
	var prise := EtatJeu.peche.enregistrer(str(mienne["id"]), float(mienne["kg"]))
	EtatJeu.incrementer_stat("poissons")
	var lac := _lac()
	var donnees: Dictionary = DonneesPoissons.POISSONS[prise["id"]]
	if lac != null:
		lac.faire_sauter(_flotteur.global_position, donnees["couleur"])
		lac.eclabousser(_flotteur.global_position, true)
		if _ombre != null and is_instance_valid(_ombre):
			lac.retirer_ombre(_ombre)
	_ombre = null
	remonter()
	var ancienne := get_tree().get_first_node_in_group("affichage_prise")
	if ancienne != null:
		ancienne.queue_free()
	add_child(AffichagePrise.new(prise))


## La ligne revient : plus de bouchon ni de fil.
func remonter() -> void:
	etat = Etat.REPOS
	_secousse = 0.0
	if _ombre != null and is_instance_valid(_ombre):
		_ombre.oublier()
	_ombre = null
	if _flotteur != null:
		_flotteur.queue_free()
		_flotteur = null
	if _fil != null:
		_fil.queue_free()
		_fil = null
	_alerte = null


## Le poisson ferré trop tôt ou trop tard file se cacher.
func _effrayer() -> void:
	if _ombre != null and is_instance_valid(_ombre):
		_ombre.fuir()
	_ombre = null


func _dire(texte: String) -> void:
	_message = texte
	_message_reste = 2.0


func _dessiner_fil() -> void:
	if _fil == null or _visuel == null or _flotteur == null:
		return
	var depart := _visuel.to_global(BOUT)
	var arrivee := _flotteur.global_position + Vector3(0, 0.28, 0)
	var longueur := depart.distance_to(arrivee)
	if longueur < 0.05:
		return
	_fil.look_at_from_position((depart + arrivee) * 0.5, arrivee)
	_fil.scale = Vector3(1.0, 1.0, longueur)