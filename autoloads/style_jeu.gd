extends Node
## Thème visuel commun de l'interface : police Rubik (OFL), coins arrondis, couleurs vives.
## Chaque racine d'interface fait : racine.theme = StyleJeu.theme

const CHEMIN_POLICE := "res://ui/polices/Rubik-Variable.ttf"

var police: Font
var police_grasse: Font
var police_noire: Font
var theme: Theme


func _ready() -> void:
	police = load(CHEMIN_POLICE)
	police_grasse = _variation(700)
	police_noire = _variation(900)
	theme = _construire_theme()


func _variation(graisse: int) -> FontVariation:
	var v := FontVariation.new()
	v.base_font = police
	var ts := TextServerManager.get_primary_interface()
	v.variation_opentype = {ts.name_to_tag("wght"): graisse}
	return v


## Boîte de style arrondie.
func boite(couleur: Color, rayon: int = 16, marge: float = 14.0, bordure: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = couleur
	s.set_corner_radius_all(rayon)
	s.content_margin_left = marge * 1.4
	s.content_margin_right = marge * 1.4
	s.content_margin_top = marge
	s.content_margin_bottom = marge
	s.anti_aliasing = true
	if bordure.a > 0.0:
		s.set_border_width_all(3)
		s.border_color = bordure
	return s


func _construire_theme() -> Theme:
	var t := Theme.new()
	t.default_font = police
	t.default_font_size = 28

	# Boutons
	t.set_stylebox("normal", "Button", boite(Palette.PANNEAU_CLAIR, 14, 12))
	t.set_stylebox("hover", "Button", boite(Palette.PANNEAU_SURVOL, 14, 12))
	t.set_stylebox("pressed", "Button", boite(Palette.ACCENT, 14, 12))
	t.set_stylebox("focus", "Button", boite(Color.TRANSPARENT, 14, 12, Palette.ACCENT))
	t.set_stylebox("disabled", "Button", boite(Color(Palette.PANNEAU_CLAIR, 0.5), 14, 12))
	t.set_font("font", "Button", police_grasse)
	t.set_color("font_color", "Button", Palette.TEXTE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Palette.FOND_SOMBRE)
	t.set_color("font_hover_pressed_color", "Button", Palette.FOND_SOMBRE)
	t.set_color("font_disabled_color", "Button", Palette.TEXTE_DOUX)

	# Panneaux
	t.set_stylebox("panel", "PanelContainer", boite(Palette.PANNEAU, 22, 22))
	t.set_stylebox("panel", "Panel", boite(Palette.PANNEAU, 22, 22))

	# Textes
	t.set_color("font_color", "Label", Palette.TEXTE)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.6))

	# Curseurs et cases à cocher
	var piste := boite(Palette.PANNEAU_CLAIR, 8, 4)
	t.set_stylebox("slider", "HSlider", piste)
	t.set_stylebox("grabber_area", "HSlider", boite(Palette.ACCENT, 8, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", boite(Palette.ACCENT, 8, 4))
	t.set_color("font_color", "CheckBox", Palette.TEXTE)
	t.set_color("font_hover_color", "CheckBox", Color.WHITE)
	t.set_color("font_pressed_color", "CheckBox", Palette.ACCENT)
	t.set_color("font_hover_pressed_color", "CheckBox", Palette.ACCENT)
	return t


## Raccourci pour créer un Label stylé.
func label(texte: String, taille: int = 28, couleur: Color = Palette.TEXTE, gras: bool = false) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	if gras:
		l.add_theme_font_override("font", police_grasse)
	return l
