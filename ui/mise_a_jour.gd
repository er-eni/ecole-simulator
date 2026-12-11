class_name MiseAJour
extends CanvasLayer
## « Nouvelle version » : le serveur a refusé ou coupé une page restée ouverte pendant une mise à jour du jeu.
## Un écran bloque le jeu et recharge la page (sur le web) au bout de quelques secondes, ou au clic.

const COUCHE := 200
const DELAI_S := 6.0
## Entre deux rechargements automatiques : si le navigateur redonne l'ancienne version, on ne boucle pas.
const PAUSE_ENTRE_RECHARGEMENTS_MS := 60000.0

var _texte: Label
var _reste: float = DELAI_S
var _auto: bool = false


## Affiche l'écran (une seule fois) et gèle la partie.
static func afficher(arbre: SceneTree) -> void:
	if arbre.root.has_node("MiseAJour"):
		return
	var m := MiseAJour.new()
	m.name = "MiseAJour"
	arbre.root.add_child(m)


func _ready() -> void:
	layer = COUCHE
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var fond := ColorRect.new()
	fond.color = Color(0.05, 0.04, 0.09, 0.92)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var cadre := PanelContainer.new()
	cadre.theme = StyleJeu.theme
	cadre.custom_minimum_size = Vector2(900, 0)
	centre.add_child(cadre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 18)
	cadre.add_child(colonne)
	colonne.add_child(StyleJeu.label(Textes.t("maj.titre"), 44, Palette.ACCENT, true))
	var cr := CenterContainer.new()
	cr.add_child(EcranChargement.rouet(72.0))
	colonne.add_child(cr)
	_texte = StyleJeu.label("", 26)
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(_texte)
	var bouton := Button.new()
	bouton.text = Textes.t("maj.bouton")
	bouton.custom_minimum_size = Vector2(0, 72)
	bouton.pressed.connect(recharger)
	colonne.add_child(bouton)
	bouton.grab_focus.call_deferred()
	_auto = OS.has_feature("web") and _rechargement_automatique_permis()
	_actualiser()


func _process(delta: float) -> void:
	if not _auto:
		return
	_reste -= delta
	_actualiser()
	if _reste <= 0.0:
		recharger()


func _actualiser() -> void:
	_texte.text = Textes.t("maj.texte", {"secondes": maxi(ceili(_reste), 0)}) if _auto else Textes.t("maj.texte_manuel")


## Recharge la page web (sur ordinateur, il suffit de relancer le jeu).
func recharger() -> void:
	if not OS.has_feature("web"):
		get_tree().quit()
		return
	JavaScriptBridge.eval("sessionStorage.setItem('eb_maj', String(Date.now())); window.location.reload();", true)


func _rechargement_automatique_permis() -> bool:
	var dernier: Variant = JavaScriptBridge.eval("Number(sessionStorage.getItem('eb_maj') || 0)", true)
	return Time.get_unix_time_from_system() * 1000.0 - float(dernier) > PAUSE_ENTRE_RECHARGEMENTS_MS