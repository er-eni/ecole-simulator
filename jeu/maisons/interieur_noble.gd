class_name InterieurNoble
extends RefCounted
## Intérieur du manoir, du château et du palace, étage par étage : un hall central (entrée, puis galeries), trois pièces
## derrière lui, séparées par de vraies cloisons à portes, et de chaque côté un couloir qui porte l'escalier. Les murs
## extérieurs, les dalles et les escaliers viennent d'InterieurMaison ; ici, les cloisons, les meubles et le décor.
## Repère : centre de la maison à l'origine, la porte d'entrée sur le mur z = -d/2, x le long de la façade.
##   rez-de-chaussée : salon · salle à manger · cuisine      1er : chambre · salle de bain · chambre
##   2e : bureau · chambre principale · bibliothèque (et billard au palace)

const NOBLES: Array[String] = ["manoir", "chateau", "palace"]
## Largeur du couloir d'escalier de chaque côté, profondeur du hall, largeur et hauteur d'une porte.
const COULOIR := 3.2
const HALL := 5.0
const PORTE_L := 2.2
const PORTE_H := 2.4
const EPAISSEUR := 0.2
const OR := Color(0.88, 0.7, 0.25)

static var _s: Dictionary = {}
static var _id: String = "manoir"


static func est_noble(id: String) -> bool:
	return NOBLES.has(id)


## Règle le style utilisé par les utilitaires ci-dessous (InterieurStandard les réutilise).
static func regler(style: Dictionary, id: String) -> void:
	_s = style
	_id = id


## Cloisons, meubles et décor d'un niveau k (y = hauteur du plancher). « fixe » : tout ce qui se voit de loin (cloisons) ;
## « meubles » : ce qui n'apparaît que de près.
static func niveau(fixe: Node3D, meubles: Node3D, id: String, style: Dictionary, w: float, d: float, y: float, k: int, n: int) -> void:
	_s = style
	_id = id
	var cx := w * 0.5 - COULOIR
	var zc := -d * 0.5 + HALL
	var fond := d * 0.5
	var bords: Array[float] = [-cx, -cx / 3.0, cx / 3.0, cx]
	# Cloisons : le mur du hall, deux séparations et deux murs de couloir.
	var portes: Array[float] = []
	for i in 3:
		portes.append((bords[i] + bords[i + 1]) * 0.5 - bords[0])
	cloison(fixe, Vector2(-cx, zc), Vector2(cx, zc), y, portes)
	var milieu: Array[float] = [(fond - zc) * 0.5]
	cloison(fixe, Vector2(bords[1], zc), Vector2(bords[1], fond), y, milieu)
	cloison(fixe, Vector2(bords[2], zc), Vector2(bords[2], fond), y, milieu)
	cloison(fixe, Vector2(-cx, zc), Vector2(-cx, fond), y, [])
	cloison(fixe, Vector2(cx, zc), Vector2(cx, fond), y, [])
	var pieces: Array[Rect2] = []
	for i in 3:
		pieces.append(Rect2(bords[i] + 0.1, zc + 0.1, bords[i + 1] - bords[i] - 0.2, fond - zc - 0.1))
	var hall := Rect2(-cx, -d * 0.5, cx * 2.0, HALL)
	match k:
		0:
			_hall_entree(meubles, hall, y, w)
			_salon(meubles, pieces[0], y)
			salle_a_manger(meubles, pieces[1], y)
			_cuisine(meubles, pieces[2], y)
		1:
			_galerie(meubles, hall, y, 1)
			_chambre(meubles, pieces[0], y, false)
			_salle_de_bain(meubles, pieces[1], y)
			_chambre(meubles, pieces[2], y, true)
		_:
			_galerie(meubles, hall, y, 2)
			bureau(meubles, pieces[0], y)
			_chambre(meubles, pieces[1], y, true)
			_bibliotheque(meubles, pieces[2], y, InterieurMaison.acces_toit(id))
	_couloirs(meubles, w, d, y, k, n)
	_decor(meubles, fixe, w, d, y, k, hall, pieces, cx, zc)


# ----- Cloisons -----

## Une cloison pleine hauteur de a à b (alignée sur un axe), percée de portes centrées à ces distances de a.
static func cloison(parent: Node3D, a: Vector2, b: Vector2, y: float, portes: Array[float]) -> void:
	var sur_z := absf(a.x - b.x) < 0.01   # le mur court le long de z
	var longueur := (b.y - a.y) if sur_z else (b.x - a.x)
	var curseur := 0.0
	var tranches: Array[Vector2] = []
	for p: float in portes:
		if p - PORTE_L * 0.5 > curseur + 0.02:
			tranches.append(Vector2(curseur, p - PORTE_L * 0.5))
		curseur = p + PORTE_L * 0.5
	if longueur > curseur + 0.02:
		tranches.append(Vector2(curseur, longueur))
	var mur: Color = _s["mur"]
	for t: Vector2 in tranches:
		_morceau(parent, a, sur_z, t.x, t.y, y, 0.0, InterieurMaison.HAUTEUR, mur)
	for p: float in portes:
		_morceau(parent, a, sur_z, p - PORTE_L * 0.5, p + PORTE_L * 0.5, y, PORTE_H, InterieurMaison.HAUTEUR - PORTE_H, mur)
		for s: float in [-1.0, 1.0]:   # chambranle
			var t := p + s * (PORTE_L * 0.5 + 0.05)
			var c := _point(a, sur_z, t)
			Construction.boite(parent, Vector3(0.12, PORTE_H, 0.28) if not sur_z else Vector3(0.28, PORTE_H, 0.12), Vector3(c.x, y + PORTE_H * 0.5, c.y), Palette.BOIS)
		var c := _point(a, sur_z, p)
		Construction.boite(parent, Vector3(PORTE_L + 0.3, 0.12, 0.28) if not sur_z else Vector3(0.28, 0.12, PORTE_L + 0.3), Vector3(c.x, y + PORTE_H, c.y), Palette.BOIS)


static func _point(a: Vector2, sur_z: bool, t: float) -> Vector2:
	return Vector2(a.x, a.y + t) if sur_z else Vector2(a.x + t, a.y)


## Un morceau de cloison de t1 à t2, du bas (« bas ») sur « haut » de hauteur.
static func _morceau(parent: Node3D, a: Vector2, sur_z: bool, t1: float, t2: float, y: float, bas: float, haut: float, c: Color) -> void:
	var milieu := _point(a, sur_z, (t1 + t2) * 0.5)
	var l := t2 - t1
	var taille := Vector3(EPAISSEUR, haut, l) if sur_z else Vector3(l, haut, EPAISSEUR)
	Construction.boite_solide(parent, taille, Vector3(milieu.x, y + bas + haut * 0.5, milieu.y), c)
	var plinthe: Color = _s["plinthe"]
	if bas == 0.0:
		var ts := Vector3(EPAISSEUR + 0.06, 0.14, l) if sur_z else Vector3(l, 0.14, EPAISSEUR + 0.06)
		Construction.boite(parent, ts, Vector3(milieu.x, y + 0.07, milieu.y), plinthe)


# ----- Petits utilitaires de placement -----

static func meuble(parent: Node3D, nom: String, x: float, y: float, z: float, rot: float, echelle: float = 2.4) -> void:
	Modeles.meuble(parent, nom, Vector3(x, y, z), rot, echelle)


static func bloc(parent: Node3D, taille: Vector3, x: float, y: float, z: float) -> void:
	Construction.collision_boite(parent, taille, Vector3(x, y + taille.y * 0.5, z))


static func _table(parent: Node3D, l: float, p: float, x: float, y: float, z: float, c: Color) -> void:
	Construction.boite(parent, Vector3(l, 0.1, p), Vector3(x, y + 0.78, z), c)
	for dx: float in [-1.0, 1.0]:
		for dz: float in [-1.0, 1.0]:
			Construction.boite(parent, Vector3(0.12, 0.74, 0.12), Vector3(x + dx * (l * 0.5 - 0.2), y + 0.37, z + dz * (p * 0.5 - 0.2)), Palette.BOIS)
	bloc(parent, Vector3(l, 0.85, p), x, y, z)


static func tableau(parent: Node3D, x: float, y: float, z: float, sens: float, l: float, h: float, couleur: Color) -> void:
	## Cadre doré et toile : « sens » = +1 (mur qui regarde +z) ou -1 (mur qui regarde -z), le long de x.
	Construction.boite(parent, Vector3(l + 0.16, h + 0.16, 0.05), Vector3(x, y, z), OR)
	Construction.boite(parent, Vector3(l, h, 0.06), Vector3(x, y, z + sens * 0.01), couleur)


static func lustre(parent: Node3D, x: float, y: float, z: float, rayon: float) -> void:
	Construction.boite(parent, Vector3(0.04, 0.5, 0.04), Vector3(x, y + 0.4, z), OR)
	for i in 8:
		var a := TAU * i / 8.0
		Construction.boite(parent, Vector3(0.12, 0.12, 0.12), Vector3(x + cos(a) * rayon, y + 0.08, z + sin(a) * rayon), Color(1.0, 0.9, 0.6), 1.5)
	Construction.boite(parent, Vector3(rayon * 2.0, 0.05, 0.05), Vector3(x, y, z), OR)
	Construction.boite(parent, Vector3(0.05, 0.05, rayon * 2.0), Vector3(x, y, z), OR)


# ----- Hall et galeries -----

static func _hall_entree(p: Node3D, hall: Rect2, y: float, w: float) -> void:
	var cx := hall.get_center().x
	var cz := hall.get_center().y
	var noble: int = _s["niveau"]
	# Tapis d'honneur de la porte à la cloison, banquettes et plantes.
	Construction.boite(p, Vector3(2.6, 0.03, HALL - 0.6), Vector3(cx, y + 0.03, hall.position.y + (HALL - 0.6) * 0.5 + 0.3), Color(0.6, 0.1, 0.15) if noble >= 4 else _s["accent"])
	for s: float in [-1.0, 1.0]:
		meuble(p, "bench", cx + s * 4.2, y, cz + 0.6, 0.0, 2.4)
		bloc(p, Vector3(1.8, 0.6, 0.7), cx + s * 4.2, y, cz + 0.6)
		meuble(p, "pottedPlant", cx + s * 6.2, y, hall.position.y + 0.8, 0.0, 2.6)
		meuble(p, "coatRackStanding", cx + s * 1.9, y, hall.position.y + 0.55, 0.0, 2.4)
		_statue(p, cx + s * 3.0, y, hall.end.y - 0.8, noble)
	if noble >= 4:   # colonnes de marbre devant la cloison
		for s: float in [-1.0, 1.0]:
			Construction.boite_solide(p, Vector3(0.6, InterieurMaison.HAUTEUR, 0.6), Vector3(cx + s * 7.0, y + InterieurMaison.HAUTEUR * 0.5, cz), Color(0.93, 0.91, 0.87))


static func _galerie(p: Node3D, hall: Rect2, y: float, etage: int) -> void:
	var cx := hall.get_center().x
	var cz := hall.get_center().y
	# Coin salon face aux fenêtres, plantes et lampadaires.
	Construction.boite(p, Vector3(5.0, 0.03, 3.0), Vector3(cx, y + 0.03, cz), _s["accent"])
	meuble(p, "loungeSofa", cx, y, cz + 1.2, 180.0)
	bloc(p, Vector3(2.4, 0.9, 1.0), cx, y, cz + 1.2)
	meuble(p, "tableCoffee", cx, y, cz - 0.1, 0.0, 2.2)
	for s: float in [-1.0, 1.0]:
		meuble(p, "loungeChair", cx + s * 2.2, y, cz - 0.3, -90.0 * s)
		bloc(p, Vector3(1.0, 0.9, 1.0), cx + s * 2.2, y, cz - 0.3)
		meuble(p, "pottedPlant", cx + s * 6.4, y, hall.position.y + 0.8, 0.0, 2.6)
		meuble(p, "lampSquareFloor", cx + s * 3.9, y, cz + 1.4, 0.0, 2.4)
	if etage == 2:
		meuble(p, "bookcaseOpen", cx - 7.4, y, cz + 0.8, 90.0)
		bloc(p, Vector3(0.6, 2.2, 2.0), cx - 7.4, y, cz + 0.8)
		meuble(p, "bookcaseOpen", cx + 7.4, y, cz + 0.8, -90.0)
		bloc(p, Vector3(0.6, 2.2, 2.0), cx + 7.4, y, cz + 0.8)


static func _statue(p: Node3D, x: float, y: float, z: float, niveau: int) -> void:
	if niveau >= 5:   # palace : statue de marbre sur socle
		Construction.boite_solide(p, Vector3(0.7, 0.9, 0.7), Vector3(x, y + 0.45, z), Color(0.9, 0.9, 0.88))
		var corps := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.28
		cap.height = 1.5
		corps.mesh = cap
		corps.position = Vector3(x, y + 1.65, z)
		corps.material_override = Construction.materiau(Color(0.95, 0.95, 0.92), 0.85, 0.0)
		p.add_child(corps)
	else:   # armure : plastron, casque et lance
		var acier := Color(0.58, 0.6, 0.64)
		Construction.boite_solide(p, Vector3(0.6, 0.3, 0.6), Vector3(x, y + 0.15, z), Palette.BOIS)
		Construction.boite(p, Vector3(0.5, 0.8, 0.3), Vector3(x, y + 0.7, z), acier)
		Construction.boite(p, Vector3(0.12, 0.6, 0.12), Vector3(x - 0.34, y + 0.65, z), acier)
		Construction.boite(p, Vector3(0.12, 0.6, 0.12), Vector3(x + 0.34, y + 0.65, z), acier)
		Construction.sphere(p, 0.2, Vector3(x, y + 1.3, z), acier)
		Construction.cylindre(p, 0.025, 2.0, Vector3(x + 0.5, y + 1.0, z), Palette.BOIS)


# ----- Pièces -----

static func _salon(p: Node3D, r: Rect2, y: float) -> void:
	var cx := r.get_center().x
	var fond := r.end.y - 0.55
	Construction.boite(p, Vector3(4.2, 0.03, 3.6), Vector3(cx, y + 0.03, r.position.y + 3.4), _s["accent"].darkened(0.2))
	meuble(p, "cabinetTelevision", cx, y, fond, 180.0, 2.4)
	meuble(p, str(_s["tele"]), cx, y + 0.8, fond, 180.0, 2.4)
	bloc(p, Vector3(2.2, 1.0, 0.7), cx, y, fond)
	meuble(p, str(_s["canape"]), cx, y, r.position.y + 3.0, 0.0, 2.4)
	bloc(p, Vector3(2.4, 0.9, 1.0), cx, y, r.position.y + 3.0)
	meuble(p, "tableCoffee", cx, y, r.position.y + 4.3, 0.0, 2.2)
	meuble(p, "loungeChair", r.end.x - 0.8, y, r.position.y + 3.9, -90.0)
	bloc(p, Vector3(1.0, 0.9, 1.0), r.end.x - 0.8, y, r.position.y + 3.9)
	meuble(p, "lampRoundFloor", r.position.x + 0.6, y, fond, 0.0, 2.4)
	# Cheminée sur le mur de gauche.
	var gauche := r.position.x + 0.1
	Construction.boite_solide(p, Vector3(0.5, 1.2, 2.2), Vector3(gauche + 0.25, y + 0.6, r.position.y + 4.2), Color(0.45, 0.43, 0.42))
	Construction.boite(p, Vector3(0.1, 0.6, 1.2), Vector3(gauche + 0.55, y + 0.45, r.position.y + 4.2), Color(1.0, 0.55, 0.15), 1.5)
	Construction.boite(p, Vector3(0.6, 0.12, 2.5), Vector3(gauche + 0.3, y + 1.26, r.position.y + 4.2), Palette.BOIS)
	tableau(p, gauche + 0.1, y + 2.0, r.position.y + 4.2, 1.0, 0.1, 0.9, _s["accent"])


static func salle_a_manger(p: Node3D, r: Rect2, y: float) -> void:
	var cx := r.get_center().x
	var cz := r.position.y + (r.size.y) * 0.5
	var long := minf(r.size.x - 1.6, 4.4)
	_table(p, long, 1.4, cx, y, cz, Palette.BOIS)
	var nb := int(long / 1.1)
	for i in nb:
		var x := cx - long * 0.5 + 0.55 + i * (long - 1.1) / maxf(nb - 1, 1)
		meuble(p, "chair", x, y, cz - 1.0, 0.0, 2.2)
		meuble(p, "chair", x, y, cz + 1.0, 180.0, 2.2)
	for s: float in [-1.0, 1.0]:
		meuble(p, "chair", cx + s * (long * 0.5 + 0.5), y, cz, 90.0 * s, 2.2)
	meuble(p, "bookcaseClosedWide", cx, y, r.end.y - 0.45, 180.0, 2.4)
	bloc(p, Vector3(2.4, 1.9, 0.7), cx, y, r.end.y - 0.45)
	meuble(p, "pottedPlant", r.position.x + 0.6, y, r.end.y - 0.6, 0.0, 2.6)
	meuble(p, "pottedPlant", r.end.x - 0.6, y, r.end.y - 0.6, 0.0, 2.6)
	lustre(p, cx, y + InterieurMaison.HAUTEUR - 0.6, cz, 0.45)


static func _cuisine(p: Node3D, r: Rect2, y: float) -> void:
	var cx := r.get_center().x
	var fond := r.end.y - 0.5
	meuble(p, "kitchenFridgeLarge", r.end.x - 0.7, y, fond, 180.0)
	meuble(p, "kitchenStove", cx + 0.6, y, fond, 180.0)
	meuble(p, "kitchenCabinet", cx - 0.6, y, fond, 180.0)
	meuble(p, "kitchenCabinet", cx - 1.8, y, fond, 180.0)
	bloc(p, Vector3(r.size.x - 0.4, 1.0, 0.8), cx, y, fond)
	meuble(p, "kitchenBar", cx, y, r.position.y + 3.6, 0.0)
	bloc(p, Vector3(2.4, 1.0, 0.9), cx, y, r.position.y + 3.6)
	meuble(p, "chair", cx - 0.7, y, r.position.y + 2.6, 0.0, 2.2)
	meuble(p, "chair", cx + 0.7, y, r.position.y + 2.6, 0.0, 2.2)
	meuble(p, "trashcan", r.position.x + 0.5, y, fond, 0.0, 2.4)


static func _chambre(p: Node3D, r: Rect2, y: float, grande: bool) -> void:
	var cx := r.get_center().x
	var fond := r.end.y - 1.3
	Construction.boite(p, Vector3(3.4, 0.03, 3.0), Vector3(cx, y + 0.03, fond - 2.2), _s["accent"].darkened(0.1))
	meuble(p, "bedDouble", cx, y, fond, 180.0)
	bloc(p, Vector3(2.4, 0.8, 2.6), cx, y, fond)
	for s: float in [-1.0, 1.0]:
		meuble(p, "cabinetBedDrawerTable", cx + s * 1.9, y, r.end.y - 0.5, 180.0)
	meuble(p, "bench", cx, y, fond - 1.9, 0.0, 2.4)
	meuble(p, "bookcaseClosedDoors", r.position.x + 0.5, y, fond - 1.6, 90.0)
	bloc(p, Vector3(0.6, 2.0, 1.4), r.position.x + 0.5, y, fond - 1.6)
	meuble(p, "lampSquareFloor", r.end.x - 0.6, y, fond - 1.2, 0.0, 2.4)
	if grande:
		meuble(p, "deskCorner", r.end.x - 1.0, y, r.position.y + 1.0, -90.0)
		bloc(p, Vector3(1.6, 0.9, 2.4), r.end.x - 1.0, y, r.position.y + 1.0)
		meuble(p, "chairDesk", r.end.x - 2.2, y, r.position.y + 1.0, 90.0, 2.4)


static func _salle_de_bain(p: Node3D, r: Rect2, y: float) -> void:
	var cx := r.get_center().x
	Construction.boite(p, Vector3(r.size.x - 0.3, 0.02, r.size.y - 0.3), Vector3(cx, y + 0.02, r.get_center().y), Color(0.82, 0.9, 0.92))
	meuble(p, "bathtub", cx, y, r.end.y - 0.9, 180.0)
	bloc(p, Vector3(1.8, 0.7, 1.0), cx, y, r.end.y - 0.9)
	meuble(p, "toilet", r.position.x + 0.7, y, r.position.y + 1.0, 90.0)
	for i in 2:
		meuble(p, "bathroomSink", r.end.x - 0.6, y, r.position.y + 1.2 + i * 1.5, -90.0)
	bloc(p, Vector3(0.8, 1.0, 3.2), r.end.x - 0.6, y, r.position.y + 2.0)
	meuble(p, "pottedPlant", r.position.x + 0.6, y, r.end.y - 0.6, 0.0, 2.6)


static func bureau(p: Node3D, r: Rect2, y: float) -> void:
	var cx := r.get_center().x
	var fond := r.end.y - 0.9
	meuble(p, "deskCorner", cx, y, fond, 180.0)
	bloc(p, Vector3(2.4, 0.9, 1.6), cx, y, fond)
	meuble(p, "computerScreen", cx, y + 0.78, fond + 0.1, 180.0)
	meuble(p, "chairModernCushion", cx, y, fond - 1.3, 0.0)
	meuble(p, "bookcaseOpen", r.position.x + 0.45, y, r.position.y + 2.6, 90.0)
	bloc(p, Vector3(0.6, 2.2, 2.0), r.position.x + 0.45, y, r.position.y + 2.6)
	meuble(p, "bookcaseOpen", r.end.x - 0.45, y, r.position.y + 2.6, -90.0)
	bloc(p, Vector3(0.6, 2.2, 2.0), r.end.x - 0.45, y, r.position.y + 2.6)
	meuble(p, "loungeDesignChair", cx, y, r.position.y + 1.7, 180.0)
	Construction.boite(p, Vector3(3.0, 0.03, 2.6), Vector3(cx, y + 0.03, fond - 1.2), _s["accent"].darkened(0.2))


static func _bibliotheque(p: Node3D, r: Rect2, y: float, billard: bool) -> void:
	var cx := r.get_center().x
	if billard:   # le palace : une salle de billard
		var tapis := Color(0.1, 0.45, 0.25)
		_table(p, 2.8, 1.5, cx, y, r.get_center().y, Palette.BOIS)
		Construction.boite(p, Vector3(2.5, 0.04, 1.2), Vector3(cx, y + 0.85, r.get_center().y), tapis)
		for dx: float in [-1.4, 1.4]:
			Construction.boite(p, Vector3(0.12, 0.14, 1.5), Vector3(cx + dx, y + 0.86, r.get_center().y), Palette.BOIS)
		for dz: float in [-0.75, 0.75]:
			Construction.boite(p, Vector3(2.8, 0.14, 0.12), Vector3(cx, y + 0.86, r.get_center().y + dz), Palette.BOIS)
		meuble(p, "bookcaseOpen", cx - 1.2, y, r.end.y - 0.45, 180.0)
		meuble(p, "bookcaseOpen", cx + 1.2, y, r.end.y - 0.45, 180.0)
		bloc(p, Vector3(r.size.x - 1.0, 2.2, 0.7), cx, y, r.end.y - 0.45)
		meuble(p, "loungeChair", r.position.x + 0.8, y, r.position.y + 1.2, 90.0)
	else:
		for i in 3:
			var x := cx - 2.0 + i * 2.0
			meuble(p, "bookcaseOpen", x, y, r.end.y - 0.45, 180.0)
		bloc(p, Vector3(r.size.x - 0.6, 2.2, 0.7), cx, y, r.end.y - 0.45)
		for s: float in [-1.0, 1.0]:
			meuble(p, "loungeChair", cx + s * 1.5, y, r.get_center().y, -90.0 * s)
			bloc(p, Vector3(1.0, 0.9, 1.0), cx + s * 1.5, y, r.get_center().y)
		meuble(p, "tableCoffee", cx, y, r.get_center().y, 0.0, 2.2)
		meuble(p, "rugRounded", cx, y + 0.02, r.get_center().y, 0.0, 3.4)
	meuble(p, "lampRoundFloor", r.end.x - 0.5, y, r.end.y - 0.5, 0.0, 2.4)


## Les couloirs d'escalier : quelques plantes et bancs ; aux étages, les volées elles-mêmes prennent la place.
static func _couloirs(p: Node3D, w: float, d: float, y: float, k: int, n: int) -> void:
	for s: float in [-1.0, 1.0]:
		var x := s * (w * 0.5 - 0.7)
		var a_escalier := (k % 2 == 0) if s < 0.0 else (k % 2 == 1)   # volée vers le haut de ce côté (étage k)
		var a_arrivee := (k > 0 and (k - 1) % 2 == 0) if s < 0.0 else (k > 0 and (k - 1) % 2 == 1)
		var libre := not (a_escalier and k < n) and not a_arrivee
		if libre:   # côté sans escalier : un banc contre le mur du fond
			meuble(p, "bench", x - s * 0.1, y, d * 0.5 - 2.2, 0.0, 2.4)
		meuble(p, "pottedPlant", x, y, d * 0.5 - 0.5, 0.0, 2.6)


# ----- Décor -----

static func _decor(meubles: Node3D, fixe: Node3D, w: float, d: float, y: float, k: int, hall: Rect2, pieces: Array[Rect2], cx: float, zc: float) -> void:
	var niveau: int = _s["niveau"]
	var accent: Color = _s["accent"]
	var fond := d * 0.5 - 0.13
	var h := InterieurMaison.HAUTEUR
	if _s["poutres"]:
		for z in range(int(-d * 0.5 + 1.5), int(d * 0.5), 3):
			Construction.boite(meubles, Vector3(w - 0.3, 0.22, 0.26), Vector3(0, y + h - 0.11, float(z)), Palette.BOIS)
	# Moulure haute et lambris sur le mur du fond.
	Construction.boite(meubles, Vector3(w - 0.3, 0.14, 0.08), Vector3(0, y + h - 0.07, fond - 0.04), _s["plinthe"])
	Construction.boite(meubles, Vector3(w - 0.3, 0.12, 0.05), Vector3(0, y + 1.0, fond - 0.03), _s["plinthe"])
	if niveau >= 5:
		Construction.boite(meubles, Vector3(w - 0.3, 0.2, 0.1), Vector3(0, y + h - 0.3, fond - 0.05), OR)   # frise dorée
	# Tableaux (ou bannières au château) sur le mur du hall, entre les portes.
	var face := zc - 0.13
	for i in 4:
		var positions: Array[float] = [-cx * 0.84, -cx * 0.34, cx * 0.34, cx * 0.84]
		var px: float = positions[i]
		if _id == "chateau":
			Construction.boite(meubles, Vector3(0.9, 1.9, 0.04), Vector3(px, y + 1.9, face), accent)
			Construction.boite(meubles, Vector3(0.14, 0.14, 0.06), Vector3(px, y + 1.9, face - 0.02), OR)
		else:
			var toiles: Array[Color] = [Color(0.32, 0.46, 0.62), Color(0.58, 0.36, 0.3), Color(0.36, 0.52, 0.38), Color(0.62, 0.56, 0.4)]
			tableau(meubles, px, y + 1.9, face, -1.0, 0.9, 0.7, toiles[i])
	# Plafonniers : un par pièce, et un lustre dans le hall (et les grandes pièces du château et du palace).
	for r: Rect2 in pieces:
		meuble(meubles, "lampSquareCeiling", r.get_center().x, y + h - 0.05, r.get_center().y, 0.0, 2.4)
	lustre(meubles, 0.0, y + h - 0.7, hall.get_center().y, 0.5)
	if niveau >= 4 and k == 0:
		for s: float in [-1.0, 1.0]:
			lustre(meubles, s * cx * 0.5, y + h - 0.7, hall.get_center().y, 0.4)
	# Rideaux sur les fenêtres du fond.
	for x: float in [-w * 0.28, w * 0.28]:
		for dx: float in [-1.15, 1.15]:
			Construction.boite(meubles, Vector3(0.45, 2.2, 0.08), Vector3(x + dx, y + 1.6, fond - 0.06), accent)
