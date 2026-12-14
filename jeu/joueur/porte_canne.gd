class_name PorteCanne
extends Node
## La canne à pêche en main (touche 5). Au bord de mon lac : clic pour lancer, attendre que ça morde, puis
## cliquer vite pour ferrer. Les règles (chances, carnet) sont dans Peche.

enum Etat {REPOS, ATTENTE, MORD}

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
	match etat:
		Etat.REPOS:
			if _message_reste > 0.0:
				_consigne.text = _message
			else:
				var pres := lac != null and lac.pres_du_bord(joueur.global_position)
				_consigne.text = Textes.t("peche.lancer" if pres else "peche.approche")
		Etat.ATTENTE:
			_consigne.text = Textes.t("peche.attente")
			_temps -= delta
			_flotteur.position.y = lac.surface_y() + 0.03 + sin(_horloge * 3.0) * 0.015
			if _temps <= 0.0:
				mordre()
		Etat.MORD:
			_consigne.text = Textes.t("peche.mord")
			_temps -= delta
			_flotteur.position.y = lac.surface_y() - 0.04 + absf(sin(_horloge * 18.0)) * 0.08
			if _temps <= 0.0:
				_dire(Textes.t("peche.rate"))
				remonter()
	# En s'éloignant trop, la ligne revient.
	if etat != Etat.REPOS and joueur.global_position.distance_to(_flotteur.global_position) > Equilibrage.PECHE_PORTEE_M + 4.0:
		remonter()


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
	etat = Etat.ATTENTE
	_temps = _hasard.randf_range(Equilibrage.PECHE_ATTENTE_MIN_S, Equilibrage.PECHE_ATTENTE_MAX_S)
	_flotteur = Node3D.new()
	add_child(_flotteur)
	Construction.boite(_flotteur, Vector3(0.14, 0.09, 0.14), Vector3(0, -0.02, 0), Color.WHITE)
	Construction.boite(_flotteur, Vector3(0.14, 0.09, 0.14), Vector3(0, 0.07, 0), Color(0.9, 0.1, 0.1), 0.4)
	Construction.cylindre(_flotteur, 0.012, 0.18, Vector3(0, 0.2, 0), Color(0.9, 0.1, 0.1))
	_flotteur.global_position = point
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
	var prise := EtatJeu.peche.pecher(_hasard)
	EtatJeu.incrementer_stat("poissons")
	var lac := _lac()
	var donnees: Dictionary = DonneesPoissons.POISSONS[prise["id"]]
	if lac != null:
		lac.faire_sauter(_flotteur.global_position, donnees["couleur"])
	remonter()
	var ancienne := get_tree().get_first_node_in_group("affichage_prise")
	if ancienne != null:
		ancienne.queue_free()
	add_child(AffichagePrise.new(prise))


## La ligne revient : plus de bouchon ni de fil.
func remonter() -> void:
	etat = Etat.REPOS
	if _flotteur != null:
		_flotteur.queue_free()
		_flotteur = null
	if _fil != null:
		_fil.queue_free()
		_fil = null
	_alerte = null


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