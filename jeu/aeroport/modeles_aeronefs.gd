class_name ModelesAeronefs
extends RefCounted
## Les dix aéronefs de l'aéroport (maquettes low-poly génériques, sans marque). Le nez pointe vers -z, le sol est à y = 0.
## Les hélices et les rotors sont des nœuds « Tourne » (axe z pour une hélice, axe y pour un rotor) que l'aéronef fait tourner.

const VITRE := Color(0.55, 0.8, 0.95)
const SOMBRE := Color(0.18, 0.2, 0.24)
const GRIS := Color(0.62, 0.65, 0.7)

const LISTE: Array[String] = ["ulm", "avion", "helico", "helico_voltige", "avion_gros", "jet_petit", "jet_moyen", "jet_gros", "chasseur", "gros_porteur"]
## Variante retenue de chaque modèle (A ou B, voir les essais de la v0.29).
const VARIANTE_B: Dictionary = {"avion_gros": true, "jet_moyen": true, "jet_gros": true, "chasseur": true}


static func construire(parent: Node3D, id: String) -> Node3D:
	var b: bool = VARIANTE_B.get(id, false)
	var n := Node3D.new()
	n.name = id
	parent.add_child(n)
	match id:
		"ulm": _ulm(n, b)
		"avion": _avion(n, b)
		"helico": _helico(n, b)
		"helico_voltige": _helico_voltige(n)
		"avion_gros": _avion_gros(n, b)
		"jet_petit": _jet_petit(n, b)
		"jet_moyen": _jet_moyen(n, b)
		"jet_gros": _jet_gros(n, b)
		"chasseur": _chasseur(n, b)
		"gros_porteur": _gros_porteur(n, b)
	# Des dizaines de pièces par appareil : un seul maillage par couleur (les hélices et rotors à part).
	# (On liste les rotors avant de fusionner : la fusion supprime des pièces.)
	var tournants: Array = n.find_children("*", "Node3D", true, false).filter(func(x: Node) -> bool: return x.has_meta("tourne"))
	for tournant: Node3D in tournants:
		FusionDecor.fusionner(tournant)
	FusionDecor.fusionner(n)
	return n


# ----- Éléments -----

## Cylindre couché le long de z, de z1 (arrière) à z2 (avant, négatif = vers le nez).
static func _tube(n: Node3D, z1: float, z2: float, r: float, c: Color, y: float, x: float = 0.0, r_avant: float = -1.0) -> MeshInstance3D:
	var mi := Construction.cylindre(n, r, absf(z2 - z1), Vector3(x, y, (z1 + z2) * 0.5), c, r if r_avant < 0.0 else r_avant)
	mi.rotation.x = -PI * 0.5 if z2 < z1 else PI * 0.5   # le rayon « haut » (z2) se retrouve du côté de z2
	(mi.mesh as CylinderMesh).radial_segments = 20   # fuselage plus rond : les vitres épousent mieux la facette
	return mi


static func _cone_nez(n: Node3D, z_base: float, longueur: float, r: float, c: Color, y: float, x: float = 0.0) -> void:
	_tube(n, z_base, z_base - longueur, r, c, y, x, 0.04)


static func _aile(n: Node3D, demi: float, corde: float, ep: float, y: float, z: float, fleche: float, c: Color, dihedre: float = 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		var bras := Node3D.new()
		bras.position = Vector3(0, y, z)
		bras.rotation.y = -s * fleche   # flèche vers l'arrière (+z)
		n.add_child(bras)
		var mi := Construction.boite(bras, Vector3(demi, ep, corde), Vector3(s * demi * 0.5, 0, 0), c)
		mi.rotation.z = -s * dihedre


static func _derive(n: Node3D, h: float, corde: float, y: float, z: float, c: Color, fleche: float = 0.4) -> void:
	var mi := Construction.boite(n, Vector3(0.12, h, corde), Vector3(0, y + h * 0.5, z), c)
	mi.rotation.x = -fleche * 0.5


static func _helice(n: Node3D, pos: Vector3, rayon: float, pales: int = 2, c: Color = SOMBRE) -> void:
	var m := Node3D.new()
	m.position = pos
	m.set_meta("tourne", Vector3.BACK)
	n.add_child(m)
	Construction.cylindre(m, rayon * 0.12, rayon * 0.3, Vector3(0, 0, -rayon * 0.1), GRIS).rotation.x = PI * 0.5
	for i in pales:
		var p := Construction.boite(m, Vector3(rayon * 2.0, rayon * 0.12, 0.04), Vector3.ZERO, c)
		p.rotation.z = TAU * i / pales * 0.5 + 0.5


static func _roue(n: Node3D, x: float, y: float, z: float, r: float) -> void:
	var mi := Construction.cylindre(n, r, r * 0.6, Vector3(x, y, z), SOMBRE)
	mi.rotation.z = PI * 0.5


## Rangée de hublots posés sur le flanc : à « dy » au-dessus de l'axe du fuselage (rayon r), à fleur de peau (0,02 m de saillie).
static func _hublots(n: Node3D, z1: float, z2: float, y_axe: float, dy: float, r: float, pas: float) -> void:
	var z := minf(z1, z2)
	var x := sqrt(maxf(r * r - dy * dy, 0.01))   # sommet du polygone à 20 côtés : la vitre est à fleur de peau
	var tilt := asin(clampf(dy / r, -0.9, 0.9))
	var h := minf(0.28, r * 0.2)
	while z < maxf(z1, z2):
		for s: float in [-1.0, 1.0]:
			var v := Construction.boite(n, Vector3(0.04, h, minf(0.4, pas * 0.5)), Vector3(s * (x + 0.005), y_axe + dy, z), VITRE)
			v.rotation.z = s * tilt
		z += pas


## Verrière : un ellipsoïde de verre, enfoncé dans le fuselage (seul le dessus dépasse).
static func _verriere(n: Node3D, pos: Vector3, r: float, echelle: Vector3) -> void:
	var s := Construction.sphere(n, r, pos, VITRE)
	s.scale = echelle


static func _reacteur(n: Node3D, x: float, y: float, z: float, r: float, l: float, c: Color) -> void:
	_tube(n, z + l * 0.5, z - l * 0.5, r, c, y, x)
	Construction.cylindre(n, r * 0.7, 0.05, Vector3(x, y, z - l * 0.5 - 0.01), SOMBRE).rotation.x = PI * 0.5


# ----- Les neuf aéronefs -----

static func _ulm(n: Node3D, b: bool) -> void:
	var voile := Color(0.9, 0.3, 0.22) if not b else Color(0.2, 0.5, 0.85)
	if not b:   # chariot à voile
		_aile(n, 5.0, 2.2, 0.08, 3.0, 0.0, 0.0, voile)
		Construction.boite(n, Vector3(0.12, 2.0, 0.12), Vector3(0, 2.0, 0.2), GRIS).rotation.x = 0.1
		Construction.boite(n, Vector3(0.9, 0.7, 1.6), Vector3(0, 0.75, 0.2), Color(0.9, 0.88, 0.8))
		_verriere(n, Vector3(0, 1.05, -0.3), 0.4, Vector3(1.0, 0.8, 1.1))
		Construction.boite(n, Vector3(0.12, 0.12, 2.0), Vector3(0, 0.3, 0.6), GRIS)
		_roue(n, -0.55, 0.3, -0.6, 0.3)
		_roue(n, 0.55, 0.3, -0.6, 0.3)
		_roue(n, 0.0, 0.25, 1.4, 0.22)
		_helice(n, Vector3(0, 1.0, 1.4), 0.9, 2)
	else:       # monoplan léger fermé
		_tube(n, 2.2, -1.4, 0.45, Color(0.95, 0.95, 0.92), 1.0)
		_cone_nez(n, -1.4, 0.7, 0.45, voile, 1.0)
		_aile(n, 4.6, 1.3, 0.1, 1.8, -0.2, 0.0, voile)
		Construction.boite(n, Vector3(0.1, 0.9, 0.9), Vector3(0, 1.4, 2.0), voile)
		Construction.boite(n, Vector3(2.0, 0.08, 0.6), Vector3(0, 1.0, 2.1), voile)
		_verriere(n, Vector3(0, 1.2, -0.4), 0.45, Vector3(0.85, 0.7, 1.4))
		_roue(n, -0.6, 0.25, -0.6, 0.25)
		_roue(n, 0.6, 0.25, -0.6, 0.25)
		_roue(n, 0, 0.2, 1.6, 0.18)
		_helice(n, Vector3(0, 1.0, -2.2), 0.9, 2)


static func _avion(n: Node3D, b: bool) -> void:
	var col := Color(0.95, 0.93, 0.86) if not b else Color(0.9, 0.93, 0.97)
	var acc := Color(0.85, 0.28, 0.22) if not b else Color(0.95, 0.65, 0.12)
	_tube(n, 3.6, -1.6, 0.55, col, 1.3)
	_cone_nez(n, -1.6, 1.0, 0.55, acc, 1.3)
	_tube(n, 3.6, 5.0, 0.4, col, 1.5, 0.0, 0.1)
	var y_aile := 2.0 if not b else 0.95
	_aile(n, 5.2, 1.5, 0.12, y_aile, 0.0, 0.0, col)
	_aile(n, 5.2, 1.5, 0.05, y_aile, 0.0, 0.0, acc)
	if not b:
		for s: float in [-1.0, 1.0]:
			Construction.boite(n, Vector3(0.06, 0.8, 0.06), Vector3(s * 1.4, 1.5, 0.0), GRIS).rotation.z = -s * 0.7
	_verriere(n, Vector3(0, 1.5, -0.4), 0.6, Vector3(0.85, 0.75, 1.5))
	_derive(n, 1.4, 1.2, 1.5, 4.5, acc, 0.6)
	_aile(n, 1.7, 0.9, 0.08, 1.6, 4.6, 0.0, col)
	_roue(n, -0.9, 0.3, -0.5, 0.3)
	_roue(n, 0.9, 0.3, -0.5, 0.3)
	_roue(n, 0, 0.22, 3.4, 0.2)
	_helice(n, Vector3(0, 1.3, -2.7), 1.0, 2)


static func _helico(n: Node3D, b: bool) -> void:
	var col := Color(0.85, 0.28, 0.22) if not b else Color(0.93, 0.94, 0.96)
	var acc := SOMBRE if not b else Color(0.2, 0.5, 0.85)
	if not b:
		Construction.sphere(n, 1.5, Vector3(0, 1.9, -0.6), col).scale = Vector3(0.85, 0.85, 1.25)
		Construction.sphere(n, 1.05, Vector3(0, 2.15, -1.35), VITRE).scale = Vector3(0.9, 0.85, 1.1)
	else:
		Construction.boite_solide(n, Vector3(2.4, 2.1, 3.6), Vector3(0, 1.9, -0.4), col)
		Construction.boite(n, Vector3(2.0, 1.2, 0.1), Vector3(0, 2.2, -2.25), VITRE)
		Construction.boite(n, Vector3(1.6, 0.7, 1.8), Vector3(0, 3.2, 0.2), acc)
	_tube(n, 0.4, 6.0, 0.35, col, 2.3, 0.0, 0.18)
	Construction.boite(n, Vector3(0.1, 1.5, 1.2), Vector3(0, 3.0, 6.0), acc)
	Construction.boite(n, Vector3(0.1, 0.1, 1.4), Vector3(0.1, 3.3, 6.0), acc)
	Construction.cylindre(n, 0.1, 0.9, Vector3(0, 3.2, -0.2), GRIS)
	var rot := Node3D.new()
	rot.position = Vector3(0, 3.7, -0.2)
	rot.set_meta("tourne", Vector3.UP)
	n.add_child(rot)
	for i in 2:
		var p := Construction.boite(rot, Vector3(9.0, 0.06, 0.35), Vector3.ZERO, SOMBRE)
		p.rotation.y = i * PI * 0.5 + 0.3
	for s: float in [-1.0, 1.0]:   # patins
		Construction.boite(n, Vector3(0.1, 0.1, 3.4), Vector3(s * 1.0, 0.15, -0.4), GRIS)
		for z: float in [-1.2, 0.5]:
			Construction.boite(n, Vector3(0.08, 0.8, 0.08), Vector3(s * 1.0, 0.55, z), GRIS)


## L'hélicoptère de voltige : fuselage étroit et noir, verrière en tandem, ailettes, rotor à quatre pales.
static func _helico_voltige(n: Node3D) -> void:
	var col := Color(0.13, 0.15, 0.2)
	var acc := Color(1.0, 0.55, 0.1)
	Construction.sphere(n, 1.2, Vector3(0, 1.8, -0.7), col).scale = Vector3(0.75, 0.85, 1.9)
	Construction.sphere(n, 0.75, Vector3(0, 2.25, -1.9), VITRE).scale = Vector3(0.8, 0.75, 1.25)
	Construction.sphere(n, 0.8, Vector3(0, 2.55, -0.75), VITRE).scale = Vector3(0.75, 0.7, 1.2)
	Construction.boite(n, Vector3(1.3, 0.8, 2.2), Vector3(0, 2.35, 0.55), col)
	for s: float in [-1.0, 1.0]:
		# Ailettes avec leurs réservoirs, et les bandes orange.
		Construction.boite(n, Vector3(1.7, 0.1, 0.8), Vector3(s * 1.5, 1.7, 0.2), col)
		_tube(n, 1.0, -0.7, 0.28, acc, 1.5, s * 2.1)
		Construction.boite(n, Vector3(0.05, 0.14, 2.8), Vector3(s * 0.91, 1.85, -0.5), acc)
		# Patins.
		Construction.boite(n, Vector3(0.1, 0.1, 3.4), Vector3(s * 1.0, 0.15, -0.4), GRIS)
		for z: float in [-1.2, 0.5]:
			Construction.boite(n, Vector3(0.08, 0.95, 0.08), Vector3(s * 0.9, 0.62, z), GRIS).rotation.z = s * 0.2
	_tube(n, 1.4, 6.2, 0.38, col, 2.3, 0.0, 0.16)
	Construction.boite(n, Vector3(0.1, 1.7, 0.9), Vector3(0, 3.1, 6.1), acc)
	Construction.boite(n, Vector3(2.2, 0.08, 0.55), Vector3(0, 2.3, 5.3), col)
	Construction.boite(n, Vector3(0.1, 0.12, 1.5), Vector3(0.14, 3.2, 6.1), SOMBRE)
	Construction.cylindre(n, 0.12, 0.8, Vector3(0, 3.0, 0.0), GRIS)
	var rot := Node3D.new()
	rot.position = Vector3(0, 3.45, 0.0)
	rot.set_meta("tourne", Vector3.UP)
	n.add_child(rot)
	for i in 2:
		var p := Construction.boite(rot, Vector3(9.6, 0.05, 0.3), Vector3.ZERO, SOMBRE)
		p.rotation.y = i * PI * 0.5 + 0.5
	Construction.cylindre(rot, 0.28, 0.18, Vector3.ZERO, acc)


static func _avion_gros(n: Node3D, b: bool) -> void:
	var col := Color(0.95, 0.95, 0.92) if not b else Color(0.5, 0.56, 0.4)
	var acc := Color(0.2, 0.5, 0.85) if not b else Color(0.3, 0.34, 0.26)
	if b:
		Soute.visuel(n, col, acc)   # fuselage creux, rampe arrière praticable
	else:
		_tube(n, 7.0, -6.0, 1.5, col, 2.4)
		_cone_nez(n, -6.0, 2.4, 1.5, col, 2.4)
	if not b:
		_tube(n, 7.0, 10.0, 1.2, col, 2.9, 0.0, 0.25)
		_hublots(n, -3.5, 5.0, 2.4, 0.15, 1.5, 0.9)
	_verriere(n, Vector3(0, 2.75, -6.9), 0.9, Vector3(1.1, 0.7, 1.4))
	_aile(n, 11.0, 2.6, 0.35, 3.8, 0.0, 0.0, col)
	_aile(n, 11.0, 0.3, 0.37, 3.8, 1.3, 0.0, acc)
	for x: float in [-4.5, 4.5]:
		_tube(n, 2.2, -2.6, 0.7, col, 3.3, x)
		_helice(n, Vector3(x, 3.3, -2.8), 1.7, 3 if not b else 4)
		Construction.boite(n, Vector3(0.3, 0.8, 1.0), Vector3(x, 0.6, 0.0), GRIS)
	_derive(n, 3.6, 3.2, 3.0, 9.0, acc, 0.5)
	if not b:
		_aile(n, 3.4, 1.4, 0.16, 6.6, 9.2, 0.0, col)
	else:
		_aile(n, 3.4, 1.4, 0.16, 6.3, 9.8, 0.0, col)   # empennage en T, au-dessus de la rampe
	_roue(n, -1.3, 0.55, -3.0, 0.55)
	_roue(n, 1.3, 0.55, -3.0, 0.55)
	_roue(n, 0.0, 0.4, -5.4, 0.4)


static func _jet(n: Node3D, b: bool, l: float, r: float, reacteurs: int, trijet: bool) -> void:
	var col := Color(0.96, 0.96, 0.94) if not b else Color(0.2, 0.22, 0.26)
	var acc := Color(0.2, 0.5, 0.85) if not b else Color(0.88, 0.7, 0.25)
	var y := r + 0.9
	_tube(n, l * 0.5, -l * 0.5, r, col, y)
	_cone_nez(n, -l * 0.5, l * 0.18, r, col, y)
	_tube(n, l * 0.5, l * 0.5 + l * 0.2, r, col, y + r * 0.2, 0.0, r * 0.25)
	_verriere(n, Vector3(0, y + r * 0.45, -l * 0.5 - l * 0.02), r * 0.62, Vector3(0.9, 0.55, 1.6))
	_hublots(n, -l * 0.3, l * 0.35, y, r * 0.12, r, 1.3)
	_aile(n, l * 0.55, l * 0.12, 0.2, y - r * 0.5, l * 0.05, 0.4, col)
	for s: float in [-1.0, 1.0]:   # ailettes en bout d'aile
		Construction.boite(n, Vector3(0.1, l * 0.08, l * 0.07), Vector3(s * l * 0.55 * cos(0.4), y - r * 0.5 + l * 0.04, l * 0.05 + l * 0.55 * sin(0.4)), acc)
	_derive(n, l * 0.28, l * 0.16, y + r * 0.2, l * 0.5 + l * 0.12, acc, 0.5)
	_aile(n, l * 0.2, l * 0.09, 0.08, y + r * 0.2 + l * 0.27, l * 0.5 + l * 0.17, 0.2, col)
	for i in reacteurs:
		var s := -1.0 if i == 0 else 1.0
		_reacteur(n, s * (r + 0.55), y + r * 0.35, l * 0.5 + l * 0.04, 0.45 + r * 0.1, l * 0.18, acc)
	if trijet:
		_reacteur(n, 0.0, y + r + l * 0.12, l * 0.5 + l * 0.12, 0.5 + r * 0.1, l * 0.2, acc)
	_roue(n, -0.8, 0.3, -l * 0.3, 0.3)
	_roue(n, 0.8, 0.3, -l * 0.3, 0.3)
	_roue(n, -0.9, 0.3, l * 0.05, 0.3)
	_roue(n, 0.9, 0.3, l * 0.05, 0.3)


static func _jet_petit(n: Node3D, b: bool) -> void:
	_jet(n, b, 11.0, 0.9, 2, false)


static func _jet_moyen(n: Node3D, b: bool) -> void:
	_jet(n, b, 16.0, 1.1, 2, false)


static func _jet_gros(n: Node3D, b: bool) -> void:
	_jet(n, b, 24.0, 1.4, 2, b)


static func _chasseur(n: Node3D, b: bool) -> void:
	var col := Color(0.62, 0.66, 0.72) if not b else Color(0.28, 0.31, 0.36)
	var acc := Color(0.42, 0.46, 0.52) if not b else Color(0.17, 0.19, 0.22)
	var y := 1.4
	_tube(n, 5.0, -4.0, 0.62, col, y)
	_cone_nez(n, -4.0, 3.2, 0.62, col, y)
	_verriere(n, Vector3(0, y + 0.45, -2.0), 0.62, Vector3(0.85, 0.8, 2.3))
	if not b:   # aile delta + canards
		for s: float in [-1.0, 1.0]:
			var d := Construction.boite(n, Vector3(4.0, 0.1, 5.0), Vector3(s * 2.3, y - 0.2, 2.2), col)
			d.rotation.y = -s * 0.55
			var c := Construction.boite(n, Vector3(1.6, 0.08, 1.4), Vector3(s * 1.5, y + 0.15, -1.6), acc)
			c.rotation.y = -s * 0.5
	else:       # aile en flèche
		_aile(n, 4.8, 3.0, 0.1, y - 0.2, 1.8, 0.45, col)
		_aile(n, 2.4, 1.4, 0.08, y - 0.1, 4.8, 0.5, acc)
	for s: float in [-1.0, 1.0]:
		var f := Construction.boite(n, Vector3(0.1, 2.0, 1.8), Vector3(s * 0.6, y + 1.2, 4.2), acc)
		f.rotation.z = -s * 0.2
		Construction.boite(n, Vector3(0.8, 0.9, 2.2), Vector3(s * 0.85, y - 0.4, -0.2), acc)   # entrées d'air
		_reacteur(n, s * 0.32, y, 5.1, 0.3, 0.6, SOMBRE)
	_roue(n, -0.8, 0.28, 2.0, 0.28)
	_roue(n, 0.8, 0.28, 2.0, 0.28)
	_roue(n, 0.0, 0.25, -2.4, 0.25)


static func _gros_porteur(n: Node3D, b: bool) -> void:
	var col := Color(0.96, 0.96, 0.94)
	var acc := Color(0.2, 0.5, 0.85) if not b else Color(0.85, 0.28, 0.22)
	var r := 4.4   # fuselage plus haut : deux ponts bien visibles
	var y := r + 2.0
	_tube(n, 38.0, -38.0, r, col, y)
	_cone_nez(n, -38.0, 11.0, r, col, y)
	_tube(n, 38.0, 52.0, r, col, y + 1.2, 0.0, 0.8)
	Construction.sphere(n, r * 0.92, Vector3(0, y + 1.2, -27.0), col).scale = Vector3(0.82, 0.95, 3.6)   # bosse du pont supérieur
	_hublots(n, -33.0, 33.0, y, -0.2, r, 2.4)
	_hublots(n, -33.0, 33.0, y, 1.9, r, 2.4)
	_verriere(n, Vector3(0, y + 2.0, -41.0), 1.5, Vector3(1.3, 0.7, 1.2))
	_aile(n, 42.0, 11.5, 1.0, y - 1.8, 9.0, 0.55, col)
	for s: float in [-1.0, 1.0]:
		Construction.boite(n, Vector3(0.3, 4.4, 3.2), Vector3(s * 36.2, y - 1.0, 9.0 + 42.0 * sin(0.55)), acc)
		for x: float in [13.0, 28.0]:
			_reacteur(n, s * x, y - 3.8, 5.0 + x * 0.6, 2.0, 5.5, acc)
	_derive(n, 16.0, 13.0, y + 1.7, 43.0, acc, 0.9)
	_aile(n, 15.0, 6.5, 0.5, y + 0.4, 45.0, 0.5, col)
	for z: float in [-21.0, 9.0, 11.5]:
		for s: float in [-2.0, 2.0]:
			_roue(n, s * (1.5 if z < 0.0 else 3.4), 1.1, z, 1.1)
