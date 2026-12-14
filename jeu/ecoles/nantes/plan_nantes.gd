class_name PlanNantes
extends RefCounted
## Plan des écoles en U : toutes les coordonnées (mètres) du bâtiment et des points clés.
## L'accueil est au fond de la cour, les deux premières salles aux angles (juste derrière le hall tant
## qu'il n'y a pas d'aile), les suivantes dans deux ailes qui descendent vers la route (à l'ouest puis à l'est, en alternance). Le fond du U recule
## à mesure que les ailes s'allongent : la façade côté route ne bouge pas (configurer() avant de
## construire une école).
##
##    Nord
##   +---------+                                 +---------+
##   | Salle 1 |                                 | Salle 2 |
##   +--porte--+---------------------------------+--porte--+
##   |                      Couloir                       |   z = HZ-3 .. HZ
##   +------+--+--------+---------------+-------+---+------+
##   |  3   |  | Bureau |  Hall/accueil | Pause |   |  4   |   z = HZ .. HZ+8
##   +------+  +--------+-----porte-----+-------+   +------+
##   |  5   |  |                                |   |  6   |
##   +------+  |              Cour              |   +------+
##   |  7   |  |                                |   |  8   |
##   +------+porte                              porte+-----+   z = 8
##    Sud : parvis (z 8 .. 12), route (z 14)

## Dimensions d'une salle dans son repère : largeur (x) et profondeur (z), tableau au fond (-z).
const LARGEUR_SALLE := 12.0
const PROFONDEUR_SALLE := 7.0
const LARGEUR_COULOIR := 3.0
## Demi-largeur de l'aile d'accueil.
const X_AILE := 12.0
## Bords des ailes : côté pelouse, entre salles et couloir, côté cour.
const X_BORD := 24.0
const X_CLOISON := 17.0
const X_COUR := 14.0
## Axe des couloirs des ailes (en valeur absolue).
const X_COULOIR_AILE := 15.5
## Bout des ailes les plus longues (même ligne que la façade d'une petite école).
const Z_BOUT_AILES := 8.0
const PROFONDEUR_ACCUEIL := 8.0
const HAUTEUR_MUR := 3.2
const EPAISSEUR := 0.2
const HAUTEUR_PORTE := 2.35
const LARGEUR_PORTE_AILE := 2.0

## Recul de l'accueil : 0 sans aile (Nantes), négatif quand les ailes avancent vers la route.
static var HZ: float = 0.0
## Façade (porte d'entrée) de l'accueil.
static var Z_FACADE: float = 8.0
## Axe du couloir du fond.
static var Z_COULOIR: float = -1.5
## Fond du bâtiment.
static var Z_FOND: float = -10.0
## Nombre de salles de chaque aile.
static var AILE_OUEST: int = 0
static var AILE_EST: int = 0
## Le bureau du directeur n'existe qu'à partir de la 2e ville.
static var AVEC_BUREAU: bool = true
## Bord ouest de l'aile d'accueil (la façade recule quand il n'y a pas de bureau).
static var X_OUEST: float = -12.0

# --- Salles de classe (repère de chaque salle : centre au sol) ---
## Position et orientation de chaque salle.
static var SALLES: Array[Transform3D] = []
## Colonnes (x local) des postes de chaque salle.
static var COLONNES: Array = []
## Nombre de places de chaque salle (6 : 3x2, 9 : 3x3, 12 : 4x3).
static var PLACES: Array[int] = []
## Position (x local) de la porte de chaque salle.
static var PORTES: Array[float] = []
const RANGEES_Z: Array[float] = [-0.9, 1.3]
const RANGEES_SERREES_Z: Array[float] = [-1.4, 0.25, 1.9]
## Distance bureau -> chaise (l'élève est assis du côté de la porte, face au tableau).
const RECUL_CHAISE := 0.8
## Dans le repère d'une salle : passage devant la porte (dedans) et axe du couloir (dehors).
const Z_LOCAL_ENTREE := 2.7
const Z_LOCAL_COULOIR := 5.0

# --- Accueil (recalculés à chaque école) ---
static var COMPTOIR := Vector3(0.0, 0.0, 3.0)
static var SECRETAIRE := Vector3(0.0, 0.0, 2.0)
static var ENTREE := Vector3(0.0, 0.0, 9.0)
static var FILE_DEBUT_Z: float = 4.4
const FILE_ECART := 1.0
const RUE := Vector3(0.0, 0.0, 22.0)

# --- Équipements ---
static var TELEPHONE_BUREAU := Vector3(-9.0, 0.0, 3.2)
static var ORDINATEUR_BUREAU := Vector3(-9.6, 0.0, 6.4)
static var MACHINE_CAFE := Vector3(11.2, 0.0, 4.5)
static var IMPRIMANTE := Vector3(-4.3, 0.0, 1.0)

# --- Livraisons ---
const ROUTE_Z := 14.0
const CAMION_ARRET_X := 3.4
## La palette reste à droite de la porte d'entrée.
static var PALETTE := Vector3(3.4, 0.0, 10.0)
## Quand l'accueil recule, une allée mène le camion de la route jusqu'à la palette.
static var AVEC_ALLEE: bool = false
const X_ALLEE := 7.2
const LARGEUR_ALLEE := 3.2

## Emplacements possibles des déchets (accessibles même salle 2 fermée), pour un recul nul.
const _DECHETS_BASE: Array[Vector3] = [
	Vector3(-3.0, 0, 6.0), Vector3(3.0, 0, 6.5), Vector3(3.5, 0, 1.5), Vector3(-2.5, 0, 1.2),
	Vector3(-9.0, 0, -1.5), Vector3(-5.0, 0, -1.2), Vector3(5.0, 0, -1.8), Vector3(9.0, 0, -1.2),
	Vector3(-20.0, 0, -4.0), Vector3(-16.3, 0, -6.3), Vector3(-13.0, 0, -8.8),
	Vector3(8.0, 0, 3.0), Vector3(10.5, 0, 7.0), Vector3(-7.0, 0, 6.5),
]
static var DECHETS: Array[Vector3] = _DECHETS_BASE.duplicate()


## Nombre de rangées de salles dans les ailes (les deux premières salles sont au fond).
static func rangees_ailes(nb_salles: int) -> int:
	return maxi(nb_salles - 1, 0) / 2


## Nombre de salles d'une aile (cote : -1 à l'ouest, 1 à l'est).
static func salles_aile(nb_salles: int, cote: int) -> int:
	var suivantes := maxi(nb_salles - 2, 0)
	return (suivantes + 1) / 2 if cote < 0 else suivantes / 2


## Demi-largeur du fond du bâtiment : les salles d'angle s'écartent quand les ailes apparaissent.
static func bord_fond(nb_salles: int) -> float:
	return X_AILE if rangees_ailes(nb_salles) == 0 else X_BORD


## Recul de l'accueil pour ce nombre de salles.
static func recul(nb_salles: int) -> float:
	var rangees := rangees_ailes(nb_salles)
	return 0.0 if rangees == 0 else Z_BOUT_AILES - LARGEUR_SALLE * rangees


static func configurer(salles: Array, avec_bureau: bool = true) -> void:
	var nb_salles := salles.size()
	AVEC_BUREAU = avec_bureau
	X_OUEST = -X_AILE if avec_bureau else -5.0
	HZ = recul(nb_salles)
	Z_FACADE = HZ + PROFONDEUR_ACCUEIL
	Z_COULOIR = HZ - LARGEUR_COULOIR * 0.5
	Z_FOND = HZ - LARGEUR_COULOIR - PROFONDEUR_SALLE
	AILE_OUEST = salles_aile(nb_salles, -1)
	AILE_EST = salles_aile(nb_salles, 1)

	SALLES = []
	COLONNES = []
	PLACES = []
	PORTES = []
	for s in nb_salles:
		PLACES.append(int(salles[s]["postes"]))
		COLONNES.append([-3.9, -1.3, 1.3, 3.9] if PLACES[s] > 9 else [-3.5, 0.0, 3.5])
		if s < 2:
			# Salles d'angle, au fond : porte du côté de l'accueil.
			var cote := -1.0 if s == 0 else 1.0
			var centre := Vector3(cote * (bord_fond(nb_salles) - LARGEUR_SALLE * 0.5), 0, HZ - LARGEUR_COULOIR - PROFONDEUR_SALLE * 0.5)
			SALLES.append(Transform3D(Basis.IDENTITY, centre))
			PORTES.append(-cote * 3.0)
		else:
			# Salles des ailes : porte sur le couloir côté cour, au plus près du fond.
			var cote := -1.0 if s % 2 == 0 else 1.0
			var rang := (s - 2) / 2
			var centre := Vector3(cote * (X_CLOISON + PROFONDEUR_SALLE * 0.5), 0, HZ + LARGEUR_SALLE * (rang + 0.5))
			SALLES.append(Transform3D(Basis(Vector3.UP, -cote * PI * 0.5), centre))
			PORTES.append(-cote * 3.0)

	COMPTOIR = Vector3(0.0, 0.0, HZ + 3.0)
	SECRETAIRE = Vector3(0.0, 0.0, HZ + 2.0)
	ENTREE = Vector3(0.0, 0.0, HZ + 9.0)
	FILE_DEBUT_Z = HZ + 4.4
	TELEPHONE_BUREAU = Vector3(-9.0, 0.0, HZ + 3.2)
	ORDINATEUR_BUREAU = Vector3(-9.6, 0.0, HZ + 6.4)
	MACHINE_CAFE = Vector3(11.2, 0.0, HZ + 4.5)
	IMPRIMANTE = Vector3(-4.3, 0.0, HZ + 1.0)
	PALETTE = Vector3(3.4, 0.0, HZ + 10.0)
	AVEC_ALLEE = HZ < 0.0
	DECHETS = []
	for d in _DECHETS_BASE:
		# Ceux de la première salle la suivent.
		var dx := X_BORD - bord_fond(nb_salles) if d.z < -3.0 else 0.0
		DECHETS.append(d + Vector3(dx, 0, HZ))


## Emprises au sol du bâtiment (x, z) : couloir du fond, salles d'angle, accueil et ailes.
static func emprises(nb_salles: int, avec_bureau: bool) -> Array[Rect2]:
	var h := recul(nb_salles)
	var ouest := -X_AILE if avec_bureau else -5.0
	var fond_couloir := h - LARGEUR_COULOIR
	var bord := bord_fond(nb_salles)
	var resultat: Array[Rect2] = [
		Rect2(-bord, fond_couloir, bord * 2.0, LARGEUR_COULOIR),
		Rect2(-bord, fond_couloir - PROFONDEUR_SALLE, LARGEUR_SALLE, PROFONDEUR_SALLE),
		Rect2(bord - LARGEUR_SALLE, fond_couloir - PROFONDEUR_SALLE, LARGEUR_SALLE, PROFONDEUR_SALLE),
		Rect2(ouest, h, X_AILE - ouest, PROFONDEUR_ACCUEIL),
	]
	for cote: int in [-1, 1]:
		var n := salles_aile(nb_salles, cote)
		if n > 0:
			resultat.append(Rect2(-X_BORD if cote < 0 else X_COUR, h, X_BORD - X_COUR, LARGEUR_SALLE * n))
	return resultat


## Passe du repère d'une salle à celui de l'école.
static func dans_salle(salle: int, x: float, z: float, y: float = 0.0) -> Vector3:
	return SALLES[salle] * Vector3(x, y, z)


## Orientation (rotation autour de Y) d'une salle.
static func angle_salle(salle: int) -> float:
	return SALLES[salle].basis.get_euler().y


## Salle contenant ce point, ou -1.
static func salle_a(p: Vector3) -> int:
	for s in SALLES.size():
		var local := SALLES[s].affine_inverse() * p
		if absf(local.x) <= LARGEUR_SALLE * 0.5 and absf(local.z) <= PROFONDEUR_SALLE * 0.5:
			return s
	return -1


## Salle d'un poste et numéro du poste dans cette salle.
static func _poste_local(poste: int) -> Vector2i:
	var salle := 0
	var local := poste
	while local >= PLACES[salle] and salle < PLACES.size() - 1:
		local -= PLACES[salle]
		salle += 1
	return Vector2i(salle, local)


## Bureau d'un poste dans le repère de sa salle.
static func _bureau_local(poste: int) -> Vector3:
	var s := _poste_local(poste)
	var colonnes: Array = COLONNES[s.x]
	var x: float = colonnes[s.y % colonnes.size()]
	var rangees := RANGEES_Z if PLACES[s.x] <= 6 else RANGEES_SERREES_Z
	return Vector3(x, 0.0, rangees[s.y / colonnes.size()])


## Allée (x local) à côté d'une colonne, côté porte.
static func _allee(salle: int, x_colonne: float) -> float:
	var demi_ecart: float = (float(COLONNES[salle][1]) - float(COLONNES[salle][0])) * 0.5
	return x_colonne + demi_ecart * signf(PORTES[salle])


## Position du bureau d'un poste (numérotation globale du modèle).
static func bureau(poste: int) -> Vector3:
	return SALLES[_poste_local(poste).x] * _bureau_local(poste)


## Orientation du mobilier d'un poste.
static func angle_poste(poste: int) -> float:
	return angle_salle(_poste_local(poste).x)


static func chaise(poste: int) -> Vector3:
	return SALLES[_poste_local(poste).x] * (_bureau_local(poste) + Vector3(0.0, 0.0, RECUL_CHAISE))


## Point de l'allée d'où l'on intervient sur un poste.
static func pres_du_poste(poste: int) -> Vector3:
	var s := _poste_local(poste).x
	var local := _bureau_local(poste)
	return dans_salle(s, _allee(s, local.x), local.z + 0.3)


## Point devant la porte d'une salle, dans le couloir.
static func devant_porte(salle: int) -> Vector3:
	return dans_salle(salle, PORTES[salle], Z_LOCAL_COULOIR)


## Porte donnant sur la cour au bout d'une aile (cote : -1 ouest, 1 est), côté intérieur.
static func porte_aile(cote: int) -> Vector3:
	var longueur := LARGEUR_SALLE * (AILE_OUEST if cote < 0 else AILE_EST)
	return Vector3(cote * X_COULOIR_AILE, 0.0, HZ + longueur)


## Chemin à pied entre deux points, en passant par les portes.
static func chemin(depuis: Vector3, vers: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var za := _zone(depuis)
	var zb := _zone(vers)
	if za != zb:
		var sortie := _acces(za, depuis)
		sortie.reverse()
		points.append_array(sortie)
		points.append_array(_acces(zb, vers))
	points.append(Vector3(vers.x, 0, vers.z))
	return points


## Zone d'un point : "c" couloir du fond, "o"/"e" couloir d'aile, "h" hall, "p" pause, "b" bureau,
## "s<n>" salle n, "x" dehors.
static func _zone(p: Vector3) -> String:
	var salle := salle_a(p)
	if salle >= 0:
		return "s%d" % salle
	if p.z < HZ:
		return "c"
	if absf(p.x) >= X_COUR and absf(p.x) <= X_CLOISON and p.z <= porte_aile(int(signf(p.x))).z:
		return "o" if p.x < 0.0 else "e"
	if p.z > Z_FACADE or absf(p.x) > X_AILE:
		return "x"
	if p.x > 5.0:
		return "p"
	return "b" if p.x < -5.0 else "h"


## Points menant du couloir du fond jusqu'au point « p » de la zone.
static func _acces(zone: String, p: Vector3) -> Array[Vector3]:
	if zone == "c":
		return []
	if zone == "h":
		var cote := 2.1 if p.x >= 0.0 else -2.1
		return [Vector3(cote, 0, Z_COULOIR), Vector3(cote, 0, HZ + 1.0)]
	if zone == "p" or zone == "b":
		var x := 8.0 if zone == "p" else -8.0
		return [Vector3(x, 0, Z_COULOIR), Vector3(x, 0, HZ + 0.9)]
	if zone == "o" or zone == "e":
		return [Vector3(-X_COULOIR_AILE if zone == "o" else X_COULOIR_AILE, 0, Z_COULOIR)]
	if zone == "x":
		return [Vector3(2.1, 0, Z_COULOIR), Vector3(2.1, 0, HZ + 1.0), Vector3(0, 0, Z_FACADE - 0.8), ENTREE]
	var s := int(zone.substr(1))
	var local := SALLES[s].affine_inverse() * p
	var colonne: float = COLONNES[s][0]
	for x: float in COLONNES[s]:
		if absf(x - local.x) < absf(colonne - local.x):
			colonne = x
	var points := _jusqu_a_la_porte(s)
	var allee := _allee(s, colonne)
	points.append_array([dans_salle(s, PORTES[s], Z_LOCAL_ENTREE), dans_salle(s, allee, Z_LOCAL_ENTREE),
		dans_salle(s, allee, local.z)])
	return points


## Points menant du couloir du fond jusque devant la porte d'une salle.
static func _jusqu_a_la_porte(salle: int) -> Array[Vector3]:
	var porte := devant_porte(salle)
	if salle < 2:
		return [porte]
	return [Vector3(porte.x, 0, Z_COULOIR), porte]


## La file se dédouble au-delà de six personnes (après un post LinkedIn).
static func position_file(rang: int) -> Vector3:
	var colonne := 0.0 if rang < 6 else -1.2
	return Vector3(colonne, 0.0, FILE_DEBUT_Z + (rang % 6) * FILE_ECART)


static func position_dechet(emplacement: int) -> Vector3:
	var p := DECHETS[emplacement]
	if not AVEC_BUREAU and p.z > HZ and p.x < X_OUEST:
		p.x = -3.2
	return p


## Chemin de l'accueil (tête de file) jusqu'à la chaise d'un poste.
static func chemin_vers_poste(poste: int, salle: int) -> Array[Vector3]:
	var c := chaise(poste)
	var points: Array[Vector3] = [Vector3(2.1, 0, HZ + 4.1), Vector3(2.1, 0, HZ + 1.0), Vector3(2.1, 0, Z_COULOIR)]
	points.append_array(_acces("s%d" % salle, c))
	points.append(c)
	return points


## Chemin d'un poste jusqu'à la rue (élève diplômé) : les salles des ailes sortent par le bout de l'aile.
static func chemin_sortie_poste(poste: int, salle: int) -> Array[Vector3]:
	var c := chaise(poste)
	var points := _acces("s%d" % salle, c)
	points.reverse()
	if salle >= 2:
		var sortie := porte_aile(-1 if salle % 2 == 0 else 1)
		points.pop_back()   # inutile de remonter jusqu'au couloir du fond
		points.append_array([sortie + Vector3(0, 0, -0.8), sortie + Vector3(0, 0, 1.0), Vector3(sortie.x, 0, RUE.z)])
		return points
	points.append_array([Vector3(-2.3, 0, Z_COULOIR), Vector3(-2.3, 0, HZ + 0.8), Vector3(-2.3, 0, Z_FACADE - 2.0),
		Vector3(-0.9, 0, Z_FACADE - 0.8), Vector3(-0.9, 0, ENTREE.z), Vector3(-0.9, 0, RUE.z)])
	return points


## Chemin d'un prospect impatient qui quitte la file.
static func chemin_depart_file(depuis: Vector3) -> Array[Vector3]:
	return [Vector3(1.3, 0, depuis.z), Vector3(1.3, 0, ENTREE.z), Vector3(1.3, 0, RUE.z)]
