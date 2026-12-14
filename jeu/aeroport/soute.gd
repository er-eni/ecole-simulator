class_name Soute
extends RefCounted
## La soute de l'avion de transport (variante à rampe arrière) : on y entre à pied par la rampe, on peut s'y tenir
## debout et, depuis le poste de largage, lancer un décollage automatique pour se jeter en parachute (ou sans).
## Repère de l'appareil : nez vers -z, le fuselage est un tube de 1,5 m de rayon centré à 2,4 m de haut.

const ID := "avion_gros"
## Plancher de la soute (dessus) et extrémités de la partie couverte.
const PLANCHER_Y := 1.5
const Z_AVANT := -3.0
const Z_ARRIERE := 7.0
## La rampe descend de Z_ARRIERE jusqu'au sol, 3,5 m plus loin.
const RAMPE_L := 3.5
const DEMI_LARGEUR := 1.1
const HAUT_Y := 3.4
## Bas de la rampe (repère de l'appareil, dont l'origine est 8 cm au-dessus du sol) : elle finit au ras du sol, sans marche.
const RAMPE_BAS := -0.08


static func a_soute(id: String) -> bool:
	return id == ID


## Collisions : le nez plein, le plancher, les deux flancs, le plafond et la rampe (la soute est creuse).
static func collisions(a: Node3D) -> void:
	Construction.collision_boite(a, Vector3(3.0, 3.6, 4.0), Vector3(0, 2.4, -5.0))
	Construction.collision_boite(a, Vector3(2.6, 0.2, Z_ARRIERE - Z_AVANT), Vector3(0, PLANCHER_Y - 0.1, (Z_AVANT + Z_ARRIERE) * 0.5))
	for s: float in [-1.0, 1.0]:
		Construction.collision_boite(a, Vector3(0.2, HAUT_Y - PLANCHER_Y, Z_ARRIERE - Z_AVANT),
			Vector3(s * (DEMI_LARGEUR + 0.1), (HAUT_Y + PLANCHER_Y) * 0.5, (Z_AVANT + Z_ARRIERE) * 0.5))
	Construction.collision_boite(a, Vector3(2.6, 0.2, Z_ARRIERE - Z_AVANT), Vector3(0, HAUT_Y + 0.1, (Z_AVANT + Z_ARRIERE) * 0.5))
	var pente := atan2(PLANCHER_Y - RAMPE_BAS, RAMPE_L)
	var rampe := Construction.collision_boite(a, Vector3(2.4, 0.12, sqrt(RAMPE_L * RAMPE_L + (PLANCHER_Y - RAMPE_BAS) * (PLANCHER_Y - RAMPE_BAS))),
		Vector3(0, (PLANCHER_Y + RAMPE_BAS) * 0.5 - 0.06, Z_ARRIERE + RAMPE_L * 0.5))
	rampe.rotation.x = pente


## Fuselage creux (peau visible des deux côtés), plancher, rampe, éclairage, caisses, poste de largage et porte du cockpit.
static func visuel(n: Node3D, col: Color, acc: Color) -> void:
	# Nez plein jusqu'à la cloison, puis le tube de soute ouvert à l'arrière.
	ModelesAeronefs._tube(n, Z_AVANT, -6.0, 1.5, col, 2.4)
	ModelesAeronefs._cone_nez(n, -6.0, 2.4, 1.5, col, 2.4)
	var tube := ModelesAeronefs._tube(n, Z_ARRIERE, Z_AVANT, 1.5, col, 2.4)
	var cyl := tube.mesh as CylinderMesh
	cyl.cap_top = false
	cyl.cap_bottom = false
	var peau := (Construction.materiau(col) as StandardMaterial3D).duplicate() as StandardMaterial3D
	peau.cull_mode = BaseMaterial3D.CULL_DISABLED
	tube.material_override = peau
	# Poutre de queue au-dessus de l'ouverture.
	ModelesAeronefs._tube(n, 6.8, 10.8, 0.5, col, 3.9, 0.0, 0.35)
	# Plancher et rampe.
	var sombre := Color(0.2, 0.21, 0.24)
	var jaune := Color(0.95, 0.78, 0.15)
	Construction.boite(n, Vector3(2.3, 0.1, Z_ARRIERE - Z_AVANT + 0.2), Vector3(0, PLANCHER_Y - 0.05, (Z_AVANT + Z_ARRIERE) * 0.5), sombre)
	for s: float in [-1.0, 1.0]:
		Construction.boite(n, Vector3(0.08, 0.02, Z_ARRIERE - Z_AVANT), Vector3(s * 0.95, PLANCHER_Y + 0.01, (Z_AVANT + Z_ARRIERE) * 0.5), jaune)
	var pente := atan2(PLANCHER_Y - RAMPE_BAS, RAMPE_L)
	var long_r := sqrt(RAMPE_L * RAMPE_L + (PLANCHER_Y - RAMPE_BAS) * (PLANCHER_Y - RAMPE_BAS))
	var rampe := Construction.boite(n, Vector3(2.4, 0.1, long_r), Vector3(0, (PLANCHER_Y + RAMPE_BAS) * 0.5 - 0.05, Z_ARRIERE + RAMPE_L * 0.5), sombre.lightened(0.1))
	rampe.rotation.x = pente
	for i in 6:   # barreaux antidérapants
		var t := (i + 0.5) / 6.0
		var b := Construction.boite(n, Vector3(2.3, 0.03, 0.12), Vector3(0, PLANCHER_Y - (PLANCHER_Y - RAMPE_BAS) * t + 0.03, Z_ARRIERE + RAMPE_L * t), jaune)
		b.rotation.x = pente
	# Éclairage de soute, rails sur les flancs.
	for z: float in [-1.8, 1.0, 3.8, 6.4]:
		Construction.boite(n, Vector3(0.5, 0.05, 0.25), Vector3(0, HAUT_Y + 0.28, z), Color(1.0, 0.95, 0.8), 1.6)
	for s: float in [-1.0, 1.0]:
		Construction.boite(n, Vector3(0.06, 0.1, Z_ARRIERE - Z_AVANT - 0.4), Vector3(s * 1.05, 2.5, (Z_AVANT + Z_ARRIERE) * 0.5), acc)
	# Caisses arrimées contre un flanc (le passage reste libre de l'autre côté).
	for z: float in [-0.6, 1.1]:
		Construction.boite(n, Vector3(0.7, 0.8, 1.0), Vector3(-0.7, PLANCHER_Y + 0.4, z), Color(0.45, 0.4, 0.28))
		Construction.collision_boite(n, Vector3(0.7, 0.8, 1.0), Vector3(-0.7, PLANCHER_Y + 0.4, z))
	# Cloison avant, porte du cockpit (à droite) et poste de largage (à gauche).
	Construction.boite(n, Vector3(2.3, 2.0, 0.1), Vector3(0, PLANCHER_Y + 1.0, Z_AVANT - 0.05), sombre.lightened(0.05))
	Construction.boite(n, Vector3(0.7, 1.8, 0.06), Vector3(0.55, PLANCHER_Y + 0.9, Z_AVANT + 0.03), acc)
	Construction.boite(n, Vector3(0.7, 0.9, 0.35), Vector3(-0.55, PLANCHER_Y + 0.45, Z_AVANT + 0.18), Color(0.12, 0.13, 0.16))
	Construction.boite(n, Vector3(0.55, 0.3, 0.02), Vector3(-0.55, PLANCHER_Y + 1.05, Z_AVANT + 0.2), Color(0.3, 1.0, 0.5), 1.4)


## Un point de l'appareil (repère local) est-il dans la soute, sur la rampe comprise ?
static func dedans(p: Vector3) -> bool:
	if absf(p.x) > DEMI_LARGEUR + 0.5 or p.z < Z_AVANT - 0.1 or p.z > Z_ARRIERE + RAMPE_L + 0.1:
		return false
	var sol := PLANCHER_Y
	if p.z > Z_ARRIERE:
		sol = lerpf(PLANCHER_Y, RAMPE_BAS, (p.z - Z_ARRIERE) / RAMPE_L)
	return p.y >= sol - 0.4 and p.y <= HAUT_Y + 0.6
