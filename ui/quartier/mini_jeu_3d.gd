class_name MiniJeu3D
extends MiniJeu
## Base des jeux joués sur le terrain (basket) : une caméra à soi, des textes à
## l'écran à la place du panneau, et la vue rendue au joueur en partant.

## Origine du jeu dans le monde, fournie par le quartier, et rotation du terrain (le quartier est tourné en ligne).
var terrain: Vector3
var lacet: float = 0.0
var modele: ModeleEcole
var monde: Node3D
var camera: Camera3D
var ecran: Control
var haut: VBoxContainer
var bas: VBoxContainer


func construire() -> void:
	panneau.visible = false
	monde = Node3D.new()
	monde.position = terrain
	monde.rotation.y = lacet
	add_child(monde)
	camera = Camera3D.new()
	camera.fov = 65.0
	monde.add_child(camera)
	ecran = Control.new()
	ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecran.theme = StyleJeu.theme
	add_child(ecran)
	haut = VBoxContainer.new()
	haut.set_anchors_preset(Control.PRESET_TOP_WIDE)
	haut.offset_top = 110.0
	haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecran.add_child(haut)
	bas = VBoxContainer.new()
	bas.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bas.offset_top = -180.0
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecran.add_child(bas)
	tree_exiting.connect(_rendre_la_vue)
	preparer()
	camera.make_current()


## À redéfinir : le décor et les textes du jeu.
func preparer() -> void:
	pass


func texte_ecran(parent: Control, taille: int, couleur: Color) -> Label:
	var l := StyleJeu.label("", taille, couleur, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l


## Prime en argent : « secondes » de revenus, avec un minimum selon la ville.
func prime(secondes: float, mini_montant: float) -> float:
	return roundf(maxf(mini_montant * float(modele.definition["facteur_prix"]), Economie.revenu_de_base() * secondes))


func verser(montant: float) -> void:
	EtatJeu.portefeuille.argent += montant
	EtatJeu.portefeuille.change.emit(EtatJeu.argent, montant)


func _rendre_la_vue() -> void:
	Input.mouse_mode = Parametres.mode_souris_jeu()
	if joueur != null and is_instance_valid(joueur):
		joueur.attendre_relachement = true
		joueur.camera.make_current()
