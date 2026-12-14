class_name Joueur
extends CharacterBody3D
## Contrôleur en première personne : déplacements (ZQSD/WASD), regard souris, course,
## visée des objets interactifs et interaction instantanée ou maintenue.

signal interaction_effectuee(cible: Interactif)
signal interaction_refusee(cible: Interactif, raison: String)

const GRAVITE := 16.0
const SENSIBILITE_BASE := 0.0022   # radians par pixel à sensibilité 1

@onready var tete: Node3D = $Tete
@onready var camera: Camera3D = $Tete/Camera3D
@onready var rayon: RayCast3D = $Tete/Camera3D/Rayon

var controles_actifs: bool = true
## Une arme en main : le clic tire au lieu d'interagir ([E] interagit toujours).
var arme_en_main: bool = false
## La canne à pêche en main : le clic lance la ligne.
var canne_en_main: bool = false
## Ralentit le regard à la souris (lunette du fusil de précision).
var facteur_regard: float = 1.0
## Objet interactif actuellement visé (null si aucun).
var cible: Interactif = null
## Progression du maintien en cours (0..1), -1 si aucun maintien.
var progression_maintien: float = -1.0

var _maintien: float = 0.0
## Après la sortie de voiture : ignorer la touche d'interaction tant qu'elle n'est pas relâchée.
var attendre_relachement: bool = false
var _phase_balancement: float = 0.0
var _hauteur_tete: float = 1.6
var _temps_nausee: float = 0.0
## Chute : vitesse de descente maximale, contrôle en l'air et vitesse en l'air (réglés par Chute quand le parachute est ouvert).
var vitesse_chute_max: float = Equilibrage.CHUTE_VITESSE_MAX
var facteur_air: float = 0.3
var facteur_vitesse_air: float = 1.0


func _ready() -> void:
	_hauteur_tete = tete.position.y
	rayon.target_position = Vector3(0.0, 0.0, -Equilibrage.JOUEUR_PORTEE_INTERACTION)
	rayon.add_exception(self)
	_appliquer_parametres()
	Parametres.parametres_changes.connect(_appliquer_parametres)


func _appliquer_parametres() -> void:
	camera.fov = Parametres.fov


func _unhandled_input(event: InputEvent) -> void:
	if not controles_actifs or not (event is InputEventMouseMotion):
		return
	var mm := event as InputEventMouseMotion
	# Souris en mode jeu (capturée, ou libre en bureau à distance), ou clic droit + glisser.
	var glisser := (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
	if Input.mouse_mode != Parametres.mode_souris_jeu() and not glisser:
		return
	var s := SENSIBILITE_BASE * Parametres.sensibilite_souris * facteur_regard
	_tourner_vue(mm.screen_relative.x * s, mm.screen_relative.y * s)


## Oublie l'objet visé (montée en voiture).
func liberer_cible() -> void:
	if is_instance_valid(cible):
		cible.definir_survol(false)
	cible = null
	_annuler_maintien()


## Tourne la vue (radians) : horizontal sur le corps, vertical sur la tête (bornée).
func _tourner_vue(lacet: float, tangage: float) -> void:
	rotate_y(-lacet)
	var sens_y := -1.0 if Parametres.inverser_y else 1.0
	tete.rotation.x = clampf(tete.rotation.x - tangage * sens_y, deg_to_rad(-88.0), deg_to_rad(88.0))


## Bureau à distance : le curseur n'est pas capturé et finit par buter sur un bord de la
## fenêtre ; tant qu'il y reste, la vue continue de tourner (plus vite au ras du bord).
func _tourner_aux_bords(delta: float) -> void:
	if not Parametres.souris_distance or Input.mouse_mode != Parametres.mode_souris_jeu():
		return
	if not DisplayServer.window_is_focused():
		return
	var taille := get_viewport().get_visible_rect().size
	if taille.x <= 0.0 or taille.y <= 0.0:
		return
	var pos := get_viewport().get_mouse_position()
	var marge := Equilibrage.JOUEUR_BORD_SOURIS_PCT
	var force := Vector2(_force_bord(pos.x / taille.x, marge), _force_bord(pos.y / taille.y, marge))
	if force == Vector2.ZERO:
		return
	var v := deg_to_rad(Equilibrage.JOUEUR_ROTATION_BORD_DEG_S) * Parametres.sensibilite_souris * delta
	_tourner_vue(force.x * v, force.y * v)


## -1..1 selon la profondeur du curseur dans la marge gauche/haute (négatif) ou droite/basse.
func _force_bord(t: float, marge: float) -> float:
	if t < 0.0 or t > 1.0:
		return 0.0   # curseur hors de la fenêtre : on ne tourne pas
	if t < marge:
		return -(1.0 - t / marge)
	if t > 1.0 - marge:
		return 1.0 - (1.0 - t) / marge
	return 0.0


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y = maxf(velocity.y - GRAVITE * delta, -vitesse_chute_max)

	var entree := Vector2.ZERO
	var courir := false
	if controles_actifs:
		entree = Input.get_vector("gauche", "droite", "avancer", "reculer")
		courir = Input.is_action_pressed("courir")
		# Regard aux flèches
		var regard := Input.get_vector("regarder_gauche", "regarder_droite", "regarder_haut", "regarder_bas")
		if regard != Vector2.ZERO:
			var v := deg_to_rad(Equilibrage.JOUEUR_ROTATION_CLAVIER_DEG_S) * Parametres.sensibilite_souris * delta
			_tourner_vue(regard.x * v, regard.y * v)
		_tourner_aux_bords(delta)
		if Input.is_action_just_pressed("sauter") and is_on_floor():
			velocity.y = Equilibrage.JOUEUR_SAUT

	var direction := transform.basis * Vector3(entree.x, 0.0, entree.y)
	direction.y = 0.0
	direction = direction.normalized() * minf(entree.length(), 1.0)
	var vitesse := Equilibrage.JOUEUR_VITESSE_COURSE if courir else Equilibrage.JOUEUR_VITESSE_MARCHE
	vitesse *= EtatJeu.mobilite.facteur_vitesse() * EtatJeu.pauses.facteur_vitesse() * EtatJeu.boulangerie.facteur_vitesse() * (1.0 + EtatJeu.cartes.bonus("vitesse") + EtatJeu.renaissance.bonus("vitesse"))
	if not is_on_floor():
		vitesse *= facteur_vitesse_air
	var facteur := 1.0 - exp(-Equilibrage.JOUEUR_ACCELERATION * delta * (1.0 if is_on_floor() else facteur_air))
	velocity.x = lerpf(velocity.x, direction.x * vitesse, facteur)
	velocity.z = lerpf(velocity.z, direction.z * vitesse, facteur)
	move_and_slide()

	_balancer_tete(delta)
	_tanguer(delta)
	_mettre_a_jour_cible()
	_gerer_interaction(delta)


## Léger balancement de la caméra pendant la marche.
func _balancer_tete(delta: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	var amplitude := 0.0
	if is_on_floor() and v > 0.5:
		_phase_balancement += delta * v * 2.0
		amplitude = 0.035 * minf(v / Equilibrage.JOUEUR_VITESSE_COURSE, 1.0)
	var y := _hauteur_tete + sin(_phase_balancement * 2.0) * amplitude
	tete.position.y = lerpf(tete.position.y, y, 1.0 - exp(-12.0 * delta))


## Nausée après la clope : la vue tangue et le champ de vision « respire ».
func _tanguer(delta: float) -> void:
	var i := EtatJeu.pauses.intensite_nausee()
	if i <= 0.0:
		if _temps_nausee > 0.0:
			_temps_nausee = 0.0
			camera.rotation.z = 0.0
			camera.fov = Parametres.fov
		return
	_temps_nausee += delta
	camera.rotation.z = sin(_temps_nausee * 2.6) * 0.09 * i
	camera.fov = Parametres.fov + sin(_temps_nausee * 3.4) * 7.0 * i


func _mettre_a_jour_cible() -> void:
	var nouvelle: Interactif = null
	if controles_actifs and rayon.is_colliding():
		var objet := rayon.get_collider()
		if objet is Interactif and (objet as Interactif).actif:
			nouvelle = objet as Interactif
	if nouvelle == cible:
		return
	if is_instance_valid(cible):
		cible.definir_survol(false)
	cible = nouvelle
	_annuler_maintien()
	if cible != null:
		cible.definir_survol(true)


func _gerer_interaction(delta: float) -> void:
	if cible == null or not controles_actifs:
		return
	var clic := not arme_en_main and not canne_en_main
	var appui := Input.is_action_pressed("interagir") or (clic and Input.is_action_pressed("action_principale"))
	var appui_initial := Input.is_action_just_pressed("interagir") or (clic and Input.is_action_just_pressed("action_principale"))
	if attendre_relachement:
		attendre_relachement = appui
		return

	if cible.duree_maintien <= 0.0:
		if appui_initial:
			_declencher()
		return

	if not appui:
		_annuler_maintien()
		return
	if appui_initial and cible.raison_blocage() != "":
		_declencher()   # affiche le refus immédiatement
		return
	if cible.raison_blocage() != "":
		_annuler_maintien()
		return
	_maintien += delta
	var duree := cible.duree_maintien * EtatJeu.profil.facteur_maintien() * EtatJeu.boulangerie.facteur_maintien() \
		* (1.0 - minf(EtatJeu.cartes.bonus("maintien"), 0.5))
	progression_maintien = clampf(_maintien / duree, 0.0, 1.0)
	if _maintien >= duree:
		# On enchaîne automatiquement tant que la touche reste enfoncée (jamais pénible).
		_maintien = 0.0
		_declencher()


func _annuler_maintien() -> void:
	_maintien = 0.0
	progression_maintien = -1.0


func _declencher() -> void:
	var raison := cible.raison_blocage()
	if raison != "":
		interaction_refusee.emit(cible, raison)
		return
	EtatJeu.incrementer_stat("actions_manuelles")
	cible.interagir(self)
	interaction_effectuee.emit(cible)
