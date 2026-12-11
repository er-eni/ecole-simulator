class_name PorteArmes
extends Node
## L'arme du joueur : touche 1 pour la sortir (puis passer à la suivante), 2 pour les mains,
## clic pour tirer, clic droit pour la lunette. Les balles ne touchent que les passants et les
## cibles du stand ; les élèves, le personnel et les commerçants ne sont jamais concernés.
## Dans l'enceinte de l'école, l'arme est rangée d'office.

var joueur: Joueur
var passants: Passants
## Vrai quand l'arme est dehors.
var sortie: bool = false

var _attente: float = 0.0
## La détente n'est prise en compte que si le clic a commencé arme en main.
var _detente: bool = false
var _visuel: Node3D
var _visuel_id: String = ""
var _etiquette: Label
var _lunette: bool = false


func _ready() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 11
	add_child(couche)
	_etiquette = StyleJeu.label("", 28, Palette.TEXTE, true)
	_etiquette.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_etiquette.offset_top = -60.0
	_etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiquette.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12))
	_etiquette.add_theme_constant_override("outline_size", 8)
	couche.add_child(_etiquette)
	EtatJeu.arsenal.change.connect(_actualiser)
	_actualiser()


func _unhandled_input(event: InputEvent) -> void:
	if joueur == null or not joueur.controles_actifs or event.is_echo():
		return
	if event.is_action_pressed("arme"):
		sortir()
	elif event.is_action_pressed("mains"):
		ranger()


## Sort l'arme choisie ; si elle est déjà dehors, passe à la suivante.
func sortir() -> void:
	if EtatJeu.arsenal.armes.is_empty():
		return
	if Balistique.dans_l_ecole(joueur.global_position):
		Effets.nombre_flottant(get_parent(), joueur.global_position + Vector3(0, 1.6, 0) - joueur.global_transform.basis.z * 1.5,
			Textes.t("armes.pas_ici"), Palette.DANGER, 48)
		return
	if sortie:
		EtatJeu.arsenal.suivante()
	sortie = true
	_actualiser()


func ranger() -> void:
	sortie = false
	_actualiser()


func _process(delta: float) -> void:
	_attente = maxf(_attente - delta, 0.0)
	if joueur == null:
		return
	if sortie and Balistique.dans_l_ecole(joueur.global_position):
		ranger()
	var actif := sortie and joueur.controles_actifs
	var zoom := 0.0
	if actif:
		zoom = float(Equilibrage.ARMES[EtatJeu.arsenal.choisie]["zoom"])
	_regler_lunette(zoom if zoom > 0.0 and Input.is_action_pressed("viser") else 0.0)
	_etiquette.visible = joueur.controles_actifs and not EtatJeu.arsenal.armes.is_empty()
	if not actif or not Input.is_action_pressed("action_principale"):
		_detente = false
		if not actif:
			return
	var appui := Input.is_action_just_pressed("action_principale")
	if appui:
		_detente = true
	if appui or (_detente and bool(Equilibrage.ARMES[EtatJeu.arsenal.choisie]["auto"])):
		tirer()


func _regler_lunette(champ: float) -> void:
	var active := champ > 0.0
	if active:
		joueur.camera.fov = champ
	elif _lunette:
		joueur.camera.fov = Parametres.fov
	_lunette = active
	joueur.facteur_regard = champ / Parametres.fov if active else 1.0
	if _visuel != null:
		_visuel.visible = sortie and not active


## Tire une balle droit devant. « disperser » à faux : tir parfait (tests).
func tirer(disperser: bool = true) -> void:
	if not sortie or _attente > 0.0 or Balistique.dans_l_ecole(joueur.global_position):
		return
	var arme: Dictionary = Equilibrage.ARMES[EtatJeu.arsenal.choisie]
	_attente = float(arme["cadence"])
	var camera := joueur.camera
	var base := camera.global_transform.basis
	var direction := -base.z
	# La lunette supprime la dispersion.
	if disperser and not _lunette:
		var d := float(arme["dispersion"])
		direction = (direction + base.x * randf_range(-d, d) + base.y * randf_range(-d, d)).normalized()
	var origine := camera.global_position
	var distance := Balistique.portee_utile(origine, direction, float(arme["portee"]))
	# Les murs arrêtent la balle.
	var requete := PhysicsRayQueryParameters3D.create(origine, origine + direction * distance, Construction.COUCHE_MONDE,
		[joueur.get_rid()])
	var mur := camera.get_world_3d().direct_space_state.intersect_ray(requete)
	if not mur.is_empty():
		distance = origine.distance_to(mur["position"])
	var victime: Personnage = null
	if passants != null:
		for p: Personnage in passants.vivants:
			var t := Balistique.distance_personnage(origine, direction, p.global_position)
			if t < distance:
				distance = t
				victime = p
	# En ligne, les autres joueurs sont aussi des cibles : le serveur vérifie et les assomme quelques secondes.
	var joueur_touche := ""
	var monde := get_tree().get_first_node_in_group("monde_partage") as MondePartage
	if monde != null:
		for c: Dictionary in monde.cibles_tir():
			var t := Balistique.distance_personnage(origine, direction, c["pieds"] as Vector3)
			if t < distance:
				distance = t
				victime = null
				joueur_touche = str(c["nom"])
	var impact := origine + direction * distance
	if joueur_touche != "":
		Compte.envoyer_pvp(joueur_touche, "balle")
	elif victime != null:
		passants.renverser(victime)
	elif not mur.is_empty() and (mur["collider"] as Node).has_meta("cible"):
		var centre: Vector3 = (mur["collider"] as Node3D).global_position
		var points := Balistique.points_cible(Vector2(impact.x - centre.x, impact.y - centre.y).length())
		Effets.nombre_flottant(get_parent(), impact + Vector3(0, 0, -0.2), "+%d" % points,
			Palette.ARGENT if points > 0 else Palette.DANGER, 80)
	_trace(origine + base * Vector3(0.18, -0.14, -0.7), impact)
	if _visuel != null:
		_visuel.position.z = -0.42
		_visuel.create_tween().tween_property(_visuel, "position:z", -0.5, 0.08)


## Le trait lumineux de la balle (pas de son dans le jeu : tout passe par le visuel).
func _trace(depart: Vector3, arrivee: Vector3) -> void:
	var longueur := depart.distance_to(arrivee)
	if longueur < 0.2:
		return
	var trait_ := Construction.boite(get_parent() as Node3D, Vector3(0.012, 0.012, longueur), Vector3.ZERO,
		Color(1.0, 0.85, 0.35), 3.0)
	trait_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trait_.look_at_from_position((depart + arrivee) * 0.5, arrivee)
	get_tree().create_timer(0.06).timeout.connect(trait_.queue_free)


func _actualiser() -> void:
	if joueur == null:
		return
	var id := EtatJeu.arsenal.choisie if sortie else ""
	joueur.arme_en_main = sortie
	_etiquette.text = Textes.t("armes.barre", {
		"arme": Textes.t("armes." + EtatJeu.arsenal.choisie) if EtatJeu.arsenal.choisie != "" else "",
		"a": "▶ " if sortie else "", "m": "" if sortie else "▶ "})
	if id == _visuel_id:
		return
	_visuel_id = id
	if _visuel != null:
		_visuel.queue_free()
		_visuel = null
	if id != "":
		_visuel = Armurerie.modele_arme(joueur.camera, id)
		_visuel.position = Vector3(0.24, -0.22, -0.5)
