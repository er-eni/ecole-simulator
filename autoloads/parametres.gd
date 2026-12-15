extends Node
## Paramètres du joueur (contrôles, affichage, audio) et configuration des touches.
## Enregistrés dans user://parametres.cfg, indépendamment des parties.
##
## Les déplacements utilisent les touches PHYSIQUES : la même position de touche donne
## ZQSD sur un clavier AZERTY et WASD sur un clavier QWERTY, sans réglage.

signal parametres_changes

const CHEMIN := "user://parametres.cfg"

var sensibilite_souris: float = 1.0
var inverser_y: bool = false
var fov: float = 75.0
## Bureau à distance (RustDesk, RDP…) : la souris n'est pas capturée, la vue suit les
## déplacements du curseur et tourne quand il touche un bord.
var souris_distance: bool = false
## Faux = mode performance (par défaut) : ni occlusion ambiante ni halo, ombres et lampes réduites.
var graphismes_eleves: bool = false
var afficher_ips: bool = false
## Baisse seule la qualité (résolution, ombres, détail des personnages) quand le jeu rame, et la remonte ensuite.
var qualite_auto: bool = true
## Audio : aucun son n'est produit pour l'instant, volume coupé par défaut (cf. GDD §0).
var volume: float = 0.0

## Touches par défaut : « physique » = position de touche, « touche » = caractère, « souris » = bouton.
const TOUCHES_DEFAUT: Dictionary = {
	"avancer": [{"physique": KEY_W}],
	"reculer": [{"physique": KEY_S}],
	"gauche": [{"physique": KEY_A}],
	"droite": [{"physique": KEY_D}],
	# Regard au clavier : indispensable en bureau à distance (RustDesk, RDP…), où la souris
	# capturée ne transmet pas de mouvement relatif.
	"regarder_gauche": [{"physique": KEY_LEFT}],
	"regarder_droite": [{"physique": KEY_RIGHT}],
	"regarder_haut": [{"physique": KEY_UP}],
	"regarder_bas": [{"physique": KEY_DOWN}],
	"courir": [{"physique": KEY_SHIFT}],
	"sauter": [{"physique": KEY_SPACE}],
	"interagir": [{"touche": KEY_E}],
	"action_principale": [{"souris": MOUSE_BUTTON_LEFT}],
	"arme": [{"physique": KEY_1}],
	"mains": [{"physique": KEY_2}],
	"monture_trottinette": [{"physique": KEY_3}],
	"monture_chariot": [{"physique": KEY_4}],
	"canne": [{"physique": KEY_5}],
	"mobilite": [{"touche": KEY_C}],
	"viser": [{"souris": MOUSE_BUTTON_RIGHT}],
	"tablette": [{"touche": KEY_TAB}],
	"telephone": [{"physique": KEY_Q}],
	"carte": [{"touche": KEY_M}],
	"parcelle": [{"touche": KEY_H}],
	# Aux commandes d'un avion : volets et changement de vue ; partout : le menu de mes véhicules.
	# Pilotage, comme dans Arma 3 : gaz ou collectif, palonniers, stationnaire, regard libre ; R pour sortir (E est un palonnier).
	"vol_monter": [{"physique": KEY_SHIFT}],
	"vol_descendre": [{"physique": KEY_Z}],
	"palonnier_gauche": [{"physique": KEY_Q}],
	"palonnier_droit": [{"physique": KEY_E}],
	"vol_stationnaire": [{"physique": KEY_X}],
	"regard_libre": [{"physique": KEY_ALT}],
	"vol_sortir": [{"physique": KEY_R}],
	"volets": [{"physique": KEY_F}],
	"vue": [{"physique": KEY_V}],
	"vehicules": [{"touche": KEY_G}],
	"pause": [{"touche": KEY_ESCAPE}],
	"debug": [{"touche": KEY_F1}],
	"admin": [{"touche": KEY_F2}],
	"defi_oui": [{"touche": KEY_Y}],
	"defi_non": [{"touche": KEY_N}],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	charger()
	configurer_touches()
	appliquer_audio()
	appliquer_graphismes()


## Anticrénelage selon le mode graphique (le reste s'applique à la construction de l'école).
func appliquer_graphismes() -> void:
	var vue := get_tree().root
	vue.msaa_3d = Viewport.MSAA_2X if graphismes_eleves else Viewport.MSAA_DISABLED
	vue.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if graphismes_eleves else Viewport.SCREEN_SPACE_AA_FXAA


func configurer_touches() -> void:
	for action: String in TOUCHES_DEFAUT:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, 0.2)
		for definition: Dictionary in TOUCHES_DEFAUT[action]:
			InputMap.action_add_event(action, _creer_evenement(definition))


func _creer_evenement(definition: Dictionary) -> InputEvent:
	if definition.has("physique"):
		var ev := InputEventKey.new()
		ev.physical_keycode = definition["physique"]
		return ev
	if definition.has("touche"):
		var ev := InputEventKey.new()
		ev.keycode = definition["touche"]
		return ev
	var souris := InputEventMouseButton.new()
	souris.button_index = definition["souris"]
	return souris


## Nom de la touche principale d'une action, adapté à la disposition du clavier (« Z » en AZERTY).
func nom_touche(action: String) -> String:
	if not InputMap.has_action(action):
		return "?"
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var touche := ev as InputEventKey
			if touche.physical_keycode != KEY_NONE:
				return nom_touche_physique(touche.physical_keycode)
			return OS.get_keycode_string(touche.keycode)
		if ev is InputEventMouseButton:
			return "Clic"
	return "?"


## Dans le navigateur, Godot ne connaît pas la disposition du clavier : on suppose un clavier français (AZERTY),
## jusqu'à ce qu'une frappe prouve le contraire (voir _input).
const NOMS_AZERTY: Dictionary = {KEY_W: "Z", KEY_A: "Q", KEY_S: "S", KEY_D: "D", KEY_Q: "A", KEY_Z: "W", KEY_SHIFT: "Maj"}
var clavier_azerty_web: bool = true


func _input(event: InputEvent) -> void:
	if not OS.has_feature("web") or not (event is InputEventKey):
		return
	var touche := event as InputEventKey
	# La touche à la place de W produit « Z » en AZERTY, « W » en QWERTY.
	if touche.physical_keycode == KEY_W and touche.keycode in [KEY_Z, KEY_W]:
		clavier_azerty_web = touche.keycode == KEY_Z


## Nom d'une touche physique selon la disposition du clavier (KEY_W -> « Z » en AZERTY).
func nom_touche_physique(physique: Key) -> String:
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(physique)
	if OS.has_feature("web") and clavier_azerty_web and NOMS_AZERTY.has(physique):
		return str(NOMS_AZERTY[physique])
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(physique))


## Mode de souris pendant le jeu (hors menus) selon l'option bureau à distance.
func mode_souris_jeu() -> Input.MouseMode:
	return Input.MOUSE_MODE_CONFINED if souris_distance else Input.MOUSE_MODE_CAPTURED


func charger() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CHEMIN) != OK:
		return
	sensibilite_souris = clampf(float(cfg.get_value("controles", "sensibilite_souris", sensibilite_souris)), 0.1, 5.0)
	inverser_y = bool(cfg.get_value("controles", "inverser_y", inverser_y))
	souris_distance = bool(cfg.get_value("controles", "souris_distance", souris_distance))
	graphismes_eleves = bool(cfg.get_value("affichage", "graphismes_eleves", graphismes_eleves))
	afficher_ips = bool(cfg.get_value("affichage", "afficher_ips", afficher_ips))
	qualite_auto = bool(cfg.get_value("affichage", "qualite_auto", qualite_auto))
	fov = clampf(float(cfg.get_value("affichage", "fov", fov)), 60.0, 110.0)
	volume = clampf(float(cfg.get_value("audio", "volume", volume)), 0.0, 1.0)


func enregistrer() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controles", "sensibilite_souris", sensibilite_souris)
	cfg.set_value("controles", "inverser_y", inverser_y)
	cfg.set_value("controles", "souris_distance", souris_distance)
	cfg.set_value("affichage", "graphismes_eleves", graphismes_eleves)
	cfg.set_value("affichage", "afficher_ips", afficher_ips)
	cfg.set_value("affichage", "qualite_auto", qualite_auto)
	cfg.set_value("affichage", "fov", fov)
	cfg.set_value("audio", "volume", volume)
	cfg.save(CHEMIN)
	appliquer_audio()
	appliquer_graphismes()
	parametres_changes.emit()


func appliquer_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, volume <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
