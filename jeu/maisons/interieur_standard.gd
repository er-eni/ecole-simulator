class_name InterieurStandard
extends RefCounted
## Intérieur des maisons ordinaires (de la petite maison à la maison avec piscine), niveau par niveau : une pièce de vie
## devant (salon, et coin cuisine ou lecture), derrière elle une rangée de pièces séparées par de vraies cloisons à
## portes. Les murs, les dalles et les escaliers viennent d'InterieurMaison ; ici, les cloisons, les meubles et le décor,
## qui suivent le style du modèle et son niveau de détail (donc son prix).
## Repère : centre de la maison à l'origine, porte d'entrée sur le mur z = -d/2 (au milieu), x le long de la façade.
##   une seule pièce de niveau : séjour + cuisine, chambres, salle de bain
##   deux niveaux : rez-de-chaussée salon, cuisine, repas (spa dans la maison à piscine) ; étage bureau, chambres, bain

const PORTE_INTERIEURE := 1.5   # distance de la porte au coin de la pièce, le long de la cloison
const MARGE_ESCALIER := 0.3

static var _s: Dictionary = {}


## Cloisons, meubles et décor du niveau k (y = hauteur du plancher).
static func niveau(fixe: Node3D, meubles: Node3D, id: String, style: Dictionary, w: float, d: float, y: float, k: int, n: int) -> void:
	_s = style
	InterieurNoble.regler(style, id)
	var strip := InterieurMaison.LARGEUR_ESCALIER + 0.5 + MARGE_ESCALIER
	var gauche := n > 1 and ((k < n - 1 and k % 2 == 0) or (k > 0 and k % 2 == 1))
	var droite := n > 1 and ((k < n - 1 and k % 2 == 1) or (k > 0 and k % 2 == 0))
	var x0 := -w * 0.5 + 0.1 + (strip if gauche else 0.0)
	var x1 := w * 0.5 - 0.1 - (strip if droite else 0.0)
	var profondeur_avant := clampf(d * 0.5, 3.8, 5.0)
	var zc := -d * 0.5 + profondeur_avant
	var fond := d * 0.5
	var types := _pieces(id, k, n, x1 - x0)
	var nb := types.size()
	# Largeurs des pièces du fond : la première un peu plus grande que les autres.
	var largeurs: Array[float] = []
	var total := 0.0
	for i in nb:
		var poids := 1.25 if i == 0 else 1.0
		largeurs.append(poids)
		total += poids
	var bords: Array[float] = [x0]
	for i in nb:
		bords.append(bords[i] + (x1 - x0) * largeurs[i] / total)
	var portes: Array[float] = []
	for i in nb:
		portes.append((bords[i] + bords[i + 1]) * 0.5 - x0)
	InterieurNoble.cloison(fixe, Vector2(x0, zc), Vector2(x1, zc), y, portes)
	for i in range(1, nb):
		var porte: Array[float] = [PORTE_INTERIEURE + InterieurNoble.PORTE_L * 0.5]
		InterieurNoble.cloison(fixe, Vector2(bords[i], zc), Vector2(bords[i], fond), y, porte)
	var pieces: Array[Rect2] = []
	for i in nb:
		var r := Rect2(bords[i] + 0.12, zc + 0.12, bords[i + 1] - bords[i] - 0.24, fond - zc - 0.12)
		pieces.append(r)
		_piece(meubles, types[i], r, y, k)
	var avant := Rect2(x0, -d * 0.5, x1 - x0, profondeur_avant)
	_avant(meubles, avant, y, k, n, w, d, id)
	_decor(meubles, w, d, y, k, avant, pieces, zc)


## Types des pièces du fond selon la maison, l'étage et la largeur libre.
static func _pieces(id: String, k: int, n: int, largeur: float) -> Array[String]:
	var trois := largeur >= 11.0
	var t: Array[String] = []
	if n == 1 or k > 0:
		t.append_array(["chambre", "bain", "chambre"] if trois else ["chambre", "bain"])
	else:
		t.append_array(["cuisine", "repas", "spa" if id == "piscine" else "bureau"] if trois else ["cuisine", "repas"])
	return t


static func _piece(p: Node3D, type: String, r: Rect2, y: float, k: int) -> void:
	match type:
		"chambre":
			_chambre(p, r, y, k)
		"bain":
			_bain(p, r, y)
		"cuisine":
			_cuisine(p, r, y)
		"repas":
			InterieurNoble.salle_a_manger(p, r, y)
		"bureau":
			InterieurNoble.bureau(p, r, y)
		"spa":
			_spa(p, r, y)
	var lampe_x := r.get_center().x
	InterieurNoble.meuble(p, "lampSquareCeiling", lampe_x, y + InterieurMaison.HAUTEUR - 0.05, r.get_center().y, 0.0, 2.4)


static func _chambre(p: Node3D, r: Rect2, y: float, k: int) -> void:
	var cx := r.get_center().x
	var fond := r.end.y - 1.3
	Construction.boite(p, Vector3(minf(3.4, r.size.x - 0.6), 0.03, 2.6), Vector3(cx, y + 0.03, fond - 1.6), _s["accent"].darkened(0.1))
	InterieurNoble.meuble(p, "bedDouble", cx, y, fond, 180.0)
	InterieurNoble.bloc(p, Vector3(2.4, 0.8, 2.6), cx, y, fond)
	if r.size.x >= 4.6:
		for s: float in [-1.0, 1.0]:
			InterieurNoble.meuble(p, "cabinetBedDrawerTable", cx + s * 1.9, y, r.end.y - 0.5, 180.0)
	if r.size.x >= 5.6:
		InterieurNoble.meuble(p, "bookcaseClosedDoors", r.position.x + 0.9, y, r.end.y - 0.45, 180.0)
		InterieurNoble.bloc(p, Vector3(1.4, 2.0, 0.6), r.position.x + 0.9, y, r.end.y - 0.45)
	if r.size.x >= 6.4 and k > 0 or r.size.x >= 7.0:   # grandes chambres : un coin bureau près de la fenêtre
		InterieurNoble.meuble(p, "deskCorner", r.end.x - 1.0, y, r.position.y + 1.2, -90.0)
		InterieurNoble.bloc(p, Vector3(1.6, 0.9, 2.4), r.end.x - 1.0, y, r.position.y + 1.2)
		InterieurNoble.meuble(p, "chairDesk", r.end.x - 2.2, y, r.position.y + 1.2, 90.0, 2.4)
	InterieurNoble.meuble(p, "lampSquareFloor", r.position.x + 0.5, y, r.position.y + 0.5, 0.0, 2.4)


static func _bain(p: Node3D, r: Rect2, y: float) -> void:
	var cx := r.get_center().x
	Construction.boite(p, Vector3(r.size.x - 0.3, 0.02, r.size.y - 0.3), Vector3(cx, y + 0.02, r.get_center().y), Color(0.82, 0.9, 0.92))
	InterieurNoble.meuble(p, "bathtub", cx, y, r.end.y - 0.9, 180.0)
	InterieurNoble.bloc(p, Vector3(minf(1.8, r.size.x - 0.4), 0.7, 1.0), cx, y, r.end.y - 0.9)
	InterieurNoble.meuble(p, "toilet", r.position.x + 0.7, y, r.position.y + 2.0, 90.0)
	if r.size.x >= 3.4:
		InterieurNoble.meuble(p, "bathroomSink", r.end.x - 0.6, y, r.position.y + 2.2, -90.0)
		InterieurNoble.bloc(p, Vector3(0.8, 1.0, 1.0), r.end.x - 0.6, y, r.position.y + 2.2)


static func _cuisine(p: Node3D, r: Rect2, y: float) -> void:
	var cx := r.get_center().x
	var fond := r.end.y - 0.5
	InterieurNoble.meuble(p, "kitchenFridgeLarge", r.end.x - 0.7, y, fond, 180.0)
	InterieurNoble.meuble(p, "kitchenStove", cx + 0.6, y, fond, 180.0)
	InterieurNoble.meuble(p, "kitchenCabinet", cx - 0.6, y, fond, 180.0)
	InterieurNoble.meuble(p, "kitchenCabinet", cx - 1.8, y, fond, 180.0)
	InterieurNoble.bloc(p, Vector3(r.size.x - 0.4, 1.0, 0.8), cx, y, fond)
	InterieurNoble.meuble(p, "trashcan", r.position.x + 0.5, y, r.position.y + 0.6, 0.0, 2.4)
	InterieurNoble.meuble(p, "pottedPlant", r.end.x - 0.5, y, r.position.y + 0.6, 0.0, 2.6)


## Le spa de la maison à piscine : bain à remous, plantes, banc de bois.
static func _spa(p: Node3D, r: Rect2, y: float) -> void:
	var cx := r.get_center().x
	Construction.boite(p, Vector3(r.size.x - 0.3, 0.02, r.size.y - 0.3), Vector3(cx, y + 0.02, r.get_center().y), Color(0.6, 0.82, 0.84))
	InterieurNoble.meuble(p, "bathtub", cx, y, r.end.y - 1.0, 180.0, 3.0)
	InterieurNoble.bloc(p, Vector3(2.4, 0.8, 1.3), cx, y, r.end.y - 1.0)
	InterieurNoble.meuble(p, "bench", r.position.x + 0.8, y, r.position.y + 2.0, 90.0, 2.4)
	for s: float in [-1.0, 1.0]:
		InterieurNoble.meuble(p, "pottedPlant", cx + s * (r.size.x * 0.5 - 0.6), y, r.end.y - 0.6, 0.0, 2.8)


# ----- Pièce de vie, devant -----

static func _avant(p: Node3D, r: Rect2, y: float, k: int, n: int, w: float, d: float, id: String) -> void:
	var zc := r.end.y
	var porte_x := 0.0
	var gauche := Rect2(r.position.x, r.position.y, porte_x - 1.4 - r.position.x, r.size.y)
	var droite := Rect2(porte_x + 1.4, r.position.y, r.end.x - porte_x - 1.4, r.size.y)
	if k == 0:
		_entree(p, y, d, porte_x)
		_salon(p, gauche, y, zc)
		if n == 1:
			_cuisine_ouverte(p, droite, y, d, zc)
		else:
			_coin_lecture(p, droite, y, zc)
	else:
		_bureau_palier(p, gauche, y, zc)
		_salon(p, droite, y, zc)
	var niveau: int = _s["niveau"]
	if niveau >= 2 and k == 0:
		Construction.boite(p, Vector3(2.4, 0.03, 2.6), Vector3(porte_x, y + 0.03, r.position.y + 1.5), _s["accent"].darkened(0.25))   # tapis d'entrée


static func _entree(p: Node3D, y: float, d: float, porte_x: float) -> void:
	InterieurNoble.meuble(p, "coatRackStanding", porte_x + 1.2, y, -d * 0.5 + 0.5, 0.0, 2.4)
	InterieurNoble.meuble(p, "pottedPlant", porte_x - 1.2, y, -d * 0.5 + 0.55, 0.0, 2.6)


## Canapé tourné vers le téléviseur, posé contre la cloison du fond.
static func _salon(p: Node3D, r: Rect2, y: float, zc: float) -> void:
	if r.size.x < 2.2:
		return
	var cx := r.get_center().x
	InterieurNoble.meuble(p, "cabinetTelevision", cx, y, zc - 0.55, 180.0, 2.4)
	InterieurNoble.meuble(p, str(_s["tele"]), cx, y + 0.8, zc - 0.55, 180.0, 2.4)
	InterieurNoble.bloc(p, Vector3(2.2, 1.0, 0.7), cx, y, zc - 0.55)
	InterieurNoble.meuble(p, str(_s["canape"]), cx, y, zc - 2.9, 0.0, 2.4)
	InterieurNoble.bloc(p, Vector3(2.4, 0.9, 1.0), cx, y, zc - 2.9)
	InterieurNoble.meuble(p, "tableCoffee", cx, y, zc - 1.7, 0.0, 2.2)
	Construction.boite(p, Vector3(minf(3.0, r.size.x - 0.2), 0.03, 2.8), Vector3(cx, y + 0.03, zc - 1.9), _s["accent"].darkened(0.2))
	if r.size.x >= 3.6:
		InterieurNoble.meuble(p, "lampRoundFloor", r.position.x + 0.4, y, zc - 0.5, 0.0, 2.4)


static func _cuisine_ouverte(p: Node3D, r: Rect2, y: float, d: float, zc: float) -> void:
	if r.size.x < 2.4:
		return
	var xd := r.end.x - 0.4
	InterieurNoble.meuble(p, "kitchenFridgeSmall", xd, y, -d * 0.5 + 1.2, -90.0, 2.4)
	InterieurNoble.meuble(p, "kitchenStove", xd, y, -d * 0.5 + 2.3, -90.0, 2.4)
	InterieurNoble.meuble(p, "kitchenCabinet", xd, y, -d * 0.5 + 3.4, -90.0, 2.4)
	InterieurNoble.bloc(p, Vector3(0.8, 1.0, 3.4), xd, y, -d * 0.5 + 2.3)
	if r.size.x >= 3.4:
		var tx := r.position.x + 1.1
		InterieurNoble.meuble(p, "tableRound", tx, y, zc - 1.5, 0.0, 2.4)
		InterieurNoble.bloc(p, Vector3(1.4, 0.8, 1.4), tx, y, zc - 1.5)
		for dx: float in [-0.9, 0.9]:
			InterieurNoble.meuble(p, "chair", tx + dx, y, zc - 1.5, 90.0 * signf(dx), 2.2)


static func _coin_lecture(p: Node3D, r: Rect2, y: float, zc: float) -> void:
	if r.size.x < 2.2:
		return
	var x := r.end.x - 0.45
	InterieurNoble.meuble(p, "bookcaseOpen", x, y, zc - 1.6, -90.0)
	InterieurNoble.bloc(p, Vector3(0.6, 2.2, 2.0), x, y, zc - 1.6)
	InterieurNoble.meuble(p, "loungeChair", x - 1.4, y, zc - 1.6, -90.0)
	InterieurNoble.bloc(p, Vector3(1.0, 0.9, 1.0), x - 1.4, y, zc - 1.6)
	InterieurNoble.meuble(p, "lampSquareFloor", x - 1.4, y, zc - 0.6, 0.0, 2.4)


static func _bureau_palier(p: Node3D, r: Rect2, y: float, zc: float) -> void:
	if r.size.x < 2.4:
		return
	var cx := r.get_center().x
	InterieurNoble.meuble(p, "deskCorner", cx, y, zc - 0.9, 180.0)
	InterieurNoble.bloc(p, Vector3(2.4, 0.9, 1.6), cx, y, zc - 0.9)
	InterieurNoble.meuble(p, "computerScreen", cx, y + 0.78, zc - 0.8, 180.0)
	InterieurNoble.meuble(p, "chairModernCushion", cx, y, zc - 2.2, 0.0)
	InterieurNoble.meuble(p, "pottedPlant", r.position.x + 0.5, y, zc - 0.6, 0.0, 2.6)


# ----- Décor selon le niveau du modèle -----

static func _decor(p: Node3D, w: float, d: float, y: float, k: int, avant: Rect2, pieces: Array[Rect2], zc: float) -> void:
	var niveau: int = _s["niveau"]
	var accent: Color = _s["accent"]
	var h := InterieurMaison.HAUTEUR
	var fond := d * 0.5 - 0.13
	if _s["poutres"]:
		for z in range(int(-d * 0.5 + 1.5), int(d * 0.5), 3):
			Construction.boite(p, Vector3(w - 0.3, 0.22, 0.26), Vector3(0, y + h - 0.11, float(z)), Palette.BOIS)
	if niveau >= 1:   # un tableau sur la cloison, au-dessus du salon
		InterieurNoble.tableau(p, avant.get_center().x - 2.0, y + 1.9, zc - 0.13, -1.0, 0.9, 0.7, accent.lightened(0.3))
		InterieurNoble.tableau(p, avant.get_center().x + 2.4, y + 1.9, zc - 0.13, -1.0, 0.7, 0.9, accent.darkened(0.2))
	if niveau >= 2:   # rideaux et plafonnier de la pièce de vie
		for x: float in [-w * 0.28, w * 0.28]:
			for dx: float in [-1.15, 1.15]:
				Construction.boite(p, Vector3(0.45, 2.2, 0.08), Vector3(x + dx, y + 1.6, fond - 0.06), accent)
		InterieurNoble.meuble(p, "lampSquareCeiling", avant.get_center().x, y + h - 0.05, avant.get_center().y, 0.0, 2.4)
	if niveau >= 3:   # moulure haute, lambris, lustre et cheminée
		Construction.boite(p, Vector3(w - 0.3, 0.14, 0.08), Vector3(0, y + h - 0.07, fond - 0.04), _s["plinthe"])
		Construction.boite(p, Vector3(w - 0.3, 0.12, 0.05), Vector3(0, y + 1.0, fond - 0.03), _s["plinthe"])
		InterieurNoble.lustre(p, avant.get_center().x, y + h - 0.7, avant.get_center().y, 0.4)
		if k == 0:
			var gauche := -w * 0.5 + 0.13
			var cz := avant.position.y + 2.4
			Construction.boite_solide(p, Vector3(0.5, 1.2, 2.0), Vector3(gauche + 0.25, y + 0.6, cz), Color(0.45, 0.43, 0.42))
			Construction.boite(p, Vector3(0.1, 0.6, 1.0), Vector3(gauche + 0.55, y + 0.45, cz), Color(1.0, 0.55, 0.15), 1.5)
			Construction.boite(p, Vector3(0.6, 0.12, 2.3), Vector3(gauche + 0.3, y + 1.26, cz), Palette.BOIS)
