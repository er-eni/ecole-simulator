class_name Aeronef
extends Node3D
## Un aéronef de l'aéroport. Garé sur son stand il est en vente (maintenir [E]) ; une fois acheté, [E] pour le piloter.
## Pilotage arcade : avion = gaz (avancer/reculer), virage (gauche/droite), cabrer et piquer (flèches haut/bas ou souris),
## il décolle quand sa vitesse dépasse la vitesse de décollage ; hélicoptère = avancer/reculer, tourner, monter (saut) et
## descendre (course). [E] : descendre à terre, ou sauter en parachute en vol. Un écrasement assomme le pilote.
## Le nez pointe vers -z (comme le joueur) : le cap envoyé aux autres joueurs est donc rotation.y.
## Le quartier est tourné selon ma parcelle : pendant le vol l'aéronef est donc rattaché à la scène de jeu (repère non tourné),
## et il retourne dans l'aéroport (sur son stand) quand on saute ou qu'on s'écrase.

## Vol quitté à terre ou en l'air : le pilote est rendu au joueur.
signal quitte

const SOL_Y := 0.08
const TOUCHE_SOL := "interagir"

## L'aéronef piloté par moi (pour la position envoyée aux autres joueurs), null à pied.
static var actif: Aeronef = null

var id: String = "ulm"
var donnees: Dictionary = {}
var quartier: Quartier
var zone: Interactif
var pilote: bool = false
var vitesse: float = 0.0
var gaz: float = 0.0
var vitesse_verticale: float = 0.0
var au_sol: bool = true
var camera: Camera3D

var _joueur: Joueur
var _ancre: Node3D   # l'aéroport : où l'aéronef est garé
var _visuel: Node3D
var _etiquette: Label3D
var _tournants: Array[Node3D] = []
var _stand: Transform3D
var _tang: float = 0.0
var _roul: float = 0.0
var _souris_tang: float = 0.0
var _ignorer: bool = false
var _envergure: float = 10.0
var _hud: CanvasLayer
var _telemetrie: Label
var _aide: Label


static func creer(parent: Node3D, p_id: String, q: Quartier) -> Aeronef:
	var a := Aeronef.new()
	a.id = p_id
	a.name = "Aeronef_" + p_id
	a.donnees = Equilibrage.AERONEFS[p_id]
	a.quartier = q
	a._ancre = parent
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
	Construction.collision_boite(self, Vector3(largeur, hauteur * 0.8, longueur), Vector3(0, hauteur * 0.4 + 0.1, zc))
	zone = Construction.zone_interaction(self, Vector3(_envergure, hauteur, longueur), Vector3(0, hauteur * 0.5, zc), "", 1.0, _visuel)
	zone.verificateur = _verifier
	zone.interaction_terminee.connect(_interaction)
	_etiquette = Label3D.new()
	_etiquette.font = StyleJeu.police_noire
	_etiquette.font_size = 64
	_etiquette.pixel_size = 0.006 * maxf(1.0, _envergure / 14.0)
	_etiquette.outline_size = 14
	_etiquette.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
	_etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiquette.position = Vector3(0, hauteur + 2.2 + _envergure * 0.04, zc)
	add_child(_etiquette)
	camera = Camera3D.new()
	camera.top_level = true
	camera.far = 3000.0
	add_child(camera)
	EtatJeu.aviation.change.connect(_actualiser_textes)
	_actualiser_textes()


func _exit_tree() -> void:
	if actif == self:
		actif = null
	if EtatJeu.aviation != null and EtatJeu.aviation.change.is_connected(_actualiser_textes):
		EtatJeu.aviation.change.disconnect(_actualiser_textes)


## Mémorise la place de stationnement (pour y revenir après un saut ou un écrasement).
func poser_stand() -> void:
	_stand = transform


func _actualiser_textes() -> void:
	var nom := Textes.t("aero." + id)
	var prix := Aviation.prix(id)
	if EtatJeu.aviation.possede(id):
		zone.texte_action = Textes.t("aero.piloter", {"nom": nom})
		zone.duree_maintien = 0.0
		_etiquette.text = "%s\n%s" % [nom, Textes.t("aero.a_toi")]
		_etiquette.modulate = Palette.ARGENT
	else:
		zone.texte_action = Textes.t("aero.acheter", {"nom": nom, "prix": FormatNombres.argent(prix)})
		zone.duree_maintien = 1.0
		_etiquette.text = "%s\n%s" % [nom, FormatNombres.argent(prix)]
		_etiquette.modulate = Palette.ACCENT


func _verifier() -> String:
	if EtatJeu.aviation.possede(id):
		return "" if actif == null else "-"
	if EtatJeu.aviation.refus(id) == "argent":
		return Textes.t("bloque.argent", {"montant": FormatNombres.argent(Aviation.prix(id) - EtatJeu.argent)})
	return ""


func _interaction(_j: Node) -> void:
	if EtatJeu.aviation.possede(id):
		monter()
	else:
		EtatJeu.aviation.acheter(id)


# ----- Monter, descendre, sauter -----

func monter() -> void:
	_joueur = quartier.joueur
	if _joueur == null or actif != null or pilote:
		return
	_joueur.liberer_cible()
	_joueur.controles_actifs = false
	_joueur.process_mode = Node.PROCESS_MODE_DISABLED
	_joueur.collision_layer = 0
	pilote = true
	actif = self
	var scene := get_tree().current_scene
	if scene != null and get_parent() != scene:
		reparent(scene, true)
	zone.actif = false
	_etiquette.visible = false
	_ignorer = true   # la touche qui a ouvert la porte ne doit pas la refermer
	vitesse = 0.0
	gaz = 0.0
	_construire_hud()
	_placer_camera(1.0)
	camera.make_current()


func _rendre_joueur() -> void:
	_joueur.process_mode = Node.PROCESS_MODE_INHERIT
	_joueur.collision_layer = 2
	_joueur.controles_actifs = true
	_joueur.attendre_relachement = true
	_joueur.camera.make_current()
	pilote = false
	if actif == self:
		actif = null
	if _hud != null:
		_hud.queue_free()
		_hud = null
	quitte.emit()


## À terre : le pilote descend et l'aéronef reste là où il est.
func descendre() -> void:
	var cote := global_transform.basis.x * (_envergure * 0.5 + 2.0)
	_joueur.global_position = global_position + cote + Vector3(0, 0.15, 0)
	_joueur.rotation.y = rotation.y
	_joueur.velocity = Vector3.ZERO
	_rendre_joueur()
	vitesse = 0.0
	gaz = 0.0
	zone.actif = true
	_etiquette.visible = true


## En vol : le pilote saute (avec ou sans parachute, voir Chute) et l'aéronef retourne à son stand.
func sauter() -> void:
	var avant := -global_transform.basis.z
	_joueur.global_position = global_position + Vector3(0, 1.2, 0)
	_joueur.velocity = Vector3(avant.x * vitesse * 0.5, vitesse_verticale * 0.5 + avant.y * vitesse * 0.5, avant.z * vitesse * 0.5)
	_joueur.rotation.y = rotation.y
	_rendre_joueur()
	retour_stand()


## L'aéronef touche le sol trop fort : le pilote est éjecté et assommé.
func ecraser() -> void:
	_joueur.global_position = Vector3(global_position.x, SOL_Y + 1.0, global_position.z)
	_joueur.velocity = Vector3.ZERO
	_rendre_joueur()
	Effets.nombre_flottant(get_parent(), global_position + Vector3(0, 3.0, 0), Textes.t("aero.ecrase"), Palette.DANGER, 64)
	var monde := get_tree().get_first_node_in_group("monde_partage")
	if monde != null:
		monde.call("chute_violente")
	retour_stand()


func retour_stand() -> void:
	if _ancre != null and get_parent() != _ancre and _ancre.is_inside_tree():
		reparent(_ancre, false)
	transform = _stand
	vitesse = 0.0
	gaz = 0.0
	vitesse_verticale = 0.0
	_tang = 0.0
	_roul = 0.0
	au_sol = true
	zone.actif = true
	_etiquette.visible = true


# ----- Vol -----

func _unhandled_input(event: InputEvent) -> void:
	if pilote and event is InputEventMouseMotion and Input.mouse_mode == Parametres.mode_souris_jeu():
		var m := event as InputEventMouseMotion
		_souris_tang += m.screen_relative.y * 0.012 * Parametres.sensibilite_souris * (1.0 if Parametres.inverser_y else -1.0)


func _process(delta: float) -> void:
	_tourner_helices(delta)
	if not pilote:
		return
	_placer_camera(1.0 - exp(-5.0 * delta))
	if _ignorer:
		_ignorer = Input.is_action_pressed(TOUCHE_SOL) or Input.is_action_pressed("action_principale")
	elif Input.is_action_just_pressed(TOUCHE_SOL):
		if au_sol and vitesse < 6.0:
			descendre()
			return
		sauter()
		return
	_actualiser_hud()


func _physics_process(delta: float) -> void:
	if not pilote:
		return
	if bool(donnees["helico"]):
		_vol_helico(delta)
	else:
		_vol_avion(delta)
	_limiter_a_la_carte()
	_joueur.global_position = global_position
	_joueur.rotation.y = rotation.y


func _entree_virage() -> float:
	var v := Input.get_axis("droite", "gauche")
	if v == 0.0:
		v = Input.get_axis("regarder_droite", "regarder_gauche")
	return v


func _vol_avion(delta: float) -> void:
	var vmax: float = donnees["vitesse"]
	var v_dec: float = donnees["decollage"]
	var agilite: float = donnees["agilite"]
	gaz = clampf(gaz + Input.get_axis("reculer", "avancer") * 0.5 * delta, 0.0, 1.0)
	var cible := gaz * vmax
	var taux := vmax * float(donnees["accel"])
	if cible < vitesse:
		taux *= 0.5
	if au_sol and Input.is_action_pressed("courir"):
		taux = 16.0   # freins
		cible = 0.0
	vitesse = move_toward(vitesse, cible, taux * delta)
	var virage := _entree_virage()
	var tang_in := clampf(Input.get_axis("regarder_bas", "regarder_haut") + _souris_tang, -1.0, 1.0) * agilite
	_souris_tang *= 0.5
	var portance := clampf((vitesse - v_dec * 0.75) / (v_dec * 0.35), 0.0, 1.0)
	if au_sol:
		# Au sol : on ne cabre qu'à la vitesse de décollage ; direction aux roues.
		if portance > 0.5:
			_tang = clampf(_tang + tang_in * 0.9 * delta, 0.0, 0.6)
		else:
			_tang = move_toward(_tang, 0.0, 1.5 * delta)
		_roul = move_toward(_roul, 0.0, 2.0 * delta)
		rotation.y += virage * clampf(vitesse / 5.0, 0.0, 1.0) * 0.7 * delta * (1.0 - clampf(vitesse / (v_dec * 1.3), 0.0, 0.6))
	else:
		_tang = clampf(_tang + tang_in * 1.0 * delta * (0.4 + 0.6 * portance), -0.8, 0.75)
		if tang_in == 0.0:
			_tang = move_toward(_tang, 0.0, 0.12 * delta)   # l'appareil se stabilise doucement
		var decroche := clampf(1.0 - vitesse / (v_dec * 0.75), 0.0, 1.0)
		_tang -= decroche * 1.1 * delta   # trop lent : le nez tombe...
		position.y -= decroche * 18.0 * delta   # ... et l'appareil décroche
		_roul = move_toward(_roul, virage * 0.9, 2.0 * delta)
		rotation.y += sin(_roul) * 1.0 * agilite * delta
		vitesse = maxf(vitesse - sin(_tang) * 6.0 * delta, 0.0)   # monter freine, piquer accélère
	rotation.x = _tang
	rotation.z = _roul
	var avant := -transform.basis.z
	var vy := avant.y * vitesse
	var y_suivant := position.y + vy * delta
	if y_suivant <= SOL_Y:
		if not au_sol and vy < -Equilibrage.VOL_ECRASEMENT_VITESSE:
			ecraser()
			return
		var plat := Vector3(avant.x, 0.0, avant.z)
		if plat.length() > 0.001:
			position += plat.normalized() * vitesse * delta
		position.y = SOL_Y
		au_sol = true
		if _tang < 0.0:
			_tang = move_toward(_tang, 0.0, 2.0 * delta)
		vitesse_verticale = 0.0
	else:
		position += avant * vitesse * delta
		au_sol = position.y <= SOL_Y + 0.05   # en rase-mottes : encore « au sol » (évite de clignoter entre sol et air)
		vitesse_verticale = vy


func _vol_helico(delta: float) -> void:
	var vmax: float = donnees["vitesse"]
	var avance := Input.get_axis("reculer", "avancer")
	vitesse = move_toward(vitesse, avance * vmax * (1.0 if avance >= 0.0 else 0.4), vmax * 0.5 * delta)
	var virage := _entree_virage()
	rotation.y += virage * 1.3 * float(donnees["agilite"]) * delta
	var haut := Input.get_axis("courir", "sauter")
	vitesse_verticale = move_toward(vitesse_verticale, haut * 9.0, 14.0 * delta)
	_tang = move_toward(_tang, -avance * 0.22, 1.0 * delta)
	_roul = move_toward(_roul, virage * 0.2, 1.0 * delta)
	rotation.x = _tang
	rotation.z = _roul
	var plat := Basis(Vector3.UP, rotation.y) * Vector3(0, 0, -1)
	position += plat * vitesse * delta
	position.y = maxf(position.y + vitesse_verticale * delta, SOL_Y)
	au_sol = position.y <= SOL_Y + 0.05
	if au_sol and vitesse_verticale < 0.0:
		vitesse_verticale = 0.0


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
	if position.y > Equilibrage.VOL_PLAFOND:
		position.y = Equilibrage.VOL_PLAFOND


func _tourner_helices(delta: float) -> void:
	var rapide := 0.0
	if pilote:
		rapide = 30.0 if bool(donnees["helico"]) else 25.0 + gaz * 45.0
	for n: Node3D in _tournants:
		n.rotate_object_local(n.get_meta("tourne") as Vector3, rapide * delta)


# ----- Caméra et affichage -----

func _placer_camera(poids: float) -> void:
	var avant := -global_transform.basis.z
	var plat := Vector3(avant.x, 0.0, avant.z)
	plat = plat.normalized() if plat.length() > 0.01 else Vector3(0, 0, -1)
	var dist := _envergure * 0.9 + 10.0
	var haut := _envergure * 0.18 + 3.0
	var voulu := global_position - (plat * 0.8 + avant * 0.2).normalized() * dist + Vector3(0, haut, 0)
	camera.global_position = camera.global_position.lerp(voulu, poids)
	camera.look_at(global_position + Vector3(0, haut * 0.25, 0) + avant * dist * 0.35)
	camera.fov = 70.0 + clampf(vitesse / float(donnees["vitesse"]), 0.0, 1.0) * 8.0


func _construire_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 15
	add_child(_hud)
	_telemetrie = StyleJeu.label("", 30, Color.WHITE, true)
	_telemetrie.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_telemetrie.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_telemetrie.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_telemetrie.offset_bottom = -26.0
	_telemetrie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_telemetrie.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.15, 0.95))
	_telemetrie.add_theme_constant_override("outline_size", 8)
	_telemetrie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_telemetrie)
	_aide = StyleJeu.label("", 20, Palette.TEXTE_DOUX)
	_aide.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aide.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aide.offset_top = 70.0
	_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aide.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.15, 0.95))
	_aide.add_theme_constant_override("outline_size", 6)
	_aide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_aide)
	var touches := {"av": Parametres.nom_touche("avancer"), "re": Parametres.nom_touche("reculer"), "ga": Parametres.nom_touche("gauche"),
		"dr": Parametres.nom_touche("droite"), "sa": Parametres.nom_touche("sauter"), "co": Parametres.nom_touche("courir"),
		"in": Parametres.nom_touche("interagir")}
	_aide.text = Textes.t("aero.aide_helico" if bool(donnees["helico"]) else "aero.aide_avion", touches)


func _actualiser_hud() -> void:
	if _telemetrie == null:
		return
	var alt := maxf(position.y - SOL_Y, 0.0)
	var texte := Textes.t("aero.hud", {"v": roundi(vitesse * 3.6), "alt": roundi(alt), "gaz": roundi(gaz * 100.0)}) \
		if not bool(donnees["helico"]) else Textes.t("aero.hud_helico", {"v": roundi(vitesse * 3.6), "alt": roundi(alt)})
	if not au_sol and not EtatJeu.aviation.parachute:
		texte += "\n" + Textes.t("aero.sans_parachute")
	elif not au_sol:
		texte += "\n" + Textes.t("aero.sauter_parachute", {"touche": Parametres.nom_touche("interagir"), "saut": Parametres.nom_touche("sauter")})
	_telemetrie.text = texte
