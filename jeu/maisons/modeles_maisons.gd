class_name ModelesMaisons
extends RefCounted
## Les dix maisons du constructeur, de la maisonnette au palace. Tout est construit en coordonnées de la parcelle :
## l'origine est le milieu de la façade (côté route), la façade regarde vers -z, la parcelle s'étend sur x de -12 à 12
## et sur z de 0 à 30. Seuls les volumes principaux sont solides : on peut se promener dans les jardins.

const VERRE := Color(0.42, 0.68, 0.85)
const VERRE_SOMBRE := Color(0.14, 0.22, 0.34)
const BRIQUE := Color(0.62, 0.3, 0.22)
const PIERRE := Color(0.64, 0.62, 0.58)
const ARDOISE := Color(0.25, 0.28, 0.34)
const OR := Color(0.88, 0.72, 0.28)
const BLANC := Color(0.96, 0.96, 0.94)
const GRAVIER := Color(0.82, 0.78, 0.7)
const EAU := Color(0.25, 0.7, 0.92)

## Gabarit de chaque maison : largeur (x), profondeur (z), hauteur du dernier plafond, z de la façade. Le chantier s'en sert
## pour élever des murs de la bonne taille au bon endroit ; ce sont aussi les dimensions de InterieurMaison.PLANS.
const GABARITS: Dictionary = {
	"petite": [9.0, 8.0, 3.55, 8.0],
	"pavillon": [14.0, 9.0, 3.55, 8.0],
	"bretonne": [12.0, 9.0, 7.1, 8.0],
	"etage": [12.0, 9.0, 7.1, 8.0],
	"longere": [18.0, 8.0, 3.55, 8.0],
	"moderne": [16.0, 10.0, 7.1, 8.0],
	"piscine": [16.0, 10.0, 7.1, 8.0],
	"manoir": [26.0, 13.0, 10.65, 8.0],
	"chateau": [24.0, 14.0, 10.65, 8.0],
	"palace": [27.0, 16.0, 10.65, 8.0],
}

static var _maillages: Dictionary = {}


## Construit la maison « id » dans un nœud posé à l'origine de la parcelle ; renvoie ce nœud. C'est un vrai bâtiment :
## porte ouverte, pièces meublées, escaliers et étages praticables (InterieurMaison), plus le toit, le perron et le jardin.
## « interieur » faux : coque seule (maquettes, aperçu du constructeur).
static func construire(parent: Node3D, id: String, interieur: bool = true) -> Node3D:
	var h := Node3D.new()
	h.name = "Maison"
	parent.add_child(h)
	var g: Array = GABARITS[id]
	var w: float = g[0]
	var d: float = g[1]
	var z0: float = g[3]
	var st: Dictionary = InterieurMaison.STYLES[id]
	var n := InterieurMaison.etages(id)
	var coque := Node3D.new()
	coque.name = "Coque"
	coque.position = Vector3(0, 0.06, z0 + d * 0.5)   # au-dessus de la pelouse (0,04 m)
	h.add_child(coque)
	InterieurMaison.construire(coque, id, interieur)
	var haut := (n - 1) * InterieurMaison.NIVEAU + InterieurMaison.HAUTEUR + InterieurMaison.DALLE
	var centre := Vector3(0, haut + 0.06, z0 + d * 0.5)
	var toit: Color = st["toit"]
	match str(st["forme"]):
		"pente":
			_prisme(h, centre, w + 0.8, d + 0.8, minf(w, d) * 0.3, toit, w > d * 1.3)
			_cheminee(h, centre + Vector3(w * 0.25, minf(w, d) * 0.15 + 0.4, 0.0), 0.6, 1.6)
		"plat":
			_b(h, Vector3(w + 0.4, 0.3, d + 0.4), centre + Vector3(0, 0.15, 0), toit)
			_b(h, Vector3(w + 0.5, 0.12, d + 0.5), centre + Vector3(0, 0.34, 0), Color(0.9, 0.9, 0.9))
		"crenele":
			_b(h, Vector3(w + 0.4, 0.3, d + 0.4), centre + Vector3(0, 0.15, 0), toit)
			for i in int(w / 1.6):
				for s: float in [-1.0, 1.0]:
					_b(h, Vector3(0.9, 0.7, 0.4), centre + Vector3(-w * 0.5 + 0.8 + i * 1.6, 0.65, s * (d * 0.5 + 0.1)), toit.lightened(0.1))
			for s: float in [-1.0, 1.0]:   # tours d'angle
				for t: float in [-1.0, 1.0]:
					var p := Vector3(s * (w * 0.5 + 0.2), 0.0, z0 + d * 0.5 + t * (d * 0.5 + 0.2))
					Construction.cylindre(h, 1.6, haut + 2.4, p + Vector3(0, (haut + 2.4) * 0.5, 0), st["ext"])
					var cone := Construction.cylindre(h, 1.8, 2.2, p + Vector3(0, haut + 3.5, 0), Color(0.55, 0.2, 0.2), 0.0)
					cone.name = "ToitTour"
	# Perron et chemin d'entrée, jardin de devant
	var ext: Color = st["ext"]
	_b(h, Vector3(2.8, 0.1, 1.4), Vector3(0, 0.05, z0 - 0.7), Color(0.78, 0.76, 0.72))
	_chemin(h, 0.0, z0 - 1.4, 1.4)
	var demi := DonneesMaisons.LARGEUR * 0.5 - 0.5
	_cloture(h, 1.2, demi, Palette.BOIS_CLAIR if int(st["niveau"]) < 3 else BLANC)
	var grand := 1.0 + 0.12 * float(int(st["niveau"]))   # les arbres grandissent avec le standing
	for s: float in [-1.0, 1.0]:
		_massif(h, Vector3(s * 3.4, 0.0, z0 - 0.9), 2.4, Color(0.95, 0.55, 0.65) if s < 0.0 else Color(0.98, 0.85, 0.3))
		_arbre(h, s * (demi - 3.0), 5.0 + (3.0 if s > 0.0 else 0.0), 0.9 * grand)
		_arbre(h, s * (demi - 1.2), z0 + d + 3.0, 1.0 * grand)
		if int(st["niveau"]) >= 3:   # haies taillées de chaque côté de l'allée
			_b(h, Vector3(1.0, 1.1, z0 - 3.0), Vector3(s * 2.4, 0.55, (z0 - 3.0) * 0.5 + 2.0), Palette.PLANTE.darkened(0.25))
	if id == "piscine":   # bassin dans le jardin du fond
		_b(h, Vector3(9.0, 0.08, 4.0), Vector3(0, 0.06, z0 + d + 3.5), Color(0.8, 0.82, 0.8))
		_b(h, Vector3(8.4, 0.1, 3.4), Vector3(0, 0.09, z0 + d + 3.5), EAU)
	if id == "palace":   # portique à colonnes, escalier d'honneur, dôme, fontaine et portail
		for i in 8:
			Construction.cylindre(h, 0.32, haut * 0.5, Vector3(-8.4 + i * 2.4, haut * 0.25, z0 - 1.6), OR)
		_b(h, Vector3(19.0, 0.4, 2.6), Vector3(0, haut * 0.5 + 0.2, z0 - 1.2), BLANC)
		_b(h, Vector3(19.4, 0.12, 2.8), Vector3(0, haut * 0.5, z0 - 1.2), OR)
		for k in 5:
			_b(h, Vector3(9.0 + k * 0.3, 0.15, 0.6), Vector3(0, 0.08, z0 - 1.9 - k * 0.5), Color(0.9, 0.9, 0.88))
		var dome := Construction.sphere(h, 5.0, centre + Vector3(0, 0.2, 0), Color(0.93, 0.8, 0.35))
		dome.scale = Vector3(1.0, 0.8, 1.0)
		Construction.cylindre(h, 0.15, 3.0, centre + Vector3(0, 5.5, 0), OR)
		_fontaine(h, Vector3(0, 0.0, 3.2), 2.6)
		for s: float in [-1.0, 1.0]:   # portail : deux piliers dorés
			_b(h, Vector3(0.8, 3.0, 0.8), Vector3(s * 2.2, 1.5, 1.2), BLANC)
			Construction.sphere(h, 0.5, Vector3(s * 2.2, 3.3, 1.2), OR)
	if id == "chateau":   # donjon central et pont de pierre
		var pierre: Color = st["ext"]
		Construction.cylindre(h, 3.2, haut + 5.0, centre + Vector3(0, (5.0 - haut) * 0.5, 2.0), pierre)
		Construction.cylindre(h, 3.6, 0.8, centre + Vector3(0, 2.6, 2.0), pierre.darkened(0.15))
		Construction.cylindre(h, 3.4, 3.0, centre + Vector3(0, 4.5, 2.0), Color(0.55, 0.2, 0.2), 0.0)
		Construction.boite(h, Vector3(0.08, 1.6, 0.6), centre + Vector3(0.5, 8.4, 2.0), Color(0.85, 0.15, 0.15))   # oriflamme
		_b(h, Vector3(4.0, 0.2, 3.0), Vector3(0, 0.13, z0 - 2.2), pierre.lightened(0.1))
		for s: float in [-1.0, 1.0]:
			_b(h, Vector3(0.4, 1.0, 3.0), Vector3(s * 1.9, 0.6, z0 - 2.2), pierre)
	if id == "manoir":   # fontaine, perron à colonnes et ailes de lucarnes
		_fontaine(h, Vector3(0, 0.0, 3.4), 1.9)
		for s: float in [-1.0, 1.0]:
			Construction.cylindre(h, 0.28, 3.3, Vector3(s * 2.2, 1.65, z0 - 1.5), BLANC)
		_b(h, Vector3(5.2, 0.3, 2.0), Vector3(0, 3.4, z0 - 1.1), BLANC)
	if id == "manoir" or id == "chateau":
		for s: float in [-1.0, 1.0]:
			Construction.sphere(h, 0.5, Vector3(s * 2.6, 0.9, z0 - 1.2), Palette.PLANTE.darkened(0.2))
	FusionDecor.fusionner(h)
	return h


# ----- Éléments communs -----

## Fontaine : bassin rond, vasque et jet.
static func _fontaine(h: Node3D, pos: Vector3, rayon: float) -> void:
	Construction.cylindre(h, rayon, 0.5, pos + Vector3(0, 0.25, 0), Color(0.86, 0.85, 0.82))
	Construction.cylindre(h, rayon * 0.88, 0.12, pos + Vector3(0, 0.52, 0), EAU)
	Construction.cylindre(h, 0.25, 1.4, pos + Vector3(0, 0.9, 0), Color(0.86, 0.85, 0.82))
	Construction.cylindre(h, rayon * 0.4, 0.2, pos + Vector3(0, 1.5, 0), Color(0.86, 0.85, 0.82))
	Construction.sphere(h, 0.28, pos + Vector3(0, 1.9, 0), EAU)


static func _b(h: Node3D, taille: Vector3, pos: Vector3, c: Color, emission: float = 0.0) -> MeshInstance3D:
	return Construction.boite(h, taille, pos, c, emission)


static func _solide(h: Node3D, taille: Vector3, pos: Vector3, c: Color) -> void:
	Construction.boite_solide(h, taille, pos, c)


## Fenêtre posée sur la façade (z = plan du mur), avec cadre et croisillon.
static func _fenetre(h: Node3D, x: float, y: float, z: float, l: float, ht: float, cadre: Color = Color.WHITE) -> void:
	_b(h, Vector3(l + 0.18, ht + 0.18, 0.06), Vector3(x, y, z - 0.015), cadre)
	_b(h, Vector3(l, ht, 0.08), Vector3(x, y, z - 0.03), VERRE)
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
