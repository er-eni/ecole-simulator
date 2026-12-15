class_name Chute
extends Node
## Chute libre et parachute du joueur (fils du joueur : il s'arrête quand le joueur est aux commandes d'un aéronef).
## En l'air, [Espace] ouvre le parachute (acheté à l'aéroport) : la descente est lente et on se dirige. Toucher le sol sans
## parachute à plus de Equilibrage.CHUTE_DEGATS_VITESSE (m/s, environ 15 m de chute) assomme comme une voiture : écran
## ensanglanté et immobile pendant DonneesReseau.PVP_ASSOMME_S. C'est un choc contre soi-même : le serveur n'a rien à valider.

var joueur: Joueur
var ouvert: bool = false

var _pire: float = 0.0          # vitesse verticale la plus basse (négative) depuis le décollage
var _en_l_air: bool = false
var _duree_air: float = 0.0
var _voile: Node3D
var _conseil: Label
var _derniere_prime: float = -1000.0


func _ready() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 14
	add_child(couche)
	_conseil = StyleJeu.label("", 34, Color.WHITE, true)
	_conseil.set_anchors_preset(Control.PRESET_CENTER)
	_conseil.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_conseil.grow_vertical = Control.GROW_DIRECTION_BOTH
	_conseil.offset_top = 120.0
	_conseil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_conseil.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.15, 0.95))
	_conseil.add_theme_constant_override("outline_size", 8)
	_conseil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conseil.visible = false
	couche.add_child(_conseil)
	_voile = _construire_voile()
	_voile.visible = false
	joueur.add_child(_voile)


## Une voile orange et blanche au-dessus de la tête, avec ses suspentes.
func _construire_voile() -> Node3D:
	var v := Node3D.new()
	v.name = "Voile"
	v.position = Vector3(0, 3.3, 0)
	var dome := Construction.sphere(v, 2.4, Vector3.ZERO, Color(0.95, 0.45, 0.1))
	dome.scale = Vector3(1.0, 0.42, 1.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var haut := Vector3(sx * 1.7, -0.3, sz * 1.7)
			var bas := Vector3(sx * 0.15, -1.7, sz * 0.15)
			var s := Construction.boite(v, Vector3(0.03, haut.distance_to(bas), 0.03), (haut + bas) * 0.5, Color(0.9, 0.9, 0.85))
			s.basis = Basis.looking_at(bas - haut, Vector3.RIGHT) * Basis(Vector3.RIGHT, PI * 0.5)
	return v


func _physics_process(delta: float) -> void:
	if joueur == null:
		return
	if joueur.is_on_floor():
		if _en_l_air:
			_atterrir()
		_en_l_air = false
		_duree_air = 0.0
		_pire = 0.0
		_conseil.visible = false
		return
	_duree_air += delta
	if _duree_air > 0.15:
		_en_l_air = true
	if ouvert:   # sous la voile, le vent pousse (voir Meteo)
		joueur.global_position += MeteoCiel.vent_scene * Equilibrage.PARACHUTE_VENT * delta
	_pire = minf(_pire, joueur.velocity.y)
	var tombe_vite := joueur.velocity.y < -10.0
	if ouvert:
		_conseil.visible = false
	elif tombe_vite and joueur.controles_actifs:
		_conseil.visible = true
		_conseil.text = Textes.t("chute.ouvrir", {"touche": Parametres.nom_touche("sauter")}) if EtatJeu.aviation.parachute \
			else Textes.t("chute.sans")
		_conseil.modulate = Color.WHITE if EtatJeu.aviation.parachute else Palette.DANGER
	else:
		_conseil.visible = false
	if not ouvert and joueur.controles_actifs and EtatJeu.aviation.parachute and joueur.velocity.y < -2.0 \
			and Input.is_action_just_pressed("sauter") and _hauteur_sol() >= Equilibrage.PARACHUTE_HAUTEUR_MIN:
		_ouvrir()


## Atterri sous parachute : près d'une cible de largage, une prime selon la distance au centre (voir PrecisionParachute).
func _viser_la_cible() -> void:
	var d := PrecisionParachute.distance_a_la_cible(joueur.global_position, CibleLargage.centres(get_tree()))
	if d < 0.0 or PrecisionParachute.anneau(d) < 0:
		return
	var maintenant := Time.get_ticks_msec() / 1000.0
	if maintenant - _derniere_prime < Equilibrage.PRECISION_ATTENTE_S:
		return
	_derniere_prime = maintenant
	var prime := PrecisionParachute.prime(d)
	EtatJeu.portefeuille.ajouter(prime)
	var texte := Textes.t("precision.centre" if PrecisionParachute.anneau(d) == 0 else "precision.resultat",
		{"distance": "%.1f" % d, "prime": FormatNombres.argent(prime)})
	Effets.nombre_flottant(joueur.get_parent(), joueur.global_position + Vector3(0, 2.5, 0), texte, Palette.ARGENT, 64)


## Hauteur des pieds au-dessus du sol, par un rayon vers le bas (sol ou toit).
func _hauteur_sol() -> float:
	var q := PhysicsRayQueryParameters3D.create(joueur.global_position, joueur.global_position + Vector3(0, -600.0, 0), Construction.COUCHE_MONDE)
	var r := joueur.get_world_3d().direct_space_state.intersect_ray(q)
	return joueur.global_position.y - (r["position"] as Vector3).y if not r.is_empty() else joueur.global_position.y


func _ouvrir() -> void:
	ouvert = true
	_voile.visible = true
	joueur.vitesse_chute_max = Equilibrage.PARACHUTE_DESCENTE
	joueur.facteur_air = 1.0
	joueur.facteur_vitesse_air = 1.8


func _fermer() -> void:
	ouvert = false
	_voile.visible = false
	joueur.vitesse_chute_max = Equilibrage.CHUTE_VITESSE_MAX
	joueur.facteur_air = 0.3
	joueur.facteur_vitesse_air = 1.0


func _atterrir() -> void:
	var vitesse := -_pire
	var etait_ouvert := ouvert
	if ouvert:
		_fermer()
		_viser_la_cible()
	if not etait_ouvert and vitesse > Equilibrage.CHUTE_DEGATS_VITESSE:
		var monde := get_tree().get_first_node_in_group("monde_partage")
		if monde != null:
			monde.call("chute_violente")
