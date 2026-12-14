class_name ModelesMaisons
extends RefCounted
## Les dix maisons du constructeur, de la maisonnette au palace. Tout est construit en coordonnées de la parcelle :
## l'origine est le milieu de la façade (côté route), la façade regarde vers -z, la parcelle s'étend sur x de -12 à 12
## et sur z de 0 à 30. Seuls les volumes principaux sont solides : on peut se promener dans les jardins.

const VERRE := Color(0.42, 0.68, 0.85)
const BRIQUE := Color(0.62, 0.3, 0.22)
const PIERRE := Color(0.64, 0.62, 0.58)
const ARDOISE := Color(0.25, 0.28, 0.34)
const OR := Color(0.88, 0.72, 0.28)
const BLANC := Color(0.96, 0.96, 0.94)
const GRAVIER := Color(0.82, 0.78, 0.7)
const EAU := Color(0.25, 0.7, 0.92)

## Gabarit de chaque maison : largeur (x), profondeur (z), hauteur des murs, z de la façade. Le chantier s'en sert
## pour élever des murs de la bonne taille au bon endroit.
const GABARITS: Dictionary = {
	"petite": [5.6, 4.6, 2.6, 11.0],
	"pavillon": [11.6, 6.0, 2.8, 10.0],
	"bretonne": [9.4, 6.0, 3.0, 10.0],
	"etage": [9.0, 7.0, 5.8, 9.0],
	"longere": [16.0, 5.4, 2.8, 10.0],
	"moderne": [12.0, 8.0, 6.3, 9.0],
	"piscine": [12.0, 7.0, 6.0, 9.0],
	"manoir": [20.0, 9.0, 6.4, 9.0],
	"chateau": [16.0, 8.0, 9.0, 9.0],
	"palace": [22.0, 10.0, 10.0, 14.0],
}

## Agrandissement de l'extérieur des petites maisons (les plus grosses remplissent déjà leur parcelle de 24 m).
const ECHELLES: Dictionary = {"petite": 1.6, "pavillon": 1.25, "bretonne": 1.25, "etage": 1.25, "longere": 1.1, "moderne": 1.1, "piscine": 1.1}

static var _maillages: Dictionary = {}


static func echelle(id: String) -> float:
	return float(ECHELLES.get(id, 1.0))


## Construit la maison « id » dans un nœud posé à l'origine de la parcelle ; renvoie ce nœud.
static func construire(parent: Node3D, id: String) -> Node3D:
	var h := Node3D.new()
	h.name = "Maison"
	h.scale = Vector3.ONE * echelle(id)
	parent.add_child(h)
	match id:
		"petite": _petite(h)
		"pavillon": _pavillon(h)
		"bretonne": _bretonne(h)
		"etage": _etage(h)
		"longere": _longere(h)
		"moderne": _moderne(h)
		"piscine": _piscine(h)
		"manoir": _manoir(h)
		"chateau": _chateau(h)
		"palace": _palace(h)
	return h


# ----- Les dix maisons -----

static func _petite(h: Node3D) -> void:
	var z0 := 11.0
	_solide(h, Vector3(5.6, 2.6, 4.6), Vector3(0, 1.3, z0 + 2.3), Color(0.94, 0.87, 0.72))
	_prisme(h, Vector3(0, 2.6, z0 + 2.3), 6.4, 5.4, 1.7, Color(0.52, 0.3, 0.22), true)
	_porte(h, 0.0, z0, Palette.BOIS, 0.9, 1.9)
	for x: float in [-1.8, 1.8]:
		_fenetre(h, x, 1.5, z0, 0.9, 0.9)
	_cheminee(h, Vector3(1.6, 3.4, z0 + 3.4), 0.5, 1.4)
	_chemin(h, 0.0, z0, 1.2)
	_cloture(h, 1.0, 8.0, Palette.BOIS_CLAIR)
	_arbre(h, -7.0, 16.0, 0.8)
	_massif(h, Vector3(-2.6, 0.0, z0 - 0.7), 1.6, Color(0.95, 0.55, 0.65))
	_massif(h, Vector3(2.6, 0.0, z0 - 0.7), 1.6, Color(0.98, 0.85, 0.3))


static func _pavillon(h: Node3D) -> void:
	var z0 := 10.0
	_solide(h, Vector3(8.0, 2.8, 6.0), Vector3(-1.2, 1.4, z0 + 3.0), Color(0.96, 0.9, 0.7))
	_prisme(h, Vector3(-1.2, 2.8, z0 + 3.0), 8.8, 7.0, 2.0, Color(0.7, 0.3, 0.22))
	# Garage
	_solide(h, Vector3(3.6, 2.4, 5.6), Vector3(4.6, 1.2, z0 + 2.8), Color(0.92, 0.92, 0.9))
	_b(h, Vector3(4.0, 0.25, 6.0), Vector3(4.6, 2.52, z0 + 2.8), Color(0.3, 0.31, 0.35))
	_b(h, Vector3(2.7, 2.0, 0.08), Vector3(4.6, 1.0, z0 - 0.03), Color(0.7, 0.72, 0.76))
	for i in 4:
		_b(h, Vector3(2.7, 0.05, 0.1), Vector3(4.6, 0.5 + i * 0.5, z0 - 0.06), Color(0.55, 0.57, 0.62))
	_b(h, Vector3(3.0, 0.03, z0), Vector3(4.6, 0.05, z0 * 0.5), GRAVIER)
	# Porte sous un auvent, fenêtres à volets verts
	_porte(h, -1.2, z0, Color(0.25, 0.4, 0.3), 1.0, 2.0)
	_b(h, Vector3(2.2, 0.15, 1.3), Vector3(-1.2, 2.4, z0 - 0.6), Color(0.35, 0.36, 0.4))
	for x: float in [-2.2, -0.2]:
		_b(h, Vector3(0.1, 2.4, 0.1), Vector3(x, 1.2, z0 - 1.2), Color(0.35, 0.36, 0.4))
	for x: float in [-4.0, 1.7]:
		_fenetre(h, x, 1.6, z0, 1.2, 1.1)
		_volets(h, x, 1.6, z0, 1.2, 1.1, Color(0.3, 0.5, 0.35))
	_chemin(h, -1.2, z0, 1.3)
	_cheminee(h, Vector3(-4.0, 3.8, z0 + 4.0), 0.6, 1.6)
	for x: float in [-9.0, 9.0]:
		_b(h, Vector3(5.0, 0.8, 0.7), Vector3(x, 0.4, 1.5), Palette.PLANTE.darkened(0.15))
	_arbre(h, -8.0, 17.0, 1.0)
	_arbre(h, 8.5, 18.0, 0.9)


static func _bretonne(h: Node3D) -> void:
	var z0 := 10.0
	var bleu := Color(0.2, 0.38, 0.62)
	_solide(h, Vector3(9.4, 3.0, 6.0), Vector3(0, 1.5, z0 + 3.0), PIERRE)
	_prisme(h, Vector3(0, 3.0, z0 + 3.0), 10.2, 7.2, 3.4, ARDOISE)
	for x: float in [-2.6, 2.6]:   # lucarnes
		_b(h, Vector3(1.5, 1.5, 1.2), Vector3(x, 5.05, z0 + 1.6), PIERRE)
		_fenetre(h, x, 5.0, z0 + 1.0, 0.7, 0.8)
		_prisme(h, Vector3(x, 5.8, z0 + 1.6), 1.9, 1.8, 0.8, ARDOISE, true)
	for x: float in [-4.0, 4.0]:
		_cheminee(h, Vector3(x, 6.4, z0 + 3.0), 0.6, 1.4, PIERRE)
	for x: float in [-3.0, 3.0]:
		_fenetre(h, x, 1.7, z0, 1.1, 1.3)
		_volets(h, x, 1.7, z0, 1.1, 1.3, bleu)
	_porte(h, 0.0, z0, bleu, 1.1, 2.1)
	for x: float in [-1.9, 1.9]:   # hortensias
		_massif(h, Vector3(x, 0.0, z0 - 0.6), 0.9, Color(0.45, 0.55, 0.95))
	for x: float in [-7.5, 7.5]:   # murets de pierre
		_b(h, Vector3(9.0, 0.7, 0.5), Vector3(x, 0.35, 1.5), PIERRE)
	_chemin(h, 0.0, z0, 1.4, Color(0.6, 0.6, 0.58))
	_arbre(h, -8.0, 18.0, 1.1)


static func _etage(h: Node3D) -> void:
	var z0 := 9.0
	var volet := Color(0.3, 0.5, 0.35)
	_solide(h, Vector3(9.0, 5.8, 7.0), Vector3(0, 2.9, z0 + 3.5), Color(0.95, 0.9, 0.78))
	_b(h, Vector3(9.2, 0.15, 7.2), Vector3(0, 2.95, z0 + 3.5), BLANC)
	_pyramide(h, Vector3(0, 5.8, z0 + 3.5), 10.0, 8.0, 2.4, Color(0.72, 0.33, 0.2))
	for x: float in [-3.0, 3.0]:
		_fenetre(h, x, 1.6, z0, 1.2, 1.4)
		_volets(h, x, 1.6, z0, 1.2, 1.4, volet)
	for x: float in [-3.0, 3.0]:
		_fenetre(h, x, 4.5, z0, 1.2, 1.4)
		_volets(h, x, 4.5, z0, 1.2, 1.4, volet)
	_fenetre(h, 0.0, 4.5, z0, 1.0, 2.0)   # porte-fenêtre du balcon
	_porte(h, 0.0, z0, Palette.BOIS, 1.1, 2.1)
	# Balcon sur deux colonnes
	_b(h, Vector3(3.0, 0.18, 1.4), Vector3(0, 2.65, z0 - 0.7), BLANC)
	for x: float in [-1.3, 1.3]:
		_b(h, Vector3(0.18, 2.6, 0.18), Vector3(x, 1.3, z0 - 1.3), BLANC)
	_b(h, Vector3(3.0, 0.5, 0.06), Vector3(0, 3.0, z0 - 1.4), BLANC)
	_chemin(h, 0.0, z0 - 1.4, 1.4)
	_cloture(h, 1.0, 10.0, BLANC, 0.9, 1.6)
	_arbre(h, -8.0, 14.0, 1.0)
	_arbre(h, 8.5, 20.0, 1.1)
	_cheminee(h, Vector3(2.5, 7.0, z0 + 4.5), 0.6, 1.3, BRIQUE)


static func _longere(h: Node3D) -> void:
	var z0 := 10.0
	var bois := Color(0.55, 0.38, 0.25)
	_solide(h, Vector3(16.0, 2.8, 5.4), Vector3(0, 1.4, z0 + 2.7), Color(0.8, 0.72, 0.55))
	_prisme(h, Vector3(0, 2.8, z0 + 2.7), 17.2, 6.6, 2.3, ARDOISE)
	for x: float in [-6.0, -2.4, 2.4, 6.0]:
		_fenetre(h, x, 1.5, z0, 0.9, 1.2, Color(0.9, 0.88, 0.8))
		_volets(h, x, 1.5, z0, 0.9, 1.2, bois)
	_porte(h, 0.0, z0, bois, 1.4, 2.1)
	for x: float in [-7.4, 7.4]:
		_cheminee(h, Vector3(x, 4.6, z0 + 2.7), 0.7, 1.8, PIERRE)
	# Muret de pierre, piliers et puits
	for x: float in [-7.0, 7.0]:
		_b(h, Vector3(8.0, 0.8, 0.4), Vector3(x, 0.4, 2.0), PIERRE)
	for x: float in [-1.0, 1.0]:
		_b(h, Vector3(0.5, 1.2, 0.5), Vector3(x * 1.6, 0.6, 2.0), PIERRE.darkened(0.1))
	_chemin(h, 0.0, z0, 1.6, Color(0.7, 0.66, 0.58))
	Construction.cylindre(h, 0.7, 0.9, Vector3(-9.0, 0.45, 6.0), PIERRE)
	for x: float in [-9.6, -8.4]:
		_b(h, Vector3(0.1, 1.7, 0.1), Vector3(x, 1.3, 6.0), bois)
	_prisme(h, Vector3(-9.0, 2.3, 6.0), 1.6, 1.4, 0.6, bois)
	_arbre(h, 9.0, 18.0, 1.0)
	_massif(h, Vector3(-4.2, 0.0, z0 - 0.6), 1.2, Color(0.9, 0.4, 0.5))
	_massif(h, Vector3(4.2, 0.0, z0 - 0.6), 1.2, Color(0.7, 0.5, 0.9))


static func _moderne(h: Node3D) -> void:
	var z0 := 9.0
	var anthracite := Color(0.2, 0.21, 0.24)
	var bois := Color(0.55, 0.38, 0.25)
	_solide(h, Vector3(12.0, 3.3, 8.0), Vector3(0, 1.65, z0 + 4.0), Color(0.95, 0.95, 0.93))
	_solide(h, Vector3(7.5, 3.0, 6.0), Vector3(2.2, 4.8, z0 + 3.5), Color(0.93, 0.93, 0.91))
	_b(h, Vector3(13.0, 0.3, 9.0), Vector3(0, 3.45, z0 + 4.0), anthracite)
	_b(h, Vector3(8.3, 0.3, 6.8), Vector3(2.2, 6.45, z0 + 3.5), anthracite)
	_b(h, Vector3(4.0, 2.6, 0.1), Vector3(3.6, 4.8, z0 + 0.45), bois)
	Construction.vitre(h, Vector3(6.0, 2.4, 0.08), Vector3(-2.6, 1.6, z0 - 0.03), true)
	for x: float in [-5.6, -2.6, 0.4]:
		_b(h, Vector3(0.1, 2.4, 0.1), Vector3(x, 1.6, z0 - 0.08), anthracite)
	_b(h, Vector3(1.3, 2.3, 0.08), Vector3(3.5, 1.15, z0 - 0.03), bois)
	Construction.vitre(h, Vector3(2.8, 1.6, 0.08), Vector3(-0.2, 4.8, z0 + 0.47), true)
	_b(h, Vector3(12.6, 0.06, 0.06), Vector3(0, 3.28, z0 - 0.06), Color(1.0, 0.9, 0.6), 2.0)
	# Carport et voiture
	_b(h, Vector3(4.6, 0.2, 6.0), Vector3(-9.0, 2.9, z0 + 3.0), anthracite)
	for z: float in [z0, z0 + 6.0]:
		Construction.cylindre(h, 0.08, 2.8, Vector3(-11.1, 1.4, z), anthracite)
	_b(h, Vector3(1.8, 0.6, 3.8), Vector3(-9.0, 0.55, z0 + 3.0), Color(0.15, 0.25, 0.5))
	Construction.vitre(h, Vector3(1.6, 0.5, 2.0), Vector3(-9.0, 1.05, z0 + 3.2))
	_b(h, Vector3(2.0, 0.03, z0), Vector3(3.5, 0.05, z0 * 0.5), GRAVIER)
	for i in 4:   # pas japonais
		_b(h, Vector3(0.9, 0.04, 0.5), Vector3(3.5, 0.06, 1.0 + i * 1.9), Color(0.55, 0.55, 0.57))
	_arbre(h, 9.0, 20.0, 1.1)
	_massif(h, Vector3(-4.0, 0.0, z0 - 1.0), 2.0, Color(0.85, 0.85, 0.8))


static func _piscine(h: Node3D) -> void:
	var z0 := 9.0
	var bois := Color(0.7, 0.55, 0.36)
	_solide(h, Vector3(12.0, 3.2, 7.0), Vector3(-4.0, 1.6, z0 + 3.5), Color(0.93, 0.9, 0.82))
	_solide(h, Vector3(6.0, 2.8, 5.0), Vector3(-6.5, 4.6, z0 + 3.0), Color(0.95, 0.93, 0.88))
	_b(h, Vector3(12.8, 0.3, 7.8), Vector3(-4.0, 3.35, z0 + 3.5), BLANC)
	_b(h, Vector3(6.8, 0.3, 5.8), Vector3(-6.5, 6.15, z0 + 3.0), BLANC)
	Construction.vitre(h, Vector3(7.0, 2.4, 0.08), Vector3(-3.2, 1.5, z0 - 0.03), true)
	Construction.vitre(h, Vector3(4.5, 1.7, 0.08), Vector3(-6.5, 4.6, z0 + 0.47), true)
	_b(h, Vector3(1.1, 2.2, 0.08), Vector3(-9.2, 1.1, z0 - 0.03), bois)
	_b(h, Vector3(3.0, 2.4, 0.1), Vector3(-0.2, 1.4, z0 - 0.03), bois.darkened(0.15))
	# Terrasse, piscine, transats, parasol, palmiers
	_b(h, Vector3(10.0, 0.06, 8.0), Vector3(6.5, 0.04, z0 + 1.5), bois)
	_b(h, Vector3(7.6, 0.12, 4.1), Vector3(6.5, 0.1, z0 + 0.5), BLANC)
	_b(h, Vector3(7.0, 0.08, 3.5), Vector3(6.5, 0.14, z0 + 0.5), EAU, 0.5)
	for i in 3:
		_b(h, Vector3(0.7, 0.25, 1.9), Vector3(3.6 + i * 1.2, 0.2, z0 + 4.4), BLANC)
		_b(h, Vector3(0.7, 0.5, 0.1), Vector3(3.6 + i * 1.2, 0.5, z0 + 5.3), BLANC)
	Construction.cylindre(h, 0.04, 2.2, Vector3(9.6, 1.1, z0 + 4.0), Palette.METAL)
	Construction.cylindre(h, 1.4, 0.4, Vector3(9.6, 2.3, z0 + 4.0), Color(0.95, 0.5, 0.45), 0.0)
	for p: Vector2 in [Vector2(-9.5, 20.0), Vector2(10.0, 11.0), Vector2(10.5, 21.0)]:
		_palmier(h, p.x, p.y)
	_chemin(h, -9.2, z0, 1.2)
	_massif(h, Vector3(-3.5, 0.0, z0 - 0.8), 3.0, Color(0.95, 0.6, 0.3))


static func _manoir(h: Node3D) -> void:
	var z0 := 9.0
	var ivoire := Color(0.96, 0.93, 0.84)
	_solide(h, Vector3(10.0, 6.4, 9.0), Vector3(0, 3.2, z0 + 4.5), ivoire)
	for s: float in [-1.0, 1.0]:
		_solide(h, Vector3(5.0, 5.4, 7.0), Vector3(s * 7.5, 2.7, z0 + 3.5), ivoire)
		_pyramide(h, Vector3(s * 7.5, 5.4, z0 + 3.5), 5.8, 7.8, 2.4, ARDOISE)
		_cheminee(h, Vector3(s * 9.2, 7.0, z0 + 4.5), 0.6, 1.5, BRIQUE)
		for x: float in [6.6, 8.4]:
			for y: float in [1.7, 4.1]:
				_fenetre(h, s * x, y, z0, 0.9, 1.4)
	_pyramide(h, Vector3(0, 6.4, z0 + 4.5), 11.0, 10.0, 3.2, ARDOISE)
	# Portique à colonnes et fronton
	for i in 4:
		Construction.cylindre(h, 0.28, 5.2, Vector3(-2.7 + i * 1.8, 2.6, z0 - 1.2), BLANC)
	_b(h, Vector3(7.4, 0.5, 2.6), Vector3(0, 5.45, z0 - 0.5), BLANC)
	_prisme(h, Vector3(0, 5.7, z0 - 0.5), 7.8, 2.8, 1.4, BLANC, true)
	for i in 3:   # perron
		_b(h, Vector3(5.2 - i * 0.4, 0.2, 1.2), Vector3(0, 0.1 + i * 0.2, z0 - 1.9 + i * 0.35), Color(0.85, 0.83, 0.78))
	_porte(h, 0.0, z0, Color(0.3, 0.2, 0.15), 1.6, 2.8)
	for x: float in [-4.2, 4.2]:
		_fenetre(h, x, 1.7, z0, 1.1, 1.8)
	for x: float in [-4.2, -1.4, 1.4, 4.2]:
		_fenetre(h, x, 4.4, z0 + 0.0, 1.1, 1.6)
	# Grille dorée, piliers et allée de gravier
	for s: float in [-1.0, 1.0]:
		_b(h, Vector3(0.8, 3.2, 0.8), Vector3(s * 3.0, 1.6, 1.0), PIERRE)
		Construction.sphere(h, 0.35, Vector3(s * 3.0, 3.45, 1.0), OR)
		_b(h, Vector3(8.0, 0.1, 0.1), Vector3(s * 7.4, 1.7, 1.0), OR.darkened(0.2))
		_b(h, Vector3(8.0, 0.1, 0.1), Vector3(s * 7.4, 0.3, 1.0), OR.darkened(0.2))
		for i in 6:
			_b(h, Vector3(0.06, 1.7, 0.06), Vector3(s * (4.0 + i * 1.4), 1.0, 1.0), OR.darkened(0.2))
	_b(h, Vector3(5.0, 0.03, z0 - 1.5), Vector3(0, 0.05, (z0 - 1.5) * 0.5 + 0.5), GRAVIER)
	for s: float in [-1.0, 1.0]:   # topiaires et parterres
		for z: float in [5.0, 7.5]:
			Construction.cylindre(h, 0.7, 2.2, Vector3(s * 3.6, 1.1, z), Palette.PLANTE.darkened(0.3), 0.0)
		_massif(h, Vector3(s * 6.5, 0.0, 5.0), 2.4, Color(0.85, 0.2, 0.3))
	_arbre(h, -10.0, 20.0, 1.3)
	_arbre(h, 10.0, 20.0, 1.3)


static func _chateau(h: Node3D) -> void:
	var z0 := 9.0
	var pierre := Color(0.7, 0.68, 0.64)
	_solide(h, Vector3(16.0, 9.0, 8.0), Vector3(0, 4.5, z0 + 4.0), pierre)
	_solide(h, Vector3(7.0, 13.0, 6.0), Vector3(0, 6.5, z0 + 5.0), pierre.darkened(0.05))
	_pyramide(h, Vector3(0, 13.0, z0 + 5.0), 8.0, 7.0, 4.0, Color(0.55, 0.2, 0.2))
	# Quatre tours rondes à toit pointu
	for s: float in [-1.0, 1.0]:
		for z: float in [z0 + 0.6, z0 + 7.4]:
			Construction.cylindre(h, 2.6, 13.0, Vector3(s * 8.4, 6.5, z), pierre.lightened(0.05))
			Construction.cylindre(h, 3.1, 5.0, Vector3(s * 8.4, 15.5, z), Color(0.28, 0.34, 0.62), 0.0)
			Construction.collision_boite(h, Vector3(4.8, 13.0, 4.8), Vector3(s * 8.4, 6.5, z))
		for y: float in [5.0, 9.0]:
			Construction.vitre(h, Vector3(0.5, 0.9, 0.1), Vector3(s * 8.4, y, z0 - 2.0), true)
	# Créneaux, porte à herse, fenêtres
	for i in 8:
		_b(h, Vector3(1.0, 0.9, 0.9), Vector3(-7.0 + i * 2.0, 9.45, z0 + 0.45), pierre.darkened(0.1))
	_b(h, Vector3(3.2, 4.2, 0.12), Vector3(0, 2.1, z0 - 0.03), Color(0.1, 0.08, 0.07))
	for i in 5:
		_b(h, Vector3(0.08, 4.0, 0.1), Vector3(-1.2 + i * 0.6, 2.1, z0 - 0.1), Color(0.35, 0.35, 0.4))
	for x: float in [-6.0, -3.5, 3.5, 6.0]:
		Construction.vitre(h, Vector3(0.9, 1.8, 0.1), Vector3(x, 6.0, z0 - 0.03), true)
	for s: float in [-1.0, 1.0]:
		Construction.sphere(h, 0.18, Vector3(s * 2.2, 3.0, z0 - 0.4), Color(1.0, 0.7, 0.25))
		_b(h, Vector3(0.1, 0.5, 0.1), Vector3(s * 2.2, 2.7, z0 - 0.3), Palette.METAL)
	# Drapeau
	Construction.cylindre(h, 0.05, 4.0, Vector3(0, 19.0, z0 + 5.0), Palette.METAL)
	_b(h, Vector3(1.8, 1.0, 0.06), Vector3(0.9, 20.4, z0 + 5.0), Color(0.85, 0.15, 0.2))
	# Douves et pont
	_b(h, Vector3(24.0, 0.05, 3.5), Vector3(0, 0.04, z0 - 3.0), Color(0.2, 0.5, 0.75), 0.25)
	_b(h, Vector3(2.8, 0.18, 4.4), Vector3(0, 0.15, z0 - 2.8), Palette.BOIS)
	for s: float in [-1.0, 1.0]:
		_b(h, Vector3(0.1, 0.6, 4.4), Vector3(s * 1.3, 0.55, z0 - 2.8), Palette.BOIS.darkened(0.2))
	_arbre(h, -10.0, 22.0, 1.2)
	_arbre(h, 10.0, 22.0, 1.2)


static func _palace(h: Node3D) -> void:
	var z0 := 14.0
	var anim := h.is_inside_tree()
	# Niveaux blancs empilés, baies vitrées, colonnes et toits dorés
	_solide(h, Vector3(22.0, 4.2, 10.0), Vector3(0, 2.1, z0 + 5.0), Color(0.97, 0.97, 0.95))
	Construction.vitre(h, Vector3(14.0, 3.4, 0.08), Vector3(0, 2.1, z0 - 0.03), true)
	for i in 7:
		_b(h, Vector3(0.12, 3.4, 0.12), Vector3(-7.0 + i * 2.333, 2.1, z0 - 0.08), BLANC)
	for i in 8:
		Construction.cylindre(h, 0.25, 4.2, Vector3(-9.45 + i * 2.7, 2.1, z0 - 1.6), OR)
	_b(h, Vector3(23.0, 0.3, 12.0), Vector3(0, 4.35, z0 + 4.4), BLANC)
	_b(h, Vector3(23.2, 0.12, 12.2), Vector3(0, 4.15, z0 + 4.4), OR)
	_b(h, Vector3(22.0, 0.06, 0.06), Vector3(0, 4.0, z0 - 1.6), Color(1.0, 0.9, 0.6), 2.0)
	_solide(h, Vector3(15.0, 3.6, 7.5), Vector3(0, 6.35, z0 + 5.5), Color(0.97, 0.97, 0.95))
	Construction.vitre(h, Vector3(10.0, 2.6, 0.08), Vector3(0, 6.35, z0 + 1.72), true)
	Construction.vitre(h, Vector3(22.0, 0.9, 0.08), Vector3(0, 5.0, z0 - 1.3))
	_b(h, Vector3(16.0, 0.3, 8.5), Vector3(0, 8.3, z0 + 5.5), BLANC)
	_b(h, Vector3(16.2, 0.12, 8.7), Vector3(0, 8.12, z0 + 5.5), OR)
	_solide(h, Vector3(8.0, 3.0, 5.0), Vector3(0, 9.95, z0 + 6.0), Color(0.97, 0.97, 0.95))
	Construction.vitre(h, Vector3(5.5, 2.2, 0.08), Vector3(0, 9.95, z0 + 3.47), true)
	_b(h, Vector3(9.0, 0.3, 6.0), Vector3(0, 11.6, z0 + 6.0), BLANC)
	Construction.sphere(h, 2.3, Vector3(0, 12.4, z0 + 6.0), OR)
	# Héliport sur le toit du deuxième niveau
	Construction.cylindre(h, 2.6, 0.08, Vector3(-4.8, 8.5, z0 + 7.5), Color(0.25, 0.27, 0.3))
	Construction.cylindre(h, 2.3, 0.1, Vector3(-4.8, 8.52, z0 + 7.5), Color(0.95, 0.8, 0.2))
	Construction.cylindre(h, 2.15, 0.12, Vector3(-4.8, 8.54, z0 + 7.5), Color(0.25, 0.27, 0.3))
	for x: float in [-5.4, -4.2]:
		_b(h, Vector3(0.22, 0.03, 1.8), Vector3(x, 8.6, z0 + 7.5), BLANC)
	_b(h, Vector3(1.4, 0.03, 0.22), Vector3(-4.8, 8.6, z0 + 7.5), BLANC)
	# Fontaine centrale : bassin, vasque, jets
	Construction.cylindre(h, 4.2, 0.5, Vector3(0, 0.25, 6.0), BLANC)
	Construction.cylindre(h, 3.8, 0.1, Vector3(0, 0.52, 6.0), EAU, -1.0)
	Construction.cylindre(h, 0.4, 2.0, Vector3(0, 1.4, 6.0), BLANC)
	Construction.cylindre(h, 1.6, 0.4, Vector3(0, 2.3, 6.0), BLANC, 0.9)
	var jet := Construction.cylindre(h, 0.14, 2.4, Vector3(0, 3.7, 6.0), Color(0.75, 0.92, 1.0), 0.02)
	for k in 8:
		var a := TAU * k / 8.0
		var petit := Construction.cylindre(h, 0.06, 1.3, Vector3(cos(a) * 3.2, 1.2, 6.0 + sin(a) * 3.2), Color(0.75, 0.92, 1.0), 0.02)
		petit.rotation = Vector3(sin(a) * 0.35, 0.0, -cos(a) * 0.35)
	if anim:
		var tw := jet.create_tween().set_loops()
		tw.tween_property(jet, "scale:y", 0.7, 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(jet, "scale:y", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	# Jardin : allées blanches, massifs, topiaires, statues, palmiers
	_b(h, Vector3(3.0, 0.03, 4.0), Vector3(0, 0.05, 11.5), BLANC)
	for s: float in [-1.0, 1.0]:
		_b(h, Vector3(3.0, 0.03, 12.0), Vector3(s * 8.0, 0.05, 5.0), Color(0.9, 0.88, 0.8))
		_massif(h, Vector3(s * 5.2, 0.0, 10.5), 2.6, Color(0.9, 0.25, 0.4))
		_massif(h, Vector3(s * 8.5, 0.0, 10.5), 2.6, Color(0.98, 0.9, 0.35))
		_massif(h, Vector3(s * 10.5, 0.0, 3.5), 2.4, Color(0.95, 0.95, 0.95))
		_b(h, Vector3(0.8, 1.0, 0.8), Vector3(s * 7.0, 0.5, 3.0), BLANC)
		Construction.sphere(h, 0.45, Vector3(s * 7.0, 1.4, 3.0), OR)
		for z: float in [1.5, 8.0]:
			Construction.sphere(h, 0.6, Vector3(s * 2.2, 0.75, z), Palette.PLANTE.darkened(0.25))
		_palmier(h, s * 11.0, 8.5)
	for i in 6:   # petits lampadaires lumineux le long de l'allée
		Construction.sphere(h, 0.18, Vector3(-1.9 + (i % 2) * 3.8, 0.9, 2.0 + (i / 2) * 3.0), Color(1.0, 0.95, 0.75))
		Construction.cylindre(h, 0.04, 0.9, Vector3(-1.9 + (i % 2) * 3.8, 0.45, 2.0 + (i / 2) * 3.0), Palette.METAL)


# ----- Éléments communs -----

static func _b(h: Node3D, taille: Vector3, pos: Vector3, c: Color, emission: float = 0.0) -> MeshInstance3D:
	return Construction.boite(h, taille, pos, c, emission)


static func _solide(h: Node3D, taille: Vector3, pos: Vector3, c: Color) -> void:
	Construction.boite_solide(h, taille, pos, c)


## Fenêtre posée sur la façade (z = plan du mur), avec cadre et croisillon.
static func _fenetre(h: Node3D, x: float, y: float, z: float, l: float, ht: float, cadre: Color = Color.WHITE) -> void:
	_b(h, Vector3(l + 0.18, ht + 0.18, 0.06), Vector3(x, y, z - 0.015), cadre)
	Construction.vitre(h, Vector3(l, ht, 0.08), Vector3(x, y, z - 0.03), true)
	_b(h, Vector3(0.05, ht, 0.1), Vector3(x, y, z - 0.05), cadre)


## Volets de chaque côté d'une fenêtre.
static func _volets(h: Node3D, x: float, y: float, z: float, l: float, ht: float, c: Color) -> void:
	for s: float in [-1.0, 1.0]:
		_b(h, Vector3(0.4, ht + 0.15, 0.06), Vector3(x + s * (l * 0.5 + 0.3), y, z - 0.03), c)


static func _porte(h: Node3D, x: float, z: float, c: Color, l: float, ht: float) -> void:
	_b(h, Vector3(l + 0.2, ht + 0.1, 0.06), Vector3(x, (ht + 0.1) * 0.5, z - 0.02), Color(0.95, 0.95, 0.92))
	_b(h, Vector3(l, ht, 0.1), Vector3(x, ht * 0.5, z - 0.04), c)
	Construction.sphere(h, 0.05, Vector3(x + l * 0.35, ht * 0.5, z - 0.1), OR)


static func _cheminee(h: Node3D, pos: Vector3, l: float, ht: float, c: Color = BRIQUE) -> void:
	_b(h, Vector3(l, ht, l), pos, c)
	_b(h, Vector3(l + 0.15, 0.12, l + 0.15), pos + Vector3(0, ht * 0.5, 0), c.darkened(0.25))


## Un chemin de dalles du bord de la parcelle (z = 0) jusqu'à z_fin.
static func _chemin(h: Node3D, x: float, z_fin: float, largeur: float, c: Color = Color(0.72, 0.72, 0.7)) -> void:
	_b(h, Vector3(largeur, 0.03, z_fin), Vector3(x, 0.05, z_fin * 0.5), c)


## Clôture basse à claire-voie avec une ouverture au milieu (z = ligne de la clôture, demi_larg = moitié de la largeur).
static func _cloture(h: Node3D, z: float, demi_larg: float, c: Color, ht: float = 0.8, ouverture: float = 1.6) -> void:
	for s: float in [-1.0, 1.0]:
		var longueur := demi_larg - ouverture * 0.5
		_b(h, Vector3(longueur, 0.08, 0.06), Vector3(s * (ouverture * 0.5 + longueur * 0.5), ht * 0.8, z), c)
		_b(h, Vector3(longueur, 0.08, 0.06), Vector3(s * (ouverture * 0.5 + longueur * 0.5), ht * 0.35, z), c)
		var n := int(longueur / 1.4)
		for i in n + 1:
			_b(h, Vector3(0.1, ht, 0.1), Vector3(s * (ouverture * 0.5 + i * 1.4), ht * 0.5, z), c)


static func _arbre(h: Node3D, x: float, z: float, echelle: float = 1.0) -> void:
	Construction.cylindre(h, 0.2 * echelle, 2.6 * echelle, Vector3(x, 1.3 * echelle, z), Color(0.4, 0.28, 0.16), 0.14 * echelle)
	Construction.sphere(h, 1.5 * echelle, Vector3(x, 3.3 * echelle, z), Palette.PLANTE)
	Construction.sphere(h, 1.0 * echelle, Vector3(x + 0.6 * echelle, 4.0 * echelle, z + 0.3 * echelle), Palette.PLANTE.lightened(0.12))


static func _palmier(h: Node3D, x: float, z: float) -> void:
	Construction.cylindre(h, 0.2, 4.2, Vector3(x, 2.1, z), Color(0.6, 0.45, 0.3), 0.13)
	for k in 6:
		var a := TAU * k / 6.0
		var feuille := _b(h, Vector3(0.25, 0.06, 2.0), Vector3(x + cos(a) * 0.9, 4.3, z + sin(a) * 0.9), Color(0.25, 0.62, 0.3))
		feuille.rotation = Vector3(0.35, -a + PI * 0.5, 0.0)


## Un massif de fleurs : une bordure de terre et quelques boules colorées sur un lit vert.
static func _massif(h: Node3D, pos: Vector3, largeur: float, c: Color) -> void:
	_b(h, Vector3(largeur, 0.25, 0.7), pos + Vector3(0, 0.12, 0), Palette.PLANTE.darkened(0.2))
	var n := maxi(int(largeur / 0.5), 2)
	for i in n:
		Construction.sphere(h, 0.16, pos + Vector3(-largeur * 0.5 + (i + 0.5) * largeur / n, 0.35, 0.0), c)


## Toit à deux pentes (prisme). « crete_z » : le faîtage suit z (pignon vers la façade) au lieu de x.
static func _prisme(h: Node3D, pos: Vector3, lx: float, lz: float, haut: float, c: Color, crete_z: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh_prisme(lz if crete_z else lx, lx if crete_z else lz, haut)
	mi.material_override = Construction.materiau(c)
	mi.position = pos
	if crete_z:
		mi.rotation.y = PI * 0.5
	h.add_child(mi)
	return mi


## Toit à quatre pentes (pyramide à base rectangulaire).
static func _pyramide(h: Node3D, pos: Vector3, lx: float, lz: float, haut: float, c: Color) -> void:
	var support := Node3D.new()
	support.position = pos
	support.scale = Vector3(1.0, 1.0, lz / lx)
	h.add_child(support)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = lx / sqrt(2.0)
	cm.height = haut
	cm.radial_segments = 4
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = Construction.materiau(c)
	mi.position = Vector3(0, haut * 0.5, 0)
	mi.rotation.y = PI * 0.25
	support.add_child(mi)


static func _mesh_prisme(l: float, p: float, haut: float) -> ArrayMesh:
	var cle := "prisme%s" % Vector3(l, p, haut)
	if _maillages.has(cle):
		return _maillages[cle]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := l * 0.5
	var z := p * 0.5
	var a := Vector3(-x, 0, -z)
	var b := Vector3(-x, 0, z)
	var c := Vector3(-x, haut, 0)
	var d := Vector3(x, 0, -z)
	var e := Vector3(x, 0, z)
	var f := Vector3(x, haut, 0)
	var n_av := Vector3(0, z, -haut).normalized()
	var n_ar := Vector3(0, z, haut).normalized()
	_tri(st, a, d, f, n_av)
	_tri(st, a, f, c, n_av)
	_tri(st, b, c, f, n_ar)
	_tri(st, b, f, e, n_ar)
	_tri(st, a, c, b, Vector3.LEFT)
	_tri(st, d, e, f, Vector3.RIGHT)
	# Dessous du toit (sinon on voit à travers le débord quand on passe devant la maison).
	_tri(st, a, d, e, Vector3.DOWN)
	_tri(st, a, e, b, Vector3.DOWN)
	var m := st.commit()
	_maillages[cle] = m
	return m


## Un triangle dont les sommets sont rangés dans le sens horaire vu de l'extérieur (face avant pour Godot).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normale: Vector3) -> void:
	if (b - a).cross(c - a).dot(normale) > 0.0:
		var t := b
		b = c
		c = t
	for p: Vector3 in [a, b, c]:
		st.set_normal(normale)
		st.add_vertex(p)
