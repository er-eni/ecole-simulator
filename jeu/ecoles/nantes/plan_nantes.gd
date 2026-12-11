class_name PlanNantes
extends RefCounted
## Plan des écoles : toutes les coordonnées (mètres) du bâtiment et des points clés.
## L'aile d'accueil (z 0..8, x -12..12) est la même partout ; l'aile des salles de classe
## s'élargit de 12 m par salle (configurer() avant de construire une école).
##
##            Nord (z = -10)
##   +-----------------+-----------------+
##   |  Salle Turing   |  Salle Lovelace |   z -10 .. -3
##   +--porte----------+----------porte--+
##   |             Couloir               |   z -3 .. 0
##   +--------+---------------+----------+
##   | Bureau |  Hall/accueil | Pause    |   z 0 .. 8
##   +--------+-----porte-----+----------+
##            Sud : parking, route (z 8 .. 22)

static var X_MIN: float = -12.0
static var X_MAX: float = 12.0
## Demi-largeur de l'aile d'accueil.
const X_AILE := 12.0
## Le bureau du directeur n'existe qu'à partir de la 2e ville.
static var AVEC_BUREAU: bool = true
## Bord ouest de l'aile d'accueil (la façade recule quand il n'y a pas de bureau).
static var X_OUEST: float = -12.0
const LARGEUR_SALLE := 12.0
const Z_MIN := -10.0
const Z_MAX := 8.0
const HAUTEUR_MUR := 3.2
const EPAISSEUR := 0.2
const HAUTEUR_PORTE := 2.35

# --- Salles de classe ---
## Colonnes (x) des postes de chaque salle et rangées (z du bureau, de l'avant vers l'arrière).
static var COLONNES: Array = [[-9.5, -6.0, -2.5], [2.5, 6.0, 9.5]]
## Nombre de places de chaque salle (6 : 3x2, 9 : 3x3, 12 : 4x3).
static var PLACES: Array[int] = [6, 6]
const RANGEES_Z: Array[float] = [-7.4, -5.2]
const RANGEES_SERREES_Z: Array[float] = [-7.9, -6.25, -4.6]
## Distance bureau -> chaise (l'élève est assis côté sud, face au tableau).
const RECUL_CHAISE := 0.8
static var PORTES_SALLES_X: Array[float] = [-3.0, 3.0]
static var CENTRES_SALLES_X: Array[float] = [-6.0, 6.0]
const Z_ENTREE_SALLE := -3.8
const Z_COULOIR := -1.5

# --- Accueil ---
const COMPTOIR := Vector3(0.0, 0.0, 3.0)
const SECRETAIRE := Vector3(0.0, 0.0, 2.0)
const FILE_DEBUT_Z := 4.4
const FILE_ECART := 1.0
const ENTREE := Vector3(0.0, 0.0, 9.0)
const RUE := Vector3(0.0, 0.0, 22.0)

# --- Équipements ---
static var TELEPHONE_BUREAU: Vector3 = Vector3(-9.0, 0.0, 3.2)
const ORDINATEUR_BUREAU := Vector3(-9.6, 0.0, 6.4)
const MACHINE_CAFE := Vector3(11.2, 0.0, 4.5)
const IMPRIMANTE := Vector3(-4.3, 0.0, 1.0)

# --- Livraisons ---
const ROUTE_Z := 14.0
const CAMION_ARRET_X := 3.4
const PALETTE := Vector3(3.4, 0.0, 10.0)

## Emplacements possibles des déchets (accessibles même salle 2 fermée).
const DECHETS: Array[Vector3] = [
	Vector3(-3.0, 0, 6.0), Vector3(3.0, 0, 6.5), Vector3(3.5, 0, 1.5), Vector3(-2.5, 0, 1.2),
	Vector3(-9.0, 0, -1.5), Vector3(-5.0, 0, -1.2), Vector3(5.0, 0, -1.8), Vector3(9.0, 0, -1.2),
	Vector3(-8.0, 0, -4.0), Vector3(-4.3, 0, -6.3), Vector3(-1.0, 0, -8.8),
	Vector3(8.0, 0, 3.0), Vector3(10.5, 0, 7.0), Vector3(-7.0, 0, 6.5),
]


static func configurer(salles: Array, avec_bureau: bool = true) -> void:
	AVEC_BUREAU = avec_bureau
	X_OUEST = -X_AILE if avec_bureau else -5.0
	# Sans bureau, le téléphone est posé sur une petite table du hall.
	TELEPHONE_BUREAU = Vector3(-9.0, 0.0, 3.2)
	var nb_salles := salles.size()
	X_MIN = -LARGEUR_SALLE * 0.5 * nb_salles
	X_MAX = -X_MIN
	COLONNES = []
	PORTES_SALLES_X = []
	CENTRES_SALLES_X = []
	PLACES = []
	for s in nb_salles:
		PLACES.append(int(salles[s]["postes"]))
		var c := X_MIN + LARGEUR_SALLE * (s + 0.5)
		CENTRES_SALLES_X.append(c)
		PORTES_SALLES_X.append(c + (3.0 if c <= 0.0 else -3.0))
		COLONNES.append([c - 3.9, c - 1.3, c + 1.3, c + 3.9] if PLACES[s] > 9 else [c - 3.5, c, c + 3.5])


## Salle dont l'abscisse est x.
static func salle_a(x: float) -> int:
	return clampi(int((x - X_MIN) / LARGEUR_SALLE), 0, CENTRES_SALLES_X.size() - 1)


## Position du bureau d'un poste (numérotation globale du modèle).
static func bureau(poste: int) -> Vector3:
	var salle := 0
	var local := poste
	while local >= PLACES[salle] and salle < PLACES.size() - 1:
		local -= PLACES[salle]
		salle += 1
	var colonnes: Array = COLONNES[salle]
	var x: float = colonnes[local % colonnes.size()]
	var rangees := RANGEES_Z if PLACES[salle] <= 6 else RANGEES_SERREES_Z
	var z: float = rangees[local / colonnes.size()]
	return Vector3(x, 0.0, z)


static func chaise(poste: int) -> Vector3:
	return bureau(poste) + Vector3(0.0, 0.0, RECUL_CHAISE)


## Allée (x) à côté d'une colonne, côté porte de la salle.
static func allee_x(x_colonne: float) -> float:
	var s := salle_a(x_colonne)
	var demi_ecart: float = (float(COLONNES[s][1]) - float(COLONNES[s][0])) * 0.5
	return x_colonne + demi_ecart * signf(PORTES_SALLES_X[s] - CENTRES_SALLES_X[s])


## Chemin à l'intérieur de l'école entre deux points, en passant par les portes.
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


## Zone d'un point : "c" couloir, "h" hall, "p" pause, "b" bureau, "s<n>" salle n.
static func _zone(p: Vector3) -> String:
	if p.z < -3.0:
		return "s%d" % salle_a(p.x)
	if p.z < 0.0:
		return "c"
	if p.x > 5.0:
		return "p"
	return "b" if p.x < -5.0 else "h"


## Points menant du couloir jusqu'au point « p » de la zone.
static func _acces(zone: String, p: Vector3) -> Array[Vector3]:
	if zone == "c":
		return []
	if zone == "h":
		var cote := 2.1 if p.x >= 0.0 else -2.1
		return [Vector3(cote, 0, Z_COULOIR), Vector3(cote, 0, 1.0)]
	if zone == "p" or zone == "b":
		var x := 8.0 if zone == "p" else -8.0
		return [Vector3(x, 0, Z_COULOIR), Vector3(x, 0, 0.9)]
	var s := int(zone.substr(1))
	var porte := PORTES_SALLES_X[s]
	var colonne: float = COLONNES[s][0]
	for x: float in COLONNES[s]:
		if absf(x - p.x) < absf(colonne - p.x):
			colonne = x
	var allee := allee_x(colonne)
	return [Vector3(porte, 0, Z_COULOIR), Vector3(porte, 0, Z_ENTREE_SALLE), Vector3(allee, 0, Z_ENTREE_SALLE),
		Vector3(allee, 0, p.z)]


## La file se dédouble au-delà de six personnes (après un post LinkedIn).
static func position_file(rang: int) -> Vector3:
	var colonne := 0.0 if rang < 6 else -1.2
	return Vector3(colonne, 0.0, FILE_DEBUT_Z + (rang % 6) * FILE_ECART)


static func position_dechet(emplacement: int) -> Vector3:
	var p := DECHETS[emplacement]
	if not AVEC_BUREAU and p.z > 0.0 and p.x < X_OUEST:
		p.x = -3.2
	return p


## Chemin de l'accueil (tête de file) jusqu'à la chaise d'un poste.
static func chemin_vers_poste(poste: int, salle: int) -> Array[Vector3]:
	var c := chaise(poste)
	var porte_x := PORTES_SALLES_X[salle]
	var allee := allee_x(c.x)
	return [
		Vector3(2.1, 0, 4.1), Vector3(2.1, 0, 1.0), Vector3(2.1, 0, Z_COULOIR), Vector3(porte_x, 0, Z_COULOIR),
		Vector3(porte_x, 0, Z_ENTREE_SALLE), Vector3(allee, 0, Z_ENTREE_SALLE),
		Vector3(allee, 0, c.z), Vector3(c.x, 0, c.z),
	]


## Chemin d'un poste jusqu'à la rue (élève diplômé).
static func chemin_sortie_poste(poste: int, salle: int) -> Array[Vector3]:
	var c := chaise(poste)
	var porte_x := PORTES_SALLES_X[salle]
	var allee := allee_x(c.x)
	return [
		Vector3(allee, 0, c.z), Vector3(allee, 0, Z_ENTREE_SALLE), Vector3(porte_x, 0, Z_ENTREE_SALLE),
		Vector3(porte_x, 0, Z_COULOIR), Vector3(-2.3, 0, Z_COULOIR), Vector3(-2.3, 0, 0.8), Vector3(-2.3, 0, 7.0),
		Vector3(-1.3, 0, 9.0), Vector3(-1.3, 0, RUE.z),
	]


## Chemin d'un prospect impatient qui quitte la file.
static func chemin_depart_file(depuis: Vector3) -> Array[Vector3]:
	return [Vector3(1.3, 0, depuis.z), Vector3(1.3, 0, 9.0), Vector3(1.3, 0, RUE.z)]
