class_name ObjetsEnMain
extends Node
## Ce que le joueur tient ou chevauche : une arme (1), rien (2), la trottinette (3), le chariot (4), la canne à
## pêche (5). Une seule chose à la fois ; C fait défiler les montures. La barre du bas montre ce qu'on possède,
## la monture est dessinée devant le joueur, et « en_main() » est envoyé aux autres joueurs.

var joueur: Joueur
var porte_armes: PorteArmes
var porte_canne: PorteCanne

var _barre: Label
var _visuel: Node3D
var _visuel_id: String = ""


func _ready() -> void:
	add_to_group("objets_en_main")
	var couche := CanvasLayer.new()
	couche.layer = 11
	add_child(couche)
	_barre = StyleJeu.label("", 26, Palette.TEXTE, true)
	_barre.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_barre.offset_top = -56.0
	_barre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barre.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12))
	_barre.add_theme_constant_override("outline_size", 8)
	couche.add_child(_barre)
	_actualiser()


func _unhandled_input(event: InputEvent) -> void:
	if joueur == null or not joueur.controles_actifs or event.is_echo():
		return
	if event.is_action_pressed("arme"):
		prendre_arme()
	elif event.is_action_pressed("mains"):
		tout_ranger()
	elif event.is_action_pressed("monture_trottinette"):
		monter("trottinette")
	elif event.is_action_pressed("monture_chariot"):
		monter("chariot")
	elif event.is_action_pressed("canne"):
		prendre_canne()
	elif event.is_action_pressed("mobilite"):
		_monture_suivante()


func _process(_delta: float) -> void:
	_actualiser()


## Ce qu'on a en main ou sous les pieds : id d'arme, « canne », « trottinette », « chariot » ou "".
func en_main() -> String:
	if porte_armes != null and porte_armes.sortie:
		return EtatJeu.arsenal.choisie
	if porte_canne != null and porte_canne.sortie:
		return "canne"
	return EtatJeu.mobilite.actif


func tout_ranger() -> void:
	porte_armes.ranger()
	porte_canne.ranger()
	EtatJeu.mobilite.ranger()


func prendre_arme() -> void:
	if EtatJeu.arsenal.armes.is_empty():
		return
	# Dans une école, l'arme reste rangée : on ne descend pas de sa monture pour rien.
	if not Balistique.dans_l_ecole(joueur.global_position):
		porte_canne.ranger()
		EtatJeu.mobilite.ranger()
	porte_armes.sortir()


func monter(id: String) -> void:
	if not EtatJeu.mobilite.possede(id):
		return
	porte_armes.ranger()
	porte_canne.ranger()
	EtatJeu.mobilite.choisir(id)
	_annoncer()


func prendre_canne() -> void:
	if not EtatJeu.peche.possede_canne():
		return
	if porte_canne.sortie:
		porte_canne.ranger()
		return
	porte_armes.ranger()
	EtatJeu.mobilite.ranger()
	porte_canne.sortir()


func _monture_suivante() -> void:
	if EtatJeu.mobilite.possedes.is_empty():
		return
	porte_armes.ranger()
	porte_canne.ranger()
	EtatJeu.mobilite.basculer()
	_annoncer()


func _annoncer() -> void:
	var m := EtatJeu.mobilite.actif
	Effets.nombre_flottant(get_parent(), joueur.global_position + Vector3(0, 2.0, 0) - joueur.global_transform.basis.z * 1.2,
		Textes.t("mobilite.etat_" + (m if m != "" else "pied")), Palette.ACCENT, 48)


## Texte de la barre ("" si on ne possède rien) : [touche] nom, avec une flèche sur l'objet en main.
func texte_barre() -> String:
	var courant := en_main()
	var objets: Array[String] = []
	if not EtatJeu.arsenal.armes.is_empty():
		objets.append(_case("arme", Textes.t("armes." + EtatJeu.arsenal.choisie), courant != "" and Equilibrage.ARMES.has(courant)))
	if EtatJeu.mobilite.possede("trottinette"):
		objets.append(_case("monture_trottinette", Textes.t("barre.trottinette"), courant == "trottinette"))
	if EtatJeu.mobilite.possede("chariot"):
		objets.append(_case("monture_chariot", Textes.t("barre.chariot"), courant == "chariot"))
	if EtatJeu.peche.possede_canne():
		objets.append(_case("canne", Textes.t("barre.canne"), courant == "canne"))
	if objets.is_empty():
		return ""
	# Les mains (touche 2) se placent juste après l'arme (touche 1).
	objets.insert(0 if EtatJeu.arsenal.armes.is_empty() else 1, _case("mains", Textes.t("barre.mains"), courant == ""))
	return "     ".join(objets)


func _case(action: String, nom: String, choisi: bool) -> String:
	return "%s[%s] %s" % ["▶ " if choisi else "", Parametres.nom_touche(action), nom]


func _actualiser() -> void:
	if joueur == null:
		return
	var texte := texte_barre()
	if _barre.text != texte:
		_barre.text = texte
	_barre.visible = joueur.controles_actifs
	var monture := EtatJeu.mobilite.actif
	if monture != _visuel_id:
		_visuel_id = monture
		if _visuel != null:
			_visuel.queue_free()
			_visuel = null
		if monture != "":
			_visuel = Node3D.new()
			_visuel.position = place_monture(monture)
			joueur.add_child(_visuel)
			BoutiqueMobilite.modele(_visuel, monture)
	if _visuel != null:
		_visuel.visible = Voiture.en_cours() == null and Aeronef.actif == null


## Où se place la monture par rapport aux pieds (le guidon ou le bord du chariot restent visibles devant soi).
static func place_monture(id: String) -> Vector3:
	return Vector3(0.0, 0.0, -0.35 if id == "trottinette" else -1.15)