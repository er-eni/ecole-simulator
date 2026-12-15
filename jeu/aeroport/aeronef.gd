class_name Aeronef
extends Node3D
## Mon exemplaire d'un aéronef, sorti dans le monde (voir Flotte) : il reste là où je le laisse. [E] pour le piloter.
##
## Pilotage inspiré d'Arma 3. Le manche est à la souris ou au clavier (piquer [avancer], cabrer [reculer], incliner
## [gauche/droite]) et l'appareil garde l'assiette qu'on lui donne ; palonniers [palonnier_gauche/droit]. Avion :
## [vol_monter/vol_descendre] la manette des gaz ; trop lent, il décroche ; [volets] abaisse la vitesse de décrochage,
## [sauter] freine. Hélicoptère : [vol_monter/vol_descendre] le collectif (lâché, il tient son altitude) ; le rotor porte
## dans son axe, donc pencher fait avancer ou glisser, avec de l'élan, et il faut cabrer pour freiner ; [vol_stationnaire]
## stationnaire automatique. [regard_libre] maintenu : tourner la tête. [vue] : extérieure ou cockpit. [vol_sortir] :
## descendre à terre, ou sauter en vol (l'appareil redescend seul et reste posé). Un écrasement assomme le pilote et
## détruit l'appareil (on en ressort un depuis le menu des véhicules).
## Le nez pointe vers -z (comme le joueur) : le cap envoyé aux autres joueurs est donc rotation.y.

## Vol quitté à terre ou en l'air : le pilote est rendu au joueur.
signal quitte
## L'appareil s'est écrasé : il disparaît.
signal detruit

const SOL_Y := 0.08
const TOUCHE_SOL := "vol_sortir"
## Altitude (m) où l'avion de largage se stabilise.
const ALT_LARGAGE := 160.0

## L'aéronef piloté par moi (pour la position envoyée aux autres joueurs), null à pied.
static var actif: Aeronef = null
## Dernière vue choisie (gardée d'un vol à l'autre).
static var vue_cockpit: bool = false
## Mon aéronef en vol de largage (le joueur est passager dans la soute) : les autres joueurs le voient voler.
static var en_largage: Aeronef = null
## Indications de mission affichées en bas des instruments : source (« fret », « course »…) -> texte.
static var indices: Dictionary = {}

var id: String = "ulm"
var donnees: Dictionary = {}
var joueur: Joueur
var zone: Interactif
var pilote: bool = false
var vitesse: float = 0.0
var gaz: float = 0.0
var vitesse_verticale: float = 0.0
var au_sol: bool = true
var volets: bool = false
var freins: bool = false
## Position du manche : x vers la droite, y vers soi (cabrer), de -1 à 1.
var manche: Vector2 = Vector2.ZERO
var camera: Camera3D

var _visuel: Node3D
var _etiquette: Label3D
var _tournants: Array[Node3D] = []
var _tang: float = 0.0
var _roul: float = 0.0
var _omega_tang: float = 0.0
var _omega_roul: float = 0.0
var _omega_lacet: float = 0.0
var _regime: float = 0.0             # les moteurs suivent la manette avec un temps de retard
var _vel_h: Vector3 = Vector3.ZERO   # hélicoptère : vitesse horizontale
var _manche_souris: Vector2 = Vector2.ZERO
var _manche_clavier: Vector2 = Vector2.ZERO
var _sans_souris: float = 1.0
var _decroche: float = 0.0
var _message: String = ""
var _message_reste: float = 0.0
var _ignorer: bool = false
var _envergure: float = 10.0
var _oeil: Vector3 = Vector3(0, 2, -1)
var _recul_camera: Vector3 = Vector3.ZERO
var _cap_camera := Vector3.ZERO   # hélicoptère de voltige : le cap suivi par la caméra
var _temps: float = 0.0
var _regime_affiche: float = 0.0   # 0 = hélices à l'arrêt, plus rien à animer
var _en_vol_depuis: float = 0.0   # depuis que je suis aux commandes (l'aide s'efface)
var _hud: CanvasLayer
var _instruments: InstrumentsVol
var _cockpit: Cockpit
var _auto: bool = false            # vol automatique de largage : le joueur est passager dans la soute
var _manche_auto: Vector2 = Vector2.ZERO
var _gaz_auto: float = 1.0
var _prev: Transform3D = Transform3D.IDENTITY
var _hud_passager: CanvasLayer
var _texte_passager: Label
var _sol: float = SOL_Y   # hauteur de la surface sous l'appareil : le sol, ou un toit où il peut se poser
var _av: Transform3D = Transform3D.IDENTITY   # position au début du pas : les contacts se cherchent entre elle et la nouvelle
var _points_choc: Array[Vector3] = []          # nez, queue et bouts d'ailes (repère de l'appareil)
var _corps_propres: Array[RID] = []            # les corps de l'appareil lui-même, que ses rayons ignorent
var _aide: Label
var _stationnaire: bool = false    # hélicoptère : stationnaire automatique
var _demarrage: float = 0.0        # hélicoptère : secondes avant que le rotor porte
var _tete: Vector2 = Vector2.ZERO  # regard libre : lacet et tangage de la tête (rad)


static func creer(parent: Node3D, p_id: String, p_joueur: Joueur = null) -> Aeronef:
	var a := Aeronef.new()
	a.id = p_id
	a.name = "Aeronef_" + p_id
	a.donnees = Equilibrage.AERONEFS[p_id]
	a.joueur = p_joueur
	a.rotation_order = EULER_ORDER_YXZ
	parent.add_child(a)
	a._construire()
	return a


func _construire() -> void:
	_envergure = float(DonneesAeroport.ENVERGURES[id])
	_visuel = ModelesAeronefs.construire(self, id)
	for n: Node in _visuel.find_children("*", "Node3D", true, false):
		if n.has_meta("tourne"):
			_tournants.append(n as Node3D)
	var e: Array = DonneesAeroport.EMPREINTES[id]
	var largeur: float = e[0]
	var hauteur: float = e[1]
	var longueur: float = e[2]
	var zc: float = e[3]
	_oeil = Vector3(0.0, hauteur * 0.78, zc - longueur * 0.32)
	if Soute.a_soute(id):
		Soute.collisions(self)   # soute creuse : on y entre par la rampe
	else:
		Construction.collision_boite(self, Vector3(largeur, hauteur * 0.8, longueur), Vector3(0, hauteur * 0.4 + 0.1, zc))
	_points_choc = [Vector3(0, hauteur * 0.5, zc - longueur * 0.5), Vector3(0, hauteur * 0.5, zc + longueur * 0.5),
		Vector3(-_envergure * 0.5, hauteur * 0.4, zc), Vector3(_envergure * 0.5, hauteur * 0.4, zc)]
	for c: Node in find_children("*", "CollisionObject3D", true, false):
		_corps_propres.append((c as CollisionObject3D).get_rid())
	zone = Construction.zone_interaction(self, Vector3(_envergure, hauteur, longueur), Vector3(0, hauteur * 0.5, zc),
		Textes.t("aero.piloter", {"nom": Textes.t("aero." + id)}), 0.0, _visuel)
	zone.verificateur = func() -> String: return "" if actif == null else "-"
	zone.interaction_terminee.connect(func(_j: Node) -> void: monter())
	if Soute.a_soute(id):
		_construire_poste_largage()
	_etiquette = Label3D.new()
	_etiquette.font = StyleJeu.police_noire
	_etiquette.font_size = 64
	_etiquette.pixel_size = 0.006 * maxf(1.0, _envergure / 14.0)
	_etiquette.outline_size = 14
	_etiquette.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
	_etiquette.modulate = Palette.ARGENT
	_etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiquette.visibility_range_end = 120.0
	_etiquette.text = "%s\n%s" % [Textes.t("aero." + id), Textes.t("aero.a_toi")]
	_etiquette.position = Vector3(0, hauteur + 2.2 + _envergure * 0.04, zc)
	add_child(_etiquette)
	camera = Camera3D.new()
	camera.top_level = true
	camera.far = 3000.0
	add_child(camera)


func _exit_tree() -> void:
	if actif == self:
		actif = null
	if en_largage == self:
		en_largage = null


## Pose l'appareil au sol, à l'arrêt, à cet endroit (repère de la scène) et à ce cap.
func poser(point: Vector3, cap: float) -> void:
	_sol = SOL_Y
	position = Vector3(point.x, SOL_Y, point.z)
	_tang = 0.0
	_roul = 0.0
	rotation = Vector3(0, cap, 0)
	_arreter()
	au_sol = true


func _arreter() -> void:
	vitesse = 0.0
	gaz = 0.0
	_regime = 0.0
	vitesse_verticale = 0.0
	_vel_h = Vector3.ZERO
	_omega_tang = 0.0
	_omega_roul = 0.0
	_omega_lacet = 0.0
	manche = Vector2.ZERO
	_manche_souris = Vector2.ZERO
	_manche_clavier = Vector2.ZERO
	_decroche = 0.0
	_stationnaire = false
	_demarrage = 0.0
	_tete = Vector2.ZERO


## Contact avec un autre véhicule : me voilà repoussé ; au sol je m'arrête net, en l'air je ne descends plus à travers.
func repousser(deplacement: Vector3) -> void:
	global_position += deplacement
	if au_sol:
		vitesse = 0.0
		_vel_h = Vector3.ZERO
	vitesse_verticale = maxf(vitesse_verticale, 0.0)
	if pilote and joueur != null:
		joueur.global_position = global_position


# ----- Monter, descendre, sauter -----

func monter() -> void:
	if joueur == null or actif != null or pilote or _auto:
		return
	joueur.liberer_cible()
	joueur.controles_actifs = false
	joueur.process_mode = Node.PROCESS_MODE_DISABLED
	joueur.collision_layer = 0
	pilote = true
	actif = self
	zone.actif = false
	_etiquette.visible = false
	_ignorer = true   # la touche qui a ouvert la porte ne doit pas la refermer
	_en_vol_depuis = 0.0
	_arreter()
	if bool(donnees["helico"]) and au_sol:
		_demarrage = Equilibrage.HELICO_DEMARRAGE_S
	_construire_hud()
	_placer_camera(1.0)
	camera.make_current()


func _rendre_joueur() -> void:
	joueur.process_mode = Node.PROCESS_MODE_INHERIT
	joueur.collision_layer = 2
	joueur.controles_actifs = true
	joueur.attendre_relachement = true
	joueur.camera.make_current()
	pilote = false
	_visuel.visible = true
	if _cockpit != null:
		_cockpit.visible = false
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	if actif == self:
		actif = null
	if _hud != null:
		_hud.queue_free()
		_hud = null
	quitte.emit()


func _laisser() -> void:
	zone.actif = true
	_etiquette.visible = true
	gaz = 0.0
	manche = Vector2.ZERO


## À terre : le pilote descend et l'aéronef reste là où il est.
func descendre() -> void:
	joueur.global_position = _point_de_descente()
	joueur.rotation.y = rotation.y
	joueur.velocity = Vector3.ZERO
	_rendre_joueur()
	_arreter()
	_laisser()


## Où poser le pilote : à côté du fuselage, du côté où il y a de quoi se tenir (sur un toit on ne descend pas dans le vide).
func _point_de_descente() -> Vector3:
	var e: Array = DonneesAeroport.EMPREINTES[id]
	var demi: float = float(e[0]) * 0.5 + 1.2
	var candidats: Array[Vector3] = [global_transform.basis.x * demi, -global_transform.basis.x * demi,
		global_transform.basis.x * (_envergure * 0.5 + 2.0), -global_transform.basis.x * (_envergure * 0.5 + 2.0),
		global_transform.basis.z * (float(e[2]) * 0.5 + 2.0), -global_transform.basis.z * (float(e[2]) * 0.5 + 2.0)]
	for c: Vector3 in candidats:
		var p := global_position + c
		if _surface_en(p) >= global_position.y - 0.6:
			return p + Vector3(0, 0.15, 0)
	return global_position + candidats[0] + Vector3(0, 0.15, 0)


## Hauteur de la surface (toit ou sol) sous ce point du monde.
func _surface_en(p: Vector3) -> float:
	var decal := global_position.y - position.y
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), Vector3(p.x, decal + SOL_Y - 1.0, p.z), Construction.COUCHE_TOIT)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return (r["position"] as Vector3).y if not r.is_empty() else decal


## En vol : le pilote saute (avec ou sans parachute, voir Chute) ; l'appareil redescend seul et reste posé.
func sauter() -> void:
	var avant := -global_transform.basis.z
	joueur.global_position = global_position + Vector3(0, 1.2, 0)
	joueur.velocity = Vector3(avant.x * vitesse * 0.5, vitesse_verticale * 0.5 + avant.y * vitesse * 0.5, avant.z * vitesse * 0.5)
	joueur.rotation.y = rotation.y
	_rendre_joueur()
	_laisser()


## L'aéronef touche le sol trop fort : le pilote est éjecté et assommé, l'appareil est détruit.
func ecraser() -> void:
	_fin_largage()
	if joueur != null and pilote:
		joueur.global_position = Vector3(global_position.x, _sol + 1.0, global_position.z)
		joueur.velocity = Vector3.ZERO
		_rendre_joueur()
		Effets.nombre_flottant(get_parent(), global_position + Vector3(0, 3.0, 0), Textes.t("aero.ecrase"), Palette.DANGER, 64)
		var monde := get_tree().get_first_node_in_group("monde_partage")
		if monde != null:
			monde.call("chute_violente")
	_arreter()
	detruit.emit()


# ----- Commandes -----

func _unhandled_input(event: InputEvent) -> void:
	if not pilote:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Parametres.mode_souris_jeu():
		var m := event as InputEventMouseMotion
		var k := 0.0035 * Parametres.sensibilite_souris
		var sens_y := -1.0 if Parametres.inverser_y else 1.0
		if Input.is_action_pressed("regard_libre"):
			_tete.x = clampf(_tete.x - m.screen_relative.x * k * 0.7, -2.6, 2.6)
			_tete.y = clampf(_tete.y - m.screen_relative.y * k * 0.7 * sens_y, -1.2, 1.2)
			return
		_manche_souris = (_manche_souris + Vector2(m.screen_relative.x * k, m.screen_relative.y * k * sens_y)).clamp(-Vector2.ONE, Vector2.ONE)
		_sans_souris = 0.0
	elif event.is_action_pressed("volets") and not bool(donnees["helico"]):
		volets = not volets
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("vol_stationnaire") and bool(donnees["helico"]):
		_stationnaire = not _stationnaire
		_dire(Textes.t("aero.stationnaire_oui" if _stationnaire else "aero.stationnaire_non"))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("vue"):
		vue_cockpit = not vue_cockpit
		_placer_camera(1.0)
		get_viewport().set_input_as_handled()


## Manche = souris (elle revient vite au milieu) + [avancer/reculer] (piquer, cabrer), [gauche/droite] et les flèches.
func _lire_manche(delta: float) -> void:
	if _auto:
		manche = _manche_auto
		return
	var clavier := Vector2(
		clampf(Input.get_axis("gauche", "droite") + Input.get_axis("regarder_gauche", "regarder_droite"), -1.0, 1.0),
		clampf(Input.get_axis("avancer", "reculer") + Input.get_axis("regarder_haut", "regarder_bas"), -1.0, 1.0))
	_manche_clavier = _manche_clavier.move_toward(clavier, 4.0 * delta)
	_sans_souris += delta
	if _sans_souris > 0.1:
		_manche_souris = _manche_souris.move_toward(Vector2.ZERO, 1.6 * delta)
	manche = (_manche_souris + _manche_clavier).clamp(-Vector2.ONE, Vector2.ONE)

func _process(delta: float) -> void:
	_temps += delta
	if _auto:
		_regime_affiche = 1.0
		_tourner_helices(delta)
		_actualiser_passager()
		return
	if not pilote:
		if _regime_affiche > 0.0:
			_regime_affiche = 0.0
			_tourner_helices(delta)
		return   # au repos : rien à faire à chaque image
	_regime_affiche = 1.0
	_tourner_helices(delta)
	if not Input.is_action_pressed("regard_libre"):
		_tete = _tete.move_toward(Vector2.ZERO, 6.0 * delta)
	_placer_camera(1.0 - exp(-6.0 * delta))
	if _cockpit != null and vue_cockpit:
		var coll := Input.get_axis("vol_descendre", "vol_monter") if bool(donnees["helico"]) else 0.0
		_cockpit.actualiser(manche, gaz, coll, delta)
	if _ignorer:
		_ignorer = Input.is_action_pressed(TOUCHE_SOL) or Input.is_action_pressed("action_principale")
	elif Input.is_action_just_pressed(TOUCHE_SOL):
		if au_sol and vitesse < 6.0:
			descendre()
			return
		sauter()
		return
	_message_reste -= delta
	_en_vol_depuis += delta
	_aide.modulate.a = clampf((Equilibrage.VOL_AIDE_S - _en_vol_depuis) * 0.5, 0.0, 1.0)
	_actualiser_hud()


func _physics_process(delta: float) -> void:
	_sol = _chercher_sol()
	_av = global_transform
	if _auto:
		_vol_auto(delta)
		if _verifier_collisions(delta):
			return
		_limiter_a_la_carte()
		_emporter_passager()
		return
	if not pilote:
		if not au_sol:
			_deriver(delta)
		return
	var avant := global_position
	if bool(donnees["helico"]):
		_vol_helico(delta)
	else:
		_vol_avion(delta)
	if not pilote:
		return   # écrasé pendant ce pas
	_pousser_par_le_vent(delta)
	if _heurter_tour(avant, delta):
		return
	if _verifier_collisions(delta):
		return
	_limiter_a_la_carte()
	if joueur != null:
		joueur.global_position = global_position
		joueur.rotation.y = rotation.y


## Le vent pousse un appareil qui ne touche pas le sol, de plus en plus fort avec l'altitude (voir Meteo).
func _pousser_par_le_vent(delta: float) -> void:
	if au_sol:
		return
	var prise := Equilibrage.VENT_PRISE * clampf((position.y - _sol) / Equilibrage.VENT_PRISE_ALTITUDE_M, 0.0, 1.0)
	position += MeteoCiel.vent_scene * prise * delta


## Cherche un contact entre la position d'avant le pas et celle d'après, du nez, de la queue et des bouts d'ailes (un
## rayon chacun). Un sol ou un toit n'est pas un obstacle (voir Aviation.choc). Vrai si l'appareil a été arrêté ou détruit.
func _verifier_collisions(delta: float) -> bool:
	if not is_inside_tree() or delta <= 0.0 or _points_choc.is_empty():
		return false
	var apres := global_transform
	if _av.origin.distance_squared_to(apres.origin) < 0.0001 and _av.basis.is_equal_approx(apres.basis):
		return false
	var espace := get_world_3d().direct_space_state
	for p in _points_choc:
		var a := _av * p
		var b := apres * p
		if a.distance_squared_to(b) < 0.000001:
			continue
		var q := PhysicsRayQueryParameters3D.create(a, b, Construction.COUCHE_MONDE)
		q.exclude = _corps_propres
		var r := espace.intersect_ray(q)
		if r.is_empty():
			continue
		var normale: Vector3 = r["normal"]
		var issue := Aviation.choc(normale, -((b - a) / delta).dot(normale))
		if issue == "":
			continue
		if issue == "ecrasement":
			_dire(Textes.t("aero.collision"))
			ecraser()
			return true
		global_transform = _av   # arrêté contre l'obstacle
		vitesse = 0.0
		_vel_h = Vector3.ZERO
		vitesse_verticale = maxf(vitesse_verticale, 0.0)
		return true
	return false


## Surface sous l'appareil : le sol, ou le dessus d'un toit posable (rayon vers le bas depuis un mètre au-dessus de ses roues).
func _chercher_sol() -> float:
	if not is_inside_tree():
		return SOL_Y
	var decal := global_position.y - position.y
	var depart := global_position + Vector3(0.0, 1.0, 0.0)
	var fin := Vector3(depart.x, decal + SOL_Y - 1.0, depart.z)
	if fin.y >= depart.y:
		return SOL_Y
	var q := PhysicsRayQueryParameters3D.create(depart, fin, Construction.COUCHE_TOIT)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return SOL_Y
	return maxf(SOL_Y, (r["position"] as Vector3).y - decal + SOL_Y)


## Sans pilote en l'air : l'appareil se remet à plat, ralentit et redescend jusqu'au sol, où il reste.
func _deriver(delta: float) -> void:
	var avant := global_position
	_noter_assiette()
	_tang = move_toward(_tang, 0.0, 0.6 * delta)
	_roul = move_toward(_roul, 0.0, 0.8 * delta)
	rotation.x = _tang
	rotation.z = _roul
	vitesse = move_toward(vitesse, 0.0, 12.0 * delta)
	vitesse_verticale = move_toward(vitesse_verticale, -20.0, 12.0 * delta)
	position += Basis(Vector3.UP, rotation.y) * Vector3(0, 0, -vitesse * delta)
	position.y = maxf(position.y + vitesse_verticale * delta, _sol)
	if _heurter_tour(avant, delta):
		return
	_limiter_a_la_carte()
	if position.y <= _sol + 0.001:
		poser(position, rotation.y)


## La tour derrière le casino est le seul bâtiment qu'on percute : lancé, l'appareil la casse et s'écrase avec elle ;
## doucement, elle l'arrête. Vrai si l'appareil est détruit.
func _heurter_tour(avant: Vector3, delta: float) -> bool:
	var tour := get_tree().get_first_node_in_group("tour_hotel") as TourHotel
	if tour == null or not tour.touchee_par(global_position, _envergure) or tour.touchee_par(avant, _envergure):
		return false
	var trajet := global_position - avant
	if trajet.length() >= Equilibrage.TOUR_CRASH_VITESSE * delta:
		tour.percuter(global_position, trajet.normalized())
		ecraser()
		return true
	global_position = avant
	vitesse = 0.0
	_vel_h = Vector3.ZERO
	vitesse_verticale = minf(vitesse_verticale, 0.0)
	if pilote and joueur != null:
		joueur.global_position = global_position
	return false


# ----- Vol : avion -----

## Vitesse de décollage (plus basse volets sortis).
func vitesse_decollage() -> float:
	return float(donnees["decollage"]) * (Equilibrage.VOL_VOLETS_DECROCHAGE if volets else 1.0)


func _vol_avion(delta: float) -> void:
	_lire_manche(delta)
	var vmax: float = donnees["vitesse"]
	var agilite: float = donnees["agilite"]
	var v_dec := vitesse_decollage()
	var v_decroche := v_dec * 0.8

	# Moteur : la manette reste où on la met, le régime la suit.
	if _auto:
		gaz = _gaz_auto
	else:
		gaz = clampf(gaz + Input.get_axis("vol_descendre", "vol_monter") * 0.6 * delta, 0.0, 1.0)
	var palonnier := 0.0 if _auto else Input.get_axis("palonnier_gauche", "palonnier_droit")
	_regime = move_toward(_regime, gaz, 0.8 * delta)

	# Vitesse : poussée contre traînée (la vitesse maximale est atteinte à plein gaz, à plat).
	var poussee := vmax * float(donnees["accel"])
	var trainee := poussee / (vmax * vmax) * vitesse * vitesse * (1.5 if volets else 1.0)
	# Freins : la touche dédiée, ou « moins de gaz » maintenu quand ils sont déjà coupés au sol.
	freins = not _auto and (Input.is_action_pressed("sauter") or (au_sol and gaz <= 0.0 and Input.is_action_pressed("vol_descendre")))
	if freins:
		trainee += 14.0 if au_sol else poussee * 0.8
	if au_sol and gaz < 0.05:
		trainee += 1.2   # roulement
	vitesse += (_regime * poussee - trainee - (-transform.basis.z.y) * Equilibrage.VOL_GRAVITE_PENTE) * delta
	vitesse = clampf(vitesse, 0.0, vmax * 1.35)

	# Les gouvernes n'ont d'effet qu'avec de l'air sur les ailes.
	var efficacite := clampf(vitesse / (v_dec * 1.1), 0.0, 1.0)
	if au_sol:
		_omega_tang = 0.0
		_omega_roul = 0.0
		_roul = move_toward(_roul, 0.0, 2.5 * delta)
		# On lève le nez à la vitesse de décollage seulement.
		if vitesse >= v_dec * 0.95 and manche.y > 0.05:
			_tang = minf(_tang + manche.y * 0.6 * agilite * delta, 0.35)
		else:
			_tang = move_toward(_tang, 0.0, 1.0 * delta)
		# Au sol : direction à la roulette de nez.
		var braquage := -clampf(manche.x + palonnier, -1.0, 1.0) * clampf(vitesse / 5.0, 0.0, 1.0) * (1.0 - clampf(vitesse / (v_dec * 1.3), 0.0, 0.7))
		rotation.y += braquage * 0.8 * delta
		rotation.x = _tang
		rotation.z = _roul
	else:
		_piloter_en_l_air(delta, agilite, efficacite, v_dec)
		_tourner_autour_de(Vector3.UP, -palonnier * Equilibrage.VOL_PALONNIER * efficacite * delta)
		_noter_assiette()

	# Décrochage : trop lent, le nez tombe et l'appareil s'enfonce.
	_decroche = 0.0 if au_sol else clampf(1.0 - vitesse / v_decroche, 0.0, 1.0)
	if not au_sol:
		_faire_tomber_le_nez(_decroche * 1.1 * delta)
		_visuel.rotation.z = sin(_temps * 23.0) * 0.03 * _decroche   # l'appareil tremble, sans changer de cap
	else:
		_visuel.rotation.z = 0.0
	var enfoncement := 0.0
	if not au_sol:
		enfoncement = _decroche * 16.0 + clampf(1.0 - vitesse / v_dec, 0.0, 1.0) * 4.0

	var avant := -transform.basis.z
	var vy := avant.y * vitesse - enfoncement
	var y_suivant := position.y + vy * delta
	if y_suivant <= _sol:
		if not au_sol:
			_noter_assiette()
			_toucher(vy)
			if vy < -Equilibrage.VOL_ECRASEMENT_VITESSE or absf(_roul) > 0.7 or _tang < -0.4:
				ecraser()
				return
		var plat := Vector3(avant.x, 0.0, avant.z)
		if plat.length() > 0.001:
			position += plat.normalized() * vitesse * delta
		position.y = _sol
		au_sol = true
		# On se retrouve à plat sur la piste, le nez au plus à l'horizontale.
		_noter_assiette()
		_tang = maxf(_tang, 0.0)
		_roul = 0.0
		rotation = Vector3(_tang, rotation.y, 0.0)
		vitesse_verticale = 0.0
	else:
		position += Vector3(avant.x * vitesse, vy, avant.z * vitesse) * delta
		au_sol = position.y <= _sol + 0.05   # en rase-mottes : encore « au sol » (évite de clignoter entre sol et air)
		vitesse_verticale = vy


## En l'air l'appareil est libre dans les trois axes : tangage (boucles), roulis (tonneaux, vol dos), et le virage vient de
## l'inclinaison des ailes. L'assiette est une base orthonormée, jamais bornée par des angles : on peut passer sur le dos.
func _piloter_en_l_air(delta: float, agilite: float, efficacite: float, v_dec: float) -> void:
	_omega_tang = move_toward(_omega_tang, manche.y * Equilibrage.VOL_TANGAGE_MAX * agilite * efficacite, 2.2 * delta)
	_omega_roul = move_toward(_omega_roul, -manche.x * Equilibrage.VOL_ROULIS_MAX * agilite * efficacite, 5.0 * delta)
	var b := transform.basis.orthonormalized()
	b = b * Basis(Vector3.RIGHT, _omega_tang * delta) * Basis(Vector3.BACK, _omega_roul * delta)
	# Virage : la portance, penchée, tire l'appareil de côté (autour de la verticale). En virage serré le nez descend, il faut tirer.
	var avant := -b.z
	var droite := avant.cross(Vector3.UP)
	if droite.length() > 0.2:
		droite = droite.normalized()
		var cote := b.y.dot(droite)
		var lacet := -Equilibrage.VOL_VIRAGE_G * cote / maxf(b.y.y, 0.35) / maxf(vitesse, v_dec) * delta
		b = Basis(Vector3.UP, lacet) * b
	transform.basis = b.orthonormalized()
	_faire_tomber_le_nez((1.0 - transform.basis.y.y) * 0.14 * delta)
	_noter_assiette()
	# Stable aux commandes lâchées, tant qu'on n'est pas franchement sur le dos ou à la verticale.
	if absf(manche.x) < 0.05 and absf(_roul) < 1.3:
		_tourner_autour_de(Vector3.BACK, move_toward(0.0, -_roul, Equilibrage.VOL_STABILITE_ROULIS * delta) if absf(_roul) > 0.0 else 0.0)
	if absf(manche.y) < 0.05 and absf(_tang) < 0.9 and transform.basis.y.y > 0.3:
		_tourner_autour_de(Vector3.RIGHT, move_toward(0.0, -_tang, 0.07 * delta) if absf(_tang) > 0.0 else 0.0)
	_noter_assiette()


## Tourne l'appareil autour d'un de ses axes (repère de l'appareil).
func _tourner_autour_de(axe: Vector3, angle: float) -> void:
	if angle != 0.0:
		transform.basis = (transform.basis * Basis(axe, angle)).orthonormalized()


## Le poids ramène le nez vers le sol, quelle que soit l'assiette (même sur le dos).
func _faire_tomber_le_nez(angle: float) -> void:
	if angle <= 0.0:
		return
	var avant := -transform.basis.z
	var axe := avant.cross(Vector3.DOWN)
	if axe.length() < 0.001:
		return   # déjà à la verticale, le nez en bas
	transform.basis = (Basis(axe.normalized(), angle) * transform.basis).orthonormalized()


## Tangage et roulis vus par les instruments et les règles d'atterrissage (valeurs d'Euler de l'assiette).
func _noter_assiette() -> void:
	var e := transform.basis.get_euler(EULER_ORDER_YXZ)
	_tang = e.x
	_roul = e.z


## Note l'atterrissage, comme un instructeur.
func _toucher(vy: float) -> void:
	if vy > -0.4 and position.y < _sol + 0.2:
		return   # simple rebond de roulage
	_dire(Textes.t("aero.atterrissage_parfait" if vy > -2.5 else ("aero.atterrissage_bon" if vy > -6.0 else "aero.atterrissage_brutal")))


func _dire(texte: String) -> void:
	_message = texte
	_message_reste = 3.0


# ----- Vol : hélicoptère -----

## Le rotor porte dans son axe : penché, il fait avancer ou glisser. L'élan se garde, on cabre pour freiner. En croisière
## l'inclinaison fait virer et l'appareil suit son nez ; en stationnaire la souris pivote.
func _vol_helico(delta: float) -> void:
	if bool(donnees.get("voltige", false)):
		_vol_voltige(delta)
		return
	_lire_manche(delta)
	var vmax: float = donnees["vitesse"]
	var agilite: float = donnees["agilite"]
	var g := Equilibrage.HELICO_GRAVITE
	var rapidite := _vel_h.length()
	var croisiere := clampf((rapidite - 6.0) / 10.0, 0.0, 1.0)
	var cap := Basis(Vector3.UP, rotation.y)

	# Collectif : monter, descendre ; relâché, l'appareil tient son altitude.
	_demarrage = maxf(_demarrage - delta, 0.0)
	var collectif := Input.get_axis("vol_descendre", "vol_monter") if _demarrage <= 0.0 else 0.0
	var cible_v := collectif * Equilibrage.HELICO_MONTEE * agilite
	if cible_v < 0.0:
		# L'arrondi : près du sol la descente ralentit d'elle-même.
		cible_v = maxf(cible_v, -maxf(2.5, (position.y - _sol) * 1.1))

	# Cyclique : l'assiette reste où on la met (le roulis revient doucement), sauf en stationnaire automatique.
	var roulis_cmd := clampf(_manche_clavier.x + _manche_souris.x * croisiere, -1.0, 1.0)
	if au_sol:
		_tang = move_toward(_tang, 0.0, 1.5 * delta)
		_roul = move_toward(_roul, 0.0, 1.5 * delta)
	elif _stationnaire:
		var frein := (-_vel_h * 0.7).limit_length(g * tan(Equilibrage.HELICO_STATIONNAIRE_INCLINAISON))
		_tang = move_toward(_tang, -atan(frein.dot(cap * Vector3(0, 0, -1)) / g), 0.8 * delta)
		_roul = move_toward(_roul, -atan(frein.dot(cap * Vector3(1, 0, 0)) / g), 0.8 * delta)
	else:
		_tang = clampf(_tang + manche.y * Equilibrage.HELICO_TANGAGE * agilite * delta, -0.7, 0.7)
		_roul = clampf(_roul - roulis_cmd * Equilibrage.HELICO_ROULIS * agilite * delta, -0.9, 0.9)
		if absf(manche.y) < 0.05:
			_tang = move_toward(_tang, 0.0, 0.03 * delta)
		if absf(roulis_cmd) < 0.05:
			_roul = move_toward(_roul, 0.0, 0.3 * delta)

	# Lacet : palonniers (moins mordants à grande vitesse), souris en stationnaire, virage incliné en croisière.
	var palonnier := clampf(Input.get_axis("palonnier_gauche", "palonnier_droit") + _manche_souris.x * (1.0 - croisiere), -1.0, 1.0)
	var lacet := -palonnier * 1.3 * agilite * (1.0 - 0.6 * clampf(rapidite / vmax, 0.0, 1.0)) + g * tan(_roul) / maxf(rapidite, 12.0) * croisiere
	_omega_lacet = move_toward(_omega_lacet, 0.0 if au_sol else lacet, 4.0 * delta)
	rotation.y += _omega_lacet * delta
	rotation.x = _tang
	rotation.z = _roul

	# Poussée du rotor : juste ce qu'il faut pour la vitesse verticale voulue, jusqu'à 1,7 g.
	var haut := transform.basis.y.normalized()
	# Même en freinant une montée, le rotor porte encore (sinon le manche n'aurait plus aucun effet).
	var accel_v := clampf((cible_v - vitesse_verticale) * 5.0, -Equilibrage.HELICO_GRAVITE * 0.5, Equilibrage.HELICO_ACCEL_VERTICALE)
	var poussee := clampf((g + accel_v) / maxf(haut.y, 0.35), 0.0, g * 1.7)
	if not au_sol or collectif > 0.0:
		vitesse_verticale += (haut.y * poussee - g) * delta
	var devant := Basis(Vector3.UP, rotation.y) * Vector3(0, 0, -1)
	if au_sol:
		_vel_h *= exp(-6.0 * delta)
	else:
		_vel_h += Vector3(haut.x, 0.0, haut.z) * poussee * delta
		_vel_h -= _vel_h * minf((0.03 + 0.003 * _vel_h.length()) * delta, 1.0)
		var cote := Basis(Vector3.UP, rotation.y) * Vector3(1, 0, 0)
		_vel_h -= cote * _vel_h.dot(cote) * minf(0.8 * croisiere * delta, 1.0)
	_vel_h = _vel_h.limit_length(vmax * 1.25)
	vitesse = _vel_h.dot(devant)

	position += _vel_h * delta
	var etait_au_sol := au_sol
	position.y = maxf(position.y + vitesse_verticale * delta, _sol)
	au_sol = position.y <= _sol + 0.05
	if au_sol:
		if not etait_au_sol:
			if vitesse_verticale < -Equilibrage.VOL_ECRASEMENT_VITESSE or _vel_h.length() > Equilibrage.HELICO_ATTERRISSAGE_VMAX \
					or absf(_roul) > 0.6 or absf(_tang) > 0.6:
				ecraser()
				return
			_toucher(vitesse_verticale)
		vitesse_verticale = maxf(vitesse_verticale, 0.0)

# ----- Vol : hélicoptère de voltige -----

## Rien n'est bridé : l'appareil tourne librement sur ses trois axes (boucles, tonneaux, vol sur le dos) et garde
## l'assiette qu'on lui laisse ; le rotor pousse dans son axe et l'élan se garde dans les trois directions. Manche
## lâché et pas trop penché, il tient son altitude ; au-delà de 60°, c'est au collectif de le faire.
func _vol_voltige(delta: float) -> void:
	_lire_manche(delta)
	var vmax: float = donnees["vitesse"]
	var agilite: float = donnees["agilite"]
	var g := Equilibrage.HELICO_GRAVITE
	_demarrage = maxf(_demarrage - delta, 0.0)
	var collectif := Input.get_axis("vol_descendre", "vol_monter") if _demarrage <= 0.0 else 0.0
	var palonnier := Input.get_axis("palonnier_gauche", "palonnier_droit")
	var vel := _vel_h + Vector3(0.0, vitesse_verticale, 0.0)

	if au_sol:
		# Posé : à plat, on peut seulement pivoter une fois en l'air.
		_omega_tang = 0.0
		_omega_roul = 0.0
		_omega_lacet = 0.0
		_noter_assiette()
		_tang = move_toward(_tang, 0.0, 1.5 * delta)
		_roul = move_toward(_roul, 0.0, 1.5 * delta)
		rotation = Vector3(_tang, rotation.y, _roul)
	elif _stationnaire:
		# Stationnaire automatique : il se redresse de n'importe quelle position, puis freine.
		var cap := Basis(Vector3.UP, rotation.y)
		var frein := (-_vel_h).limit_length(g * tan(Equilibrage.VOLTIGE_STATIONNAIRE_INCLINAISON))
		var cible := cap * Basis(Vector3.RIGHT, -atan(frein.dot(cap * Vector3(0, 0, -1)) / g)) \
			* Basis(Vector3.BACK, -atan(frein.dot(cap * Vector3(1, 0, 0)) / g))
		var q := transform.basis.get_rotation_quaternion().slerp(cible.get_rotation_quaternion(), minf(2.5 * delta, 1.0))
		transform.basis = Basis(q)
		_omega_tang = 0.0
		_omega_roul = 0.0
		_omega_lacet = 0.0
	else:
		_omega_tang = move_toward(_omega_tang, manche.y * Equilibrage.VOLTIGE_TANGAGE * agilite, 7.0 * delta)
		_omega_roul = move_toward(_omega_roul, -manche.x * Equilibrage.VOLTIGE_ROULIS * agilite, 12.0 * delta)
		_omega_lacet = move_toward(_omega_lacet, -palonnier * Equilibrage.VOLTIGE_LACET * agilite, 7.0 * delta)
		transform.basis = (transform.basis.orthonormalized() * Basis(Vector3.RIGHT, _omega_tang * delta) * Basis(Vector3.BACK, _omega_roul * delta)
			* Basis(Vector3.UP, _omega_lacet * delta)).orthonormalized()
		# En vitesse le nez suit la trajectoire (la queue fait girouette), ce qui donne de vrais virages inclinés.
		if absf(palonnier) < 0.05 and transform.basis.y.y > 0.3 and _vel_h.length() > 8.0:
			var nez := Vector3(-transform.basis.z.x, 0.0, -transform.basis.z.z)
			if nez.length() > 0.2 and nez.normalized().dot(_vel_h.normalized()) > 0.0:
				var ecart := nez.signed_angle_to(_vel_h, Vector3.UP)
				var part := clampf((_vel_h.length() - 8.0) / 15.0, 0.0, 1.0)
				transform.basis = (Basis(Vector3.UP, clampf(ecart, -1.0, 1.0) * 1.4 * part * delta) * transform.basis).orthonormalized()
	_noter_assiette()

	# Poussée du rotor, dans son axe.
	var haut := transform.basis.y.normalized()
	var poussee := g
	if collectif > 0.01:
		poussee = g * (1.0 + collectif * (Equilibrage.VOLTIGE_POUSSEE_MAX - 1.0))
	elif collectif < -0.01:
		poussee = g * (1.0 + collectif)
	elif haut.y > 0.5:
		poussee = clampf((g - vitesse_verticale * 2.0) / haut.y, 0.0, g * Equilibrage.VOLTIGE_POUSSEE_MAX)
	if haut.y < 0.0:
		poussee *= Equilibrage.VOLTIGE_POUSSEE_DOS   # sur le dos le rotor mord beaucoup moins : les boucles passent
	if _demarrage > 0.0:
		poussee = 0.0
	if not au_sol or (collectif > 0.0 and poussee > g):
		vel += (haut * poussee + Vector3(0.0, -g, 0.0)) * delta
		vel -= vel * minf((0.02 + 0.0018 * vel.length()) * delta, 1.0)
		if collectif == 0.0 and haut.y > 0.8:
			vel.y -= vel.y * minf(0.6 * delta, 1.0)
	if au_sol:
		vel.x *= exp(-6.0 * delta)
		vel.z *= exp(-6.0 * delta)
	_vel_h = Vector3(vel.x, 0.0, vel.z).limit_length(vmax * 1.25)
	vitesse_verticale = clampf(vel.y, -vmax, vmax * 0.6)
	# L'arrondi : appareil à plat et collectif baissé, il freine tout seul près du sol.
	if not au_sol and collectif < -0.01 and haut.y > 0.85:
		vitesse_verticale = maxf(vitesse_verticale, -maxf(2.5, (position.y - _sol) * 1.2))
	vitesse = _vel_h.dot(Basis(Vector3.UP, rotation.y) * Vector3(0, 0, -1))

	position += _vel_h * delta
	var etait_au_sol := au_sol
	position.y = maxf(position.y + vitesse_verticale * delta, _sol)
	au_sol = position.y <= _sol + 0.05
	if au_sol:
		if not etait_au_sol:
			if vitesse_verticale < -Equilibrage.VOL_ECRASEMENT_VITESSE or _vel_h.length() > Equilibrage.HELICO_ATTERRISSAGE_VMAX \
					or transform.basis.y.y < cos(0.6):
				ecraser()
				return
			_toucher(vitesse_verticale)
		vitesse_verticale = maxf(vitesse_verticale, 0.0)


## Reste dans la carte (mur d'enceinte) et sous le plafond.
func _limiter_a_la_carte() -> void:
	var centre := MondeJeu.centre()
	var d := Vector2(position.x - centre.x, position.z - centre.z)
	var rayon_max := DonneesReseau.RAYON_MONDE - Equilibrage.VOL_MARGE_BORD
	if d.length() > rayon_max:
		d = d.normalized() * rayon_max
		position.x = centre.x + d.x
		position.z = centre.z + d.y
		vitesse *= 0.98
		_vel_h *= 0.95
	if position.y > Equilibrage.VOL_PLAFOND:
		position.y = Equilibrage.VOL_PLAFOND


func _tourner_helices(delta: float) -> void:
	var rapide := 0.0
	if pilote or _auto:
		rapide = 30.0 * (1.0 - 0.8 * _demarrage / Equilibrage.HELICO_DEMARRAGE_S) if bool(donnees["helico"]) else 8.0 + _regime * 60.0
	for n: Node3D in _tournants:
		n.rotate_object_local(n.get_meta("tourne") as Vector3, rapide * delta)


# ----- Caméra et instruments -----

func _placer_camera(poids: float) -> void:
	_visuel.visible = not vue_cockpit
	if vue_cockpit and _cockpit == null:
		_cockpit = Cockpit.creer(self, id, bool(donnees["helico"]))
		_cockpit.position = _oeil
	if _cockpit != null:
		_cockpit.visible = vue_cockpit
	var secousse := 0.02 * _decroche * _envergure * 0.2
	camera.h_offset = sin(_temps * 31.0) * secousse
	camera.v_offset = cos(_temps * 27.0) * secousse
	var vmax: float = donnees["vitesse"]
	var elan := clampf(absf(vitesse) / vmax, 0.0, 1.0)
	if vue_cockpit:
		var regard := global_basis.orthonormalized() * Basis(Vector3.UP, _tete.x) * Basis(Vector3.RIGHT, _tete.y)
		camera.global_transform = Transform3D(regard, global_transform * _oeil)
		camera.fov = 40.0 if pilote and Input.is_action_pressed("viser") else 75.0 + elan * 8.0
		camera.near = 0.05
		return
	var cap := Basis(Vector3.UP, rotation.y) * Vector3(0, 0, -1)
	var pente := _tang * 0.6
	if bool(donnees.get("voltige", false)):
		# En pleine boucle ou sur le dos, la caméra garde son dernier cap au lieu de sauter de l'autre côté.
		var nez := -global_basis.z.normalized()
		var plat := Vector3(nez.x, 0.0, nez.z)
		var droit := global_basis.y.normalized().y > 0.35 and plat.length() > 0.3
		if droit or _cap_camera == Vector3.ZERO:
			_cap_camera = plat.normalized() if plat.length() > 0.3 else cap
		cap = _cap_camera
		pente = asin(clampf(nez.y, -0.8, 0.8)) * 0.6 if droit else 0.0
	var sens := (cap * cos(pente) + Vector3.UP * sin(pente)).normalized()
	var dist := _envergure * 0.9 + 10.0
	var haut := _envergure * 0.18 + 3.0
	var recul := -sens * dist + Vector3(0, haut, 0)
	_recul_camera = recul if poids >= 1.0 or _recul_camera == Vector3.ZERO else _recul_camera.lerp(recul, poids)
	var tour_de_tete := Basis(Vector3.UP, _tete.x)
	var oeil := global_position + tour_de_tete * _recul_camera + Vector3(0, -_tete.y * dist * 0.6, 0)
	oeil.y = maxf(oeil.y, _sol + 1.2)
	camera.global_position = oeil
	var haut_cam := Vector3.UP.lerp(global_basis.y.normalized(), 0.25).normalized()
	camera.look_at(global_position + Vector3(0, haut * 0.25, 0) + tour_de_tete * sens * dist * 0.35, haut_cam)
	camera.fov = 40.0 if pilote and Input.is_action_pressed("viser") else 66.0 + elan * 14.0
	camera.near = 0.1


func _construire_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 8   # sous l'argent et la mini-carte, que la planche de bord ne doit pas cacher
	add_child(_hud)
	_instruments = InstrumentsVol.new()
	_hud.add_child(_instruments)
	_aide = StyleJeu.label("", 20, Color.WHITE)
	_aide.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aide.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aide.offset_top = 118.0
	_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aide.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.15, 0.95))
	_aide.add_theme_constant_override("outline_size", 6)
	_aide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_aide)
	var touches := {"av": Parametres.nom_touche("avancer"), "re": Parametres.nom_touche("reculer"), "ga": Parametres.nom_touche("gauche"),
		"dr": Parametres.nom_touche("droite"), "mo": Parametres.nom_touche("vol_monter"), "de": Parametres.nom_touche("vol_descendre"),
		"pg": Parametres.nom_touche("palonnier_gauche"), "pd": Parametres.nom_touche("palonnier_droit"),
		"st": Parametres.nom_touche("vol_stationnaire"), "al": Parametres.nom_touche("regard_libre"), "sa": Parametres.nom_touche("sauter"),
		"so": Parametres.nom_touche("vol_sortir"), "vo": Parametres.nom_touche("volets"), "vu": Parametres.nom_touche("vue")}
	var aide := "aero.aide_avion"
	if bool(donnees["helico"]):
		aide = "aero.aide_voltige" if bool(donnees.get("voltige", false)) else "aero.aide_helico"
	_aide.text = Textes.t(aide, touches)

func _actualiser_hud() -> void:
	if _instruments == null:
		return
	var monde_avant := MondeJeu.vers_monde(global_position - global_basis.z) - MondeJeu.vers_monde(global_position)
	_instruments.vitesse_kmh = (_vel_h.length() if bool(donnees["helico"]) else absf(vitesse)) * 3.6
	_instruments.altitude = maxf(position.y - _sol, 0.0)
	_instruments.vario = vitesse_verticale
	_instruments.cap_deg = fposmod(rad_to_deg(atan2(monde_avant.x, monde_avant.z)), 360.0)
	_instruments.tangage = _tang
	_instruments.roulis = _roul
	_instruments.helico = bool(donnees["helico"])
	_instruments.gaz = gaz
	_instruments.manche = manche
	_instruments.stationnaire = _stationnaire
	_instruments.volets = volets
	_instruments.freins = freins and au_sol
	_instruments.cockpit = vue_cockpit
	var alerte := ""
	if _decroche > 0.02:
		alerte = Textes.t("aero.decrochage")
	elif not au_sol and vitesse_verticale < -Equilibrage.VOL_ECRASEMENT_VITESSE * 0.8 and position.y < 60.0:
		alerte = Textes.t("aero.redresse")
	_instruments.alerte = alerte
	var bas := _message if _message_reste > 0.0 else ""
	if _demarrage > 0.0:
		bas = Textes.t("aero.demarrage")
	if bas == "" and not au_sol and not EtatJeu.aviation.parachute and _en_vol_depuis < 20.0:
		bas = Textes.t("aero.sans_parachute")
	if bas == "":
		bas = "\n".join(PackedStringArray(indices.values())) if not indices.is_empty() else Meteo.texte(MeteoCiel.actuelle)
	_instruments.message = bas
	_instruments.queue_redraw()


# ----- Soute et largage -----

func _construire_poste_largage() -> void:
	var y := Soute.PLANCHER_Y
	var poste := Construction.zone_interaction(self, Vector3(0.9, 1.3, 0.6), Vector3(-0.55, y + 0.7, Soute.Z_AVANT + 0.3), Textes.t("aero.largage"))
	poste.verificateur = func() -> String: return "" if _peut_larguer() else "-"
	poste.interaction_terminee.connect(func(_j: Node) -> void: lancer_largage())
	var porte := Construction.zone_interaction(self, Vector3(0.8, 1.9, 0.5), Vector3(0.55, y + 1.0, Soute.Z_AVANT + 0.3),
		Textes.t("aero.piloter", {"nom": Textes.t("aero." + id)}))
	porte.verificateur = func() -> String: return "" if (actif == null and not _auto and au_sol) else "-"
	porte.interaction_terminee.connect(func(_j: Node) -> void: monter())


## Le joueur est-il dans la soute (rampe comprise) ?
func joueur_dans_soute() -> bool:
	return joueur != null and is_instance_valid(joueur) and Soute.dedans(to_local(joueur.global_position))


func _peut_larguer() -> bool:
	return joueur != null and not pilote and not _auto and au_sol and actif == null and joueur_dans_soute()


## Décollage automatique : l'avion monte à ALT_LARGAGE et tourne autour de la carte ; le joueur reste libre de ses
## mouvements dans la soute et saute par la rampe (voir Chute pour le parachute).
func lancer_largage() -> void:
	if not _peut_larguer():
		return
	_arreter()
	_auto = true
	en_largage = self
	_gaz_auto = 1.0
	gaz = 1.0
	zone.actif = false
	_etiquette.visible = false
	_prev = global_transform
	_hud_passager = CanvasLayer.new()
	_hud_passager.layer = 8
	add_child(_hud_passager)
	_texte_passager = StyleJeu.label("", 24, Color.WHITE, true)
	_texte_passager.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_texte_passager.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_texte_passager.offset_top = 118.0
	_texte_passager.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texte_passager.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.15, 0.95))
	_texte_passager.add_theme_constant_override("outline_size", 6)
	_texte_passager.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_passager.add_child(_texte_passager)


func _actualiser_passager() -> void:
	if _texte_passager != null:
		_texte_passager.text = Textes.t("aero.largage_aide", {"alt": int(maxf(position.y - _sol, 0.0)), "parachute": Parametres.nom_touche("sauter")})


## Pilote automatique du largage : décollage plein gaz, montée à ALT_LARGAGE, puis palier en virant vers le centre
## de la carte dès qu'on s'en éloigne trop (le mur d'enceinte est à DonneesReseau.RAYON_MONDE).
func _vol_auto(delta: float) -> void:
	var alt := position.y - _sol
	var m := Vector2.ZERO
	if au_sol:
		m.y = 1.0 if vitesse >= vitesse_decollage() * 0.97 else 0.0
	else:
		var cible := 0.22 if alt < ALT_LARGAGE - 30.0 else clampf((ALT_LARGAGE - alt) * 0.006, -0.1, 0.1)
		m.y = clampf((cible - _tang) * 3.0, -1.0, 1.0)
		var centre := MondeJeu.centre()
		var vers := Vector2(centre.x - position.x, centre.z - position.z)
		var erreur := 0.0
		if vers.length() > 380.0 and alt > 25.0:
			erreur = angle_difference(rotation.y, atan2(-vers.x, -vers.y))
		var roulis_voulu := clampf(erreur * 1.2, -0.5, 0.5)
		m.x = clampf((_roul - roulis_voulu) * 3.0, -1.0, 1.0)
	_manche_auto = m
	_gaz_auto = 1.0 if alt < ALT_LARGAGE - 20.0 else 0.7
	_vol_avion(delta)


## Le passager suit l'appareil (sol mobile) tant qu'il est dans la soute ; en la quittant (par la rampe) il saute :
## il garde une partie de la vitesse de l'avion et l'appareil redescend seul.
func _emporter_passager() -> void:
	if joueur == null or not is_instance_valid(joueur):
		_fin_largage()
		return
	var rel := _prev.affine_inverse() * joueur.global_position
	if Soute.dedans(rel):
		var yaw := rotation.y - _prev.basis.get_euler(EULER_ORDER_YXZ).y
		joueur.global_position = global_transform * rel
		joueur.rotation.y += yaw
		_prev = global_transform
		return
	var avant := -global_transform.basis.z
	if au_sol:
		_arreter()
		joueur.velocity = Vector3.ZERO
	else:
		joueur.velocity = avant * vitesse * 0.6 + Vector3(0, vitesse_verticale * 0.5, 0)
	_fin_largage()


func _fin_largage() -> void:
	if not _auto:
		return
	_auto = false
	if en_largage == self:
		en_largage = null
	_manche_auto = Vector2.ZERO
	if _hud_passager != null:
		_hud_passager.queue_free()
		_hud_passager = null
		_texte_passager = null
	_laisser()
