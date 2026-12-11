class_name MiniJeuReparation
extends MiniJeu
## Tâche D : mini-QTE de réparation (1–2 s). Appuyer quand le curseur est dans la zone verte.
## Chaque échec élargit la zone : jamais pénible.

var _barre: Control
var _etat: Label
var _temps: float = 0.0
var _largeur: float = Equilibrage.QTE_LARGEUR_ZONE
var _centre_zone: float = 0.5
var _curseur: float = 0.0
var _flash: Color = Color.TRANSPARENT


func construire() -> void:
	titre(Textes.t("qte.titre"))
	ligne(Textes.t("qte.consigne", {"touche": Parametres.nom_touche("interagir")}), 28, Palette.TEXTE_DOUX)
	_barre = Control.new()
	_barre.custom_minimum_size = Vector2(740, 70)
	_barre.draw.connect(_dessiner)
	contenu.add_child(_barre)
	_etat = ligne(" ", 30, Palette.TEXTE)
	ligne(Textes.t("mini_jeu.annuler"), 22, Palette.TEXTE_DOUX)
	_centre_zone = randf_range(0.3, 0.7)
	_temps = randf() * 0.5


func _process(delta: float) -> void:
	if _fini:
		return
	_temps += delta
	_curseur = pingpong(_temps * Equilibrage.QTE_VITESSE, 1.0)
	_flash = _flash.lerp(Color.TRANSPARENT, 1.0 - exp(-6.0 * delta))
	_barre.queue_redraw()


func entree(event: InputEvent) -> void:
	if not (event.is_action_pressed("interagir") or event.is_action_pressed("action_principale")):
		return
	get_viewport().set_input_as_handled()
	if absf(_curseur - _centre_zone) <= _largeur * 0.5:
		_etat.text = Textes.t("qte.reussi")
		_etat.add_theme_color_override("font_color", Palette.ARGENT)
		_flash = Color(Palette.ARGENT, 0.8)
		_terminer(true)
	else:
		_etat.text = Textes.t("qte.rate")
		_etat.add_theme_color_override("font_color", Palette.DANGER)
		_flash = Color(Palette.DANGER, 0.7)
		_largeur = minf(_largeur + Equilibrage.QTE_BONUS_ECHEC, 0.9)
		secouer()


func _dessiner() -> void:
	var t := _barre.size
	var piste := Rect2(Vector2(0, 14), Vector2(t.x, t.y - 28))
	_barre.draw_rect(piste, Palette.FOND_SOMBRE)
	var g := clampf(_centre_zone - _largeur * 0.5, 0.0, 1.0)
	var d := clampf(_centre_zone + _largeur * 0.5, 0.0, 1.0)
	_barre.draw_rect(Rect2(Vector2(g * t.x, 14), Vector2((d - g) * t.x, t.y - 28)), Palette.ARGENT)
	if _flash.a > 0.01:
		_barre.draw_rect(piste, _flash)
	var x := _curseur * t.x
	_barre.draw_rect(Rect2(Vector2(x - 6, 0), Vector2(12, t.y)), Palette.ACCENT)
	_barre.draw_rect(Rect2(Vector2(x - 6, 0), Vector2(12, t.y)), Palette.FOND_SOMBRE, false, 2.0)
