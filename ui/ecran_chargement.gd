class_name EcranChargement
extends CanvasLayer
## Écrans d'attente : un rouet qui tourne et une barre qui glisse, pour qu'un temps mort ne ressemble pas à un blocage.
## - Plein écran (`afficher` / `changer_scene` / `masquer_apres_frames`) : chargement de la scène de jeu. Construire
##   une école bloque le jeu quelques secondes ; sur le web, l'écran est aussi dessiné dans la page (HTML + CSS), car
##   le navigateur continue de l'animer même quand le jeu est occupé.
## - Bandeau (`afficher_bandeau`) : connexion au serveur perdue, le jeu reste jouable pendant la reconnexion.

const COUCHE_PLEIN := 150
const COUCHE_BANDEAU := 120
## Garde-fou : un écran plein oublié se retire seul.
const DUREE_MAX_S := 45.0

static var _plein: EcranChargement = null
static var _bandeau: EcranChargement = null

var _est_plein: bool = true
var _texte: Label
var _ecoule: float = 0.0
var _texte_initial: String = ""


# ----- Interface statique -----

## Affiche l'écran plein (ou change son texte s'il est déjà là).
static func afficher(arbre: SceneTree, cle: String = "chargement.jeu") -> void:
	var texte := Textes.t(cle)
	if _plein != null and is_instance_valid(_plein):
		_plein._regler_texte(texte)
	else:
		_plein = EcranChargement.new()
		_plein._est_plein = true
		_plein._texte_initial = texte
		_plein.name = "EcranChargement"
		arbre.root.add_child.call_deferred(_plein)
	_html_afficher(texte)


## Retire l'écran plein.
static func masquer(_arbre: SceneTree = null) -> void:
	if _plein != null and is_instance_valid(_plein):
		_plein.queue_free()
	_plein = null
	_html_masquer()


## Retire l'écran plein quelques images après l'appel : le temps que la nouvelle scène soit dessinée.
static func masquer_apres_frames(arbre: SceneTree, images: int = 2) -> void:
	if _plein == null or not is_instance_valid(_plein):
		return
	for i in images:
		await arbre.process_frame
	masquer(arbre)


## Change de scène derrière l'écran de chargement (deux images pour qu'il soit dessiné avant le blocage).
static func changer_scene(arbre: SceneTree, chemin: String, cle: String = "chargement.jeu") -> void:
	afficher(arbre, cle)
	await arbre.process_frame
	await arbre.process_frame
	arbre.change_scene_to_file(chemin)


## Petit bandeau en haut de l'écran (ne bloque rien).
static func afficher_bandeau(arbre: SceneTree) -> void:
	if _bandeau != null and is_instance_valid(_bandeau):
		return
	_bandeau = EcranChargement.new()
	_bandeau._est_plein = false
	_bandeau.name = "BandeauReseau"
	arbre.root.add_child.call_deferred(_bandeau)


static func masquer_bandeau() -> void:
	if _bandeau != null and is_instance_valid(_bandeau):
		_bandeau.queue_free()
	_bandeau = null


static func plein_affiche() -> bool:
	return _plein != null and is_instance_valid(_plein)


static func bandeau_affiche() -> bool:
	return _bandeau != null and is_instance_valid(_bandeau)


## Un rouet seul (pour l'insérer dans une interface).
static func rouet(taille: float = 64.0) -> Control:
	var r := Rouet.new()
	r.custom_minimum_size = Vector2(taille, taille)
	return r


## Une barre d'attente seule (segment qui glisse).
static func barre(largeur: float = 420.0, hauteur: float = 14.0) -> Control:
	var b := Barre.new()
	b.custom_minimum_size = Vector2(largeur, hauteur)
	return b


# ----- Le nœud -----

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = COUCHE_PLEIN if _est_plein else COUCHE_BANDEAU
	if _est_plein:
		_construire_plein()
	else:
		_construire_bandeau()


func _process(delta: float) -> void:
	_ecoule += delta
	if _est_plein:
		if _ecoule > DUREE_MAX_S:
			masquer()
		return
	# Bandeau : le texte suit l'état de la connexion.
	var reveil := Reseau.etat == Reseau.Etat.CONNEXION and Reseau.secondes_connexion > DonneesReseau.REVEIL_APRES_S
	_texte.text = Textes.t("compte.reveil") if reveil else Textes.t("reseau.reconnexion")


func _construire_plein() -> void:
	var fond := ColorRect.new()
	fond.color = Color(0.05, 0.04, 0.09, 1.0)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var colonne := VBoxContainer.new()
	colonne.theme = StyleJeu.theme
	colonne.add_theme_constant_override("separation", 22)
	colonne.alignment = BoxContainer.ALIGNMENT_CENTER
	centre.add_child(colonne)
	var cr := CenterContainer.new()
	cr.add_child(rouet(110.0))
	colonne.add_child(cr)
	_texte = StyleJeu.label(_texte_initial, 38, Palette.TEXTE, true)
	_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(_texte)
	var cb := CenterContainer.new()
	cb.add_child(barre(520.0, 16.0))
	colonne.add_child(cb)
	var patience := StyleJeu.label(Textes.t("chargement.patience"), 22, Palette.TEXTE_DOUX)
	patience.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(patience)


func _construire_bandeau() -> void:
	var racine := Control.new()
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.theme = StyleJeu.theme
	add_child(racine)
	var haut := CenterContainer.new()
	haut.set_anchors_preset(Control.PRESET_TOP_WIDE)
	haut.offset_top = 170   # sous le bandeau d'objectif du HUD
	haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(haut)
	var boite := PanelContainer.new()
	boite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boite.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.PANNEAU, 16, 14, Palette.ACCENT))
	haut.add_child(boite)
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 16)
	ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boite.add_child(ligne)
	ligne.add_child(rouet(40.0))
	_texte = StyleJeu.label(Textes.t("reseau.reconnexion"), 26, Palette.TEXTE)
	_texte.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(_texte)


func _regler_texte(texte: String) -> void:
	_texte_initial = texte
	if _texte != null:
		_texte.text = texte


func _exit_tree() -> void:
	if self == _plein:
		_plein = null
		_html_masquer()
	if self == _bandeau:
		_bandeau = null


# ----- Version HTML (web) : s'anime même quand le jeu est bloqué -----

static func _html_afficher(texte: String) -> void:
	if not OS.has_feature("web"):
		return
	var code := """
(function(t){
	var d = document.getElementById('eb-chargement');
	if (!d) {
		var s = document.createElement('style');
		s.textContent = '@keyframes eb-tourne{to{transform:rotate(360deg)}}@keyframes eb-barre{0%{left:-40%}100%{left:100%}}';
		document.head.appendChild(s);
		d = document.createElement('div');
		d.id = 'eb-chargement';
		d.style.cssText = 'position:fixed;left:0;top:0;right:0;bottom:0;z-index:99999;background:#0d0a17;display:flex;flex-direction:column;align-items:center;justify-content:center;color:#f4f1ea;font-family:sans-serif;';
		d.innerHTML = '<div style="width:84px;height:84px;box-sizing:border-box;border:10px solid #3a3256;border-top-color:§ACCENT§;border-radius:50%;animation:eb-tourne 0.9s linear infinite"></div>'
			+ '<div id="eb-chargement-texte" style="margin-top:30px;font-size:30px;font-weight:bold;text-align:center;padding:0 20px"></div>'
			+ '<div style="margin-top:24px;width:min(420px,80vw);height:14px;background:#2a2442;border-radius:7px;overflow:hidden;position:relative"><div style="position:absolute;top:0;width:40%;height:100%;background:§ACCENT§;border-radius:7px;animation:eb-barre 1.4s ease-in-out infinite"></div></div>'
			+ '<div style="margin-top:20px;font-size:18px;color:#b8bdd6">§PATIENCE§</div>';
		document.body.appendChild(d);
	}
	document.getElementById('eb-chargement-texte').textContent = t;
	d.style.display = 'flex';
})(§TEXTE§);
"""
	code = code.replace("§ACCENT§", "#" + Palette.ACCENT.to_html(false)) \
		.replace("§PATIENCE§", Textes.t("chargement.patience").replace("'", "\\'")) \
		.replace("§TEXTE§", JSON.stringify(texte))
	JavaScriptBridge.eval(code, true)


static func _html_masquer() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("var d = document.getElementById('eb-chargement'); if (d) { d.style.display = 'none'; }", true)


# ----- Dessins -----

## Un arc qui tourne.
class Rouet extends Control:
	var _angle: float = 0.0

	func _process(delta: float) -> void:
		_angle = fmod(_angle + delta * 6.0, TAU)
		queue_redraw()

	func _draw() -> void:
		var centre := size * 0.5
		var rayon := minf(size.x, size.y) * 0.5 - 6.0
		var epaisseur := maxf(rayon * 0.16, 3.0)
		draw_arc(centre, rayon, 0.0, TAU, 48, Color(0.23, 0.2, 0.34), epaisseur, true)
		draw_arc(centre, rayon, _angle, _angle + TAU * 0.3, 24, Palette.ACCENT, epaisseur, true)


## Un segment qui glisse sur un rail.
class Barre extends Control:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t = fmod(_t + delta * 0.7, 1.4)
		queue_redraw()

	func _draw() -> void:
		var rail := Rect2(Vector2.ZERO, size)
		draw_rect(rail, Color(0.16, 0.14, 0.26))
		var largeur := size.x * 0.4
		var x0 := clampf(_t * size.x - largeur, 0.0, size.x)
		var x1 := clampf(_t * size.x, 0.0, size.x)
		if x1 > x0:
			draw_rect(Rect2(x0, 0.0, x1 - x0, size.y), Palette.ACCENT)
