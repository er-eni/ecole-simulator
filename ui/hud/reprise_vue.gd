class_name RepriseVue
extends CanvasLayer
## Dans un navigateur, Échap (ou Alt+Tab) libère la souris et seul un clic peut la reprendre : on le dit à l'écran
## au lieu de laisser le joueur chercher pourquoi la vue ne tourne plus.

var joueur: Joueur
var _bandeau: PanelContainer


func _ready() -> void:
	layer = 20
	_bandeau = PanelContainer.new()
	_bandeau.add_theme_stylebox_override("panel", StyleJeu.boite(Color(0.06, 0.07, 0.12, 0.85), 18, 16))
	_bandeau.set_anchors_preset(Control.PRESET_CENTER)
	_bandeau.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bandeau.grow_vertical = Control.GROW_DIRECTION_BOTH
	_bandeau.offset_top = 90.0
	_bandeau.offset_bottom = 90.0
	_bandeau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var texte := StyleJeu.label(Textes.t("souris.reprendre"), 30, Color.WHITE, true)
	texte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bandeau.add_child(texte)
	_bandeau.visible = false
	add_child(_bandeau)


func _process(_delta: float) -> void:
	_bandeau.visible = a_montrer()


## Vrai quand on devrait tourner la tête à la souris et que le navigateur ne nous la donne pas.
func a_montrer() -> bool:
	return OS.has_feature("web") and joueur != null and is_instance_valid(joueur) and joueur.controles_actifs \
		and not Tablette.ouverte and not TelephoneUI.ouvert and not MenuVehicules.ouvert and Parametres.mode_souris_jeu() == Input.MOUSE_MODE_CAPTURED \
		and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
