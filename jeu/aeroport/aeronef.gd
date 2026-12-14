class_name Aeronef
extends Node3D
## Mon exemplaire d'un aéronef, sorti dans le monde (voir Flotte) : il reste là où je le laisse. [E] pour le piloter.
##
## Pilotage façon simulateur. Avion : [avancer/reculer] la manette des gaz, le manche à la souris (ou les flèches et
## [gauche/droite]) : on tire vers soi pour cabrer, on incline pour virer, avec l'inertie de l'appareil ; trop lent, il
## décroche ; [volets] abaisse la vitesse de décrochage, [sauter] freine. Hélicoptère : [sauter] monte, [courir] descend,
## on lâche pour rester en stationnaire ; [avancer/reculer] pencher vers l'avant ou l'arrière, flèches gauche/droite
## pour glisser de côté, [gauche/droite] ou la souris pour pivoter. [vue] : extérieure ou cockpit. [E] : descendre à
## terre, ou sauter en vol (l'appareil redescend seul et reste posé). Un écrasement assomme le pilote et détruit
## l'appareil (on en ressort un depuis le menu des véhicules).
## Le nez pointe vers -z (comme le joueur) : le cap envoyé aux autres joueurs est donc rotation.y.

## Vol quitté à terre ou en l'air : le pilote est rendu au joueur.
signal quitte
## L'appareil s'est écrasé : il disparaît.
signal detruit

const SOL_Y := 0.08
const TOUCHE_SOL := "interagir"

## L'aéronef piloté par moi (pour la position envoyée aux autres joueurs), null à pied.
static var actif: Aeronef = null
## Dernière vue choisie (gardée d'un vol à l'autre).
static var vue_cockpit: bool = false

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
var _temps: float = 0.0
var _regime_affiche: float = 0.0   # 0 = hélices à l'arrêt, plus rien à animer
var _en_vol_depuis: float = 0.0   # depuis que je suis aux commandes (l'aide s'efface)
var _hud: CanvasLayer
var _instruments: InstrumentsVol
var _cockpit: Cockpit
var _aide: Label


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
	Construction.collision_boite(self, Vector3(largeur, hauteur * 0.8, longueur), Vector3(0, hauteur * 0.4 + 0.1, zc))
	zone = Construction.zone_interaction(self, Vector3(_envergure, hauteur, longueur), Vector3(0, hauteur * 0.5, zc),
		Textes.t("aero.piloter", {"nom": Textes.t("aero." + id)}), 0.0, _visuel)
	zone.verificateur = func() -> String: return "" if actif == null else "-"
	zone.interaction_terminee.connect(func(_j: Node) -> void: monter())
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


## Pose l'appareil au sol, à l'arrêt, à cet endroit (repère de la scène) et à ce cap.
func poser(point: Vector3, cap: float) -> void:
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


# ----- Monter, descendre, sauter -----

func monter() -> void:
	if joueur == null or actif != null or pilote:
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
	var cote := global_transform.basis.x * (_envergure * 0.5 + 2.0)
	joueur.global_position = global_position + cote + Vector3(0, 0.15, 0)
	joueur.rotation.y = rotation.y
	joueur.velocity = Vector3.ZERO
	_rendre_joueur()
	_arreter()
	_laisser()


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
	if joueur != null and pilote:
		joueur.global_position = Vector3(global_position.x, SOL_Y + 1.0, global_position.z)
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
		_manche_souris = (_manche_souris + Vector2(m.screen_relative.x * k, m.screen_relative.y * k * sens_y)).clamp(-Vector2.ONE, Vector2.ONE)
		_sans_souris = 0.0
	elif event.is_action_pressed("volets") and not bool(donnees["helico"]):
		volets = not volets
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("vue"):
		vue_cockpit = not vue_cockpit
		_placer_camera(1.0)
		get_viewport().set_input_as_handled()


## Manche = souris (elle revient doucement au milieu) + flèches et [gauche/droite].
func _lire_manche(delta: float) -> void:
	var clavier := Vector2(
		clampf(Input.get_axis("gauche", "droite") + Input.get_axis("regarder_gauche", "regarder_droite"), -1.0, 1.0),
		Input.get_axis("regarder_haut", "regarder_bas"))
	_manche_clavier = _manche_clavier.move_toward(clavier, 4.0 * delta)
	_sans_souris += delta
	if _sans_souris > 0.15:
		_manche_souris = _manche_souris.move_toward(Vector2.ZERO, 0.7 * delta)
	manche = (_manche_souris + _manche_clavier).clamp(-Vector2.ONE, Vector2.ONE)


func _process(delta: float) -> void:
	_temps += delta
	if not pilote:
		if _regime_affiche > 0.0:
			_regime_affiche = 0.0
			_tourner_helices(delta)
		return   # au repos : rien à faire à chaque image
	_regime_affiche = 1.0
	_tourner_helices(delta)
	_placer_camera(1.0 - exp(-6.0 * delta))
	if _cockpit != null and vue_cockpit:
		var coll := Input.get_axis("courir", "sauter") if bool(donnees["helico"]) else 0.0
		_cockpit.actualiser(_instruments.manche if _instruments != null else manche, gaz, coll, delta)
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
	if _heurter_tour(avant, delta):
		return
	_limiter_a_la_carte()
	if joueur != null:
		joueur.global_position = global_position
		joueur.rotation.y = rotation.y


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
	position.y = maxf(position.y + vitesse_verticale * delta, SOL_Y)
	if _heurter_tour(avant, delta):
		return
	_limiter_a_la_carte()
	if position.y <= SOL_Y + 0.001:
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
	gaz = clampf(gaz + Input.get_axis("reculer", "avancer") * 0.6 * delta, 0.0, 1.0)
	_regime = move_toward(_regime, gaz, 0.8 * delta)

	# Vitesse : poussée contre traînée (la vitesse maximale est atteinte à plein gaz, à plat).
	var poussee := vmax * float(donnees["accel"])
	var trainee := poussee / (vmax * vmax) * vitesse * vitesse * (1.5 if volets else 1.0)
	freins = Input.is_action_pressed("sauter")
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
		var braquage := -manche.x * clampf(vitesse / 5.0, 0.0, 1.0) * (1.0 - clampf(vitesse / (v_dec * 1.3), 0.0, 0.7))
		rotation.y += braquage * 0.8 * delta
		rotation.x = _tang
		rotation.z = _roul
	else:
		_piloter_en_l_air(delta, agilite, efficacite, v_dec)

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
	if y_suivant <= SOL_Y:
		if not au_sol:
			_noter_assiette()
			_toucher(vy)
			if vy < -Equilibrage.VOL_ECRASEMENT_VITESSE or absf(_roul) > 0.7 or _tang < -0.4:
				ecraser()
				return
		var plat := Vector3(avant.x, 0.0, avant.z)
		if plat.length() > 0.001:
			position += plat.normalized() * vitesse * delta
		position.y = SOL_Y
		au_sol = true
		# On se retrouve à plat sur la piste, le nez au plus à l'horizontale.
		_noter_assiette()
		_tang = maxf(_tang, 0.0)
		_roul = 0.0
		rotation = Vector3(_tang, rotation.y, 0.0)
		vitesse_verticale = 0.0
	else:
		position += Vector3(avant.x * vitesse, vy, avant.z * vitesse) * delta
		au_sol = position.y <= SOL_Y + 0.05   # en rase-mottes : encore « au sol » (évite de clignoter entre sol et air)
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
	if vy > -0.4 and position.y < SOL_Y + 0.2:
		return   # simple rebond de roulage
	_dire(Textes.t("aero.atterrissage_parfait" if vy > -2.5 else ("aero.atterrissage_bon" if vy > -6.0 else "aero.atterrissage_brutal")))


func _dire(texte: String) -> void:
	_message = texte
	_message_reste = 3.0


# ----- Vol : hélicoptère -----

func _vol_helico(delta: float) -> void:
	_lire_manche(delta)
	var vmax: float = donnees["vitesse"]
	var agilite: float = donnees["agilite"]

	# Collectif : monter, descendre ; relâché, l'appareil tient son altitude.
	var collectif := Input.get_axis("courir", "sauter")
	var cible_v := collectif * Equilibrage.HELICO_MONTEE * agilite
	if cible_v < 0.0:
		# L'arrondi : près du sol la descente ralentit d'elle-même.
		cible_v = maxf(cible_v, -maxf(2.0, (position.y - SOL_Y) * 0.9))
	vitesse_verticale = move_toward(vitesse_verticale, cible_v, Equilibrage.HELICO_ACCEL_VERTICALE * delta)

	# Cyclique : on penche l'appareil et il part dans ce sens, avec son élan.
	var avance := clampf(Input.get_axis("reculer", "avancer") + Input.get_axis("regarder_bas", "regarder_haut") - _manche_souris.y, -1.0, 1.0)
	var cote := Input.get_axis("regarder_gauche", "regarder_droite")
	var pivot := clampf(Input.get_axis("droite", "gauche") - _manche_souris.x, -1.0, 1.0)
	_omega_lacet = move_toward(_omega_lacet, pivot * 1.4 * agilite, 4.0 * delta)
	rotation.y += _omega_lacet * delta
	var cap := Basis(Vector3.UP, rotation.y)
	var devant := cap * Vector3(0, 0, -1)
	var droite := cap * Vector3(1, 0, 0)
	if not au_sol:
		_vel_h += (devant * avance * (1.0 if avance >= 0.0 else 0.6) + droite * cote * 0.6) * vmax * 0.45 * delta
	_vel_h *= exp(-(0.4 if absf(avance) + absf(cote) > 0.1 else 0.9) * delta)
	if au_sol:
		_vel_h *= exp(-6.0 * delta)
	_vel_h = _vel_h.limit_length(vmax)
	vitesse = _vel_h.dot(devant)

	_tang = move_toward(_tang, 0.0 if au_sol else -avance * 0.26, 0.9 * delta)
	_roul = move_toward(_roul, 0.0 if au_sol else -cote * 0.24 + _omega_lacet * clampf(vitesse / vmax, 0.0, 1.0) * 0.22, 0.9 * delta)
	rotation.x = _tang
	rotation.z = _roul

	position += _vel_h * delta
	var etait_au_sol := au_sol
	position.y = maxf(position.y + vitesse_verticale * delta, SOL_Y)
	au_sol = position.y <= SOL_Y + 0.05
	if au_sol:
		if not etait_au_sol:
			if vitesse_verticale < -Equilibrage.VOL_ECRASEMENT_VITESSE:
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
	if pilote:
		rapide = 30.0 if bool(donnees["helico"]) else 8.0 + _regime * 60.0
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
		camera.global_transform = Transform3D(global_basis.orthonormalized(), global_transform * _oeil)
		camera.fov = 75.0 + elan * 8.0
		camera.near = 0.05
		return
	var cap := Basis(Vector3.UP, rotation.y) * Vector3(0, 0, -1)
	var sens := (cap * cos(_tang * 0.6) + Vector3.UP * sin(_tang * 0.6)).normalized()
	var dist := _envergure * 0.9 + 10.0
	var haut := _envergure * 0.18 + 3.0
	var recul := -sens * dist + Vector3(0, haut, 0)
	_recul_camera = recul if poids >= 1.0 or _recul_camera == Vector3.ZERO else _recul_camera.lerp(recul, poids)
	var oeil := global_position + _recul_camera
	oeil.y = maxf(oeil.y, SOL_Y + 1.2)
	camera.global_position = oeil
	var haut_cam := Vector3.UP.lerp(global_basis.y.normalized(), 0.25).normalized()
	camera.look_at(global_position + Vector3(0, haut * 0.25, 0) + sens * dist * 0.35, haut_cam)
	camera.fov = 66.0 + elan * 14.0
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
		"dr": Parametres.nom_touche("droite"), "sa": Parametres.nom_touche("sauter"), "co": Parametres.nom_touche("courir"),
		"in": Parametres.nom_touche("interagir"), "vo": Parametres.nom_touche("volets"), "vu": Parametres.nom_touche("vue")}
	_aide.text = Textes.t("aero.aide_helico" if bool(donnees["helico"]) else "aero.aide_avion", touches)


func _actualiser_hud() -> void:
	if _instruments == null:
		return
	var monde_avant := MondeJeu.vers_monde(global_position - global_basis.z) - MondeJeu.vers_monde(global_position)
	_instruments.vitesse_kmh = absf(vitesse) * 3.6
	_instruments.altitude = maxf(position.y - SOL_Y, 0.0)
	_instruments.vario = vitesse_verticale
	_instruments.cap_deg = fposmod(rad_to_deg(atan2(monde_avant.x, monde_avant.z)), 360.0)
	_instruments.tangage = _tang
	_instruments.roulis = _roul
	_instruments.helico = bool(donnees["helico"])
	_instruments.gaz = gaz
	_instruments.manche = _manche_souris if bool(donnees["helico"]) else manche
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
	if bas == "" and not au_sol and not EtatJeu.aviation.parachute and _en_vol_depuis < 20.0:
		bas = Textes.t("aero.sans_parachute")
	_instruments.message = bas
	_instruments.queue_redraw()
