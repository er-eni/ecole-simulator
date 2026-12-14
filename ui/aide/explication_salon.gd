class_name ExplicationSalon
extends FenetrePause
## Explication animée du salon étudiant, en trois temps : on paie le stand, les visiteurs repartent avec une
## brochure, les prospects affluent à l'école. Montrée à la première entrée, puis à la demande.

const ETAPES := 3
const DUREE_ETAPE_S := 6.0

var etape: int = 0
var _dessin: Dessin
var _legende: Label
var _bouton: Button


func construire() -> void:
	EtatJeu.aides.marquer("salon_etudiant")
	texte(Textes.t("salon_etudiant.explication_titre"), 44, Palette.ACCENT, true)
	_dessin = Dessin.new()
	_dessin.custom_minimum_size = Vector2(1000, 320)
	_dessin.fenetre = self
	contenu.add_child(_dessin)
	_legende = texte("", 30, Palette.TEXTE, true)
	_legende.custom_minimum_size = Vector2(1000, 90)
	_legende.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texte(Textes.t("salon_etudiant.explication_chiffres", {"prix": FormatNombres.argent(EtatJeu.ecole().evenements.prix_stand()),
		"duree": roundi(Equilibrage.SALON_DUREE_S), "recharge": roundi(Equilibrage.SALON_RECHARGE_S / 60.0)}), 22, Palette.ACCENT_2)
	_bouton = Button.new()
	_bouton.custom_minimum_size = Vector2(360, 70)
	_bouton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bouton.pressed.connect(suivant)
	contenu.add_child(_bouton)
	_montrer(0)


func _montrer(n: int) -> void:
	etape = n
	_dessin.temps = 0.0
	_legende.text = "%d/%d · %s" % [n + 1, ETAPES, Textes.t("salon_etudiant.explication_%d" % (n + 1),
		{"facteur": roundi(Equilibrage.SALON_FACTEUR)})]
	_bouton.text = Textes.t("salon_etudiant.suivant" if n + 1 < ETAPES else "fiche.compris")


func suivant() -> void:
	if etape + 1 < ETAPES:
		_montrer(etape + 1)
	else:
		fermer()


func entree(event: InputEvent) -> void:
	# Entrée seulement : E pourrait être encore enfoncée à l'ouverture.
	if event is InputEventKey and event.is_pressed() and not event.is_echo() \
			and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		suivant()


## Le petit film : notre stand à gauche, notre école à droite, des bonshommes entre les deux.
class Dessin extends Control:
	const SOL := 270.0
	var fenetre: ExplicationSalon
	var temps: float = 0.0

	func _process(delta: float) -> void:
		temps += delta
		# Passe tout seul à l'étape suivante, sans jamais fermer la fenêtre.
		if temps > ExplicationSalon.DUREE_ETAPE_S and fenetre.etape + 1 < ExplicationSalon.ETAPES:
			fenetre.suivant()
		queue_redraw()

	func _draw() -> void:
		var etape := fenetre.etape
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.12, 0.24))
		draw_rect(Rect2(0, SOL, size.x, size.y - SOL), Color(0.25, 0.28, 0.4))
		_stand(etape)
		_ecole(etape)
		match etape:
			0:
				_bonhomme(Vector2(70, SOL), Color(0.35, 0.8, 1.0), 0.0)
				_ecrire(Textes.t("salon_etudiant.toi"), Vector2(70, SOL + 30), 20, Color.WHITE)
				var f := fposmod(temps, 1.5) / 1.1
				if f < 1.0:
					var piece := Vector2(90, 180).lerp(Vector2(270, 170), f) - Vector2(0, sin(f * PI) * 90.0)
					draw_circle(piece, 22.0, Color(1.0, 0.8, 0.2))
					draw_circle(piece, 16.0, Color(1.0, 0.9, 0.45))
					_ecrire("€", piece + Vector2(0, 10), 28, Color(0.45, 0.3, 0.0))
				else:
					draw_arc(Vector2(270, 170), 40.0 + (f - 1.0) * 120.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.3, 0.8), 5.0)
			1:
				for i in 4:
					var f := fposmod(temps / 4.0 + i * 0.25, 1.0)
					var servi := f > 0.4
					var x := lerpf(40.0, 270.0, f / 0.4) if not servi else lerpf(270.0, 780.0, (f - 0.4) / 0.6)
					_bonhomme(Vector2(x, SOL), Color.from_hsv(0.08 + i * 0.23, 0.6, 0.95), temps * 9.0 + i)
					if servi:
						draw_rect(Rect2(x + 10, SOL - 52, 18, 24), Color.WHITE)
						draw_rect(Rect2(x + 13, SOL - 47, 12, 3), Palette.ACCENT)
			2:
				var nombre := mini(1 + int(temps * 2.5), 9)
				for i in nombre:
					_bonhomme(Vector2(780.0 - i * 42.0, SOL), Color.from_hsv(fposmod(i * 0.19, 1.0), 0.6, 0.95), 0.0)
				var taille := 90 + int(sin(temps * 6.0) * 8.0)
				_ecrire("x%d" % roundi(Equilibrage.SALON_FACTEUR), Vector2(520, 120), taille, Color(0.35, 1.0, 0.55))
				var reste := 1.0 - fposmod(temps / ExplicationSalon.DUREE_ETAPE_S, 1.0)
				draw_rect(Rect2(400, 145, 240, 14), Color(0, 0, 0, 0.4))
				draw_rect(Rect2(400, 145, 240 * reste, 14), Color(0.35, 1.0, 0.55))

	func _stand(etape: int) -> void:
		var lumiere := 1.0 if etape < 2 else 0.5
		draw_rect(Rect2(190, 110, 160, 90), Color(0.85, 0.45, 0.1) * Color(lumiere, lumiere, lumiere))
		draw_rect(Rect2(196, 110, 6, SOL - 110), Color(0.7, 0.72, 0.78))
		draw_rect(Rect2(338, 110, 6, SOL - 110), Color(0.7, 0.72, 0.78))
		draw_rect(Rect2(205, 205, 130, SOL - 205), Color(0.55, 0.36, 0.2) * Color(lumiere, lumiere, lumiere))
		_ecrire(Textes.t("salon_etudiant.notre_stand"), Vector2(270, 100), 24, Color(1.0, 0.85, 0.35))

	func _ecole(etape: int) -> void:
		var lumiere := 1.0 if etape > 0 else 0.45
		var teinte := Color(lumiere, lumiere, lumiere)
		draw_rect(Rect2(820, 130, 150, SOL - 130), Color(0.93, 0.9, 0.82) * teinte)
		draw_colored_polygon(PackedVector2Array([Vector2(805, 130), Vector2(895, 70), Vector2(985, 130)]), Color(0.75, 0.25, 0.2) * teinte)
		for i in 3:
			draw_rect(Rect2(835 + i * 45, 150, 30, 34), Color(0.4, 0.75, 1.0) * teinte)
		draw_rect(Rect2(875, 215, 40, SOL - 215), Color(0.3, 0.2, 0.15) * teinte)
		_ecrire(Textes.t("salon_etudiant.ton_ecole"), Vector2(895, 58), 24, Color.WHITE)

	## Un bonhomme debout sur « pied » ; « pas » fait balancer les jambes.
	func _bonhomme(pied: Vector2, couleur: Color, pas: float) -> void:
		var ecart := sin(pas) * 9.0 if pas != 0.0 else 6.0
		draw_line(pied + Vector2(0, -28), pied + Vector2(ecart, 0), couleur.darkened(0.4), 6.0)
		draw_line(pied + Vector2(0, -28), pied + Vector2(-ecart, 0), couleur.darkened(0.4), 6.0)
		draw_rect(Rect2(pied.x - 10, pied.y - 60, 20, 34), couleur)
		draw_circle(pied + Vector2(0, -72), 12.0, Color(0.95, 0.78, 0.62))

	func _ecrire(t: String, centre: Vector2, taille: int, couleur: Color) -> void:
		var police := StyleJeu.police_noire
		var largeur := police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		var origine := centre - Vector2(largeur * 0.5, 0)
		draw_string_outline(police, origine, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 8, Color(0.06, 0.05, 0.1))
		draw_string(police, origine, t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)
