class_name ChantierMaison
extends RefCounted
## Le chantier d'une maison, en coordonnées de la parcelle (voir ModelesMaisons) : barrières, engins (grue à tour,
## pelleteuse, camion-benne, toupie à béton), baraque, matériaux, ouvriers, et une maison qui sort de terre selon
## l'avancement : fouille, dalle, murs qui montent sous un échafaudage, charpente. Plus la maison est chère, plus il y
## a d'engins. Le chantier est reconstruit à chaque palier d'avancement (voir PALIERS), pas à chaque image.

const JAUNE := Color(0.96, 0.76, 0.1)
const ORANGE := Color(0.95, 0.45, 0.1)
const BETON := Color(0.72, 0.72, 0.7)
const TERRE := Color(0.4, 0.28, 0.18)
const PNEU := Color(0.12, 0.12, 0.14)
## Nombre de paliers d'avancement : le chantier change d'aspect à chacun.
const PALIERS := 20


## Palier (0 à PALIERS) d'une progression de 0 à 1.
static func palier(progression: float) -> int:
	return clampi(int(floor(progression * PALIERS)), 0, PALIERS)


## Construit le chantier de la maison « id » à l'avancement donné (0 à 1). « h » doit déjà être dans la scène.
static func construire(parent: Node3D, id: String, progression: float) -> Node3D:
	var h := Node3D.new()
	h.name = "Chantier"
	parent.add_child(h)
	var rang := DonneesMaisons.index(id)
	var g: Array = ModelesMaisons.GABARITS[id]
	var lx: float = g[0]
	var lz: float = g[1]
	var ht: float = g[2]
	var z0: float = g[3]
	var p := float(palier(progression)) / PALIERS
	_barrieres(h)
	# Les engins : la pelleteuse tout de suite, puis de plus en plus avec le prix de la maison
	pelleteuse(h, Vector3(-6.0 if lx < 18.0 else -8.0, 0.0, maxf(z0 - 3.5, 4.0)), 0.0, p < 0.5)
	baraque(h, Vector3(9.0, 0.0, 27.5))
	materiaux(h, Vector3(0.0, 0.0, 27.3))
	if rang >= 2:
		camion_benne(h, Vector3(8.5, 0.0, 4.5))
	if rang >= 3:
		grue(h, Vector3(-9.5, 0.0, 27.5), maxf(ht + 7.0, 11.0))
	if rang >= 5:
		toupie(h, Vector3(-9.0, 0.0, 6.0))
	_cones(h)
	# La maison qui sort de terre
	if p < 0.15:
		_b(h, Vector3(lx + 2.0, 0.05, lz + 2.0), Vector3(0, 0.04, z0 + lz * 0.5), TERRE)
		_b(h, Vector3(lx * 0.8, 0.02, lz * 0.8), Vector3(0, 0.07, z0 + lz * 0.5), TERRE.darkened(0.3))
	else:
		_b(h, Vector3(lx + 0.8, 0.3, lz + 0.8), Vector3(0, 0.15, z0 + lz * 0.5), BETON.darkened(0.1))
	if p >= 0.3:
		var hm := maxf(ht * clampf((p - 0.3) / 0.55, 0.06, 1.0), 0.4)
		_b(h, Vector3(lx, hm, lz), Vector3(0, 0.3 + hm * 0.5, z0 + lz * 0.5), BETON)
		var etages := int(hm / 3.0)
		for i in etages:   # les dalles des étages dépassent des murs
			_b(h, Vector3(lx + 0.3, 0.14, lz + 0.3), Vector3(0, 0.3 + (i + 1) * 3.0, z0 + lz * 0.5), BETON.darkened(0.15))
		_echafaudage(h, lx, lz, z0, hm + 1.5)
	if p >= 0.85:   # charpente
		var n := 6
		for i in n:
			_b(h, Vector3(0.14, 0.14, lz + 0.6), Vector3(-lx * 0.5 + i * lx / (n - 1), 0.3 + ht + 0.1, z0 + lz * 0.5), Palette.BOIS_CLAIR)
		_b(h, Vector3(lx + 0.4, 0.14, 0.14), Vector3(0, 0.3 + ht + 0.1, z0 + lz * 0.5), Palette.BOIS_CLAIR)
	# Ouvriers : un à trois, selon la maison
	var ouvriers := 1 + rang / 4
	for i in ouvriers:
		var o := Personnage.creer(h, Vector3(-2.0 + i * 3.0, 0.0, maxf(z0 - 2.0, 3.0)), "character-worker", h)
		o.rotation.y = 0.4 * (i + 1)
		o.set_meta("mobile", true)
	FusionDecor.fusionner(h)
	return h


# ----- Clôture, cônes, baraque, matériaux -----

## Barrières de chantier orange et blanches le long de la route, et casiers sur les côtés.
static func _barrieres(h: Node3D) -> void:
	for i in 11:
		var c := ORANGE if i % 2 == 0 else Color.WHITE
		_b(h, Vector3(2.0, 0.9, 0.08), Vector3(-10.0 + i * 2.0, 0.85, 0.6), c)
		_b(h, Vector3(0.1, 1.0, 0.1), Vector3(-11.0 + i * 2.0, 0.5, 0.6), Palette.METAL)
	for x: float in [-11.5, 11.5]:
		for i in 6:
			_b(h, Vector3(0.08, 0.9, 2.0), Vector3(x, 0.85, 3.0 + i * 4.8), ORANGE if i % 2 == 0 else Color.WHITE)


static func _cones(h: Node3D) -> void:
	for i in 5:
		Construction.cylindre(h, 0.22, 0.6, Vector3(-8.0 + i * 4.0, 0.3, 1.6), ORANGE, 0.03)
		Construction.cylindre(h, 0.14, 0.12, Vector3(-8.0 + i * 4.0, 0.4, 1.6), Color.WHITE, 0.12)


## Baraque de chantier bleue avec sa fenêtre.
static func baraque(h: Node3D, pos: Vector3) -> void:
	var b := Node3D.new()
	b.position = pos
	h.add_child(b)
	_b(b, Vector3(3.2, 2.4, 2.2), Vector3(0, 1.2, 0), Color(0.25, 0.45, 0.75))
	_b(b, Vector3(3.4, 0.15, 2.4), Vector3(0, 2.45, 0), Color(0.85, 0.85, 0.88))
	_b(b, Vector3(1.0, 0.8, 0.08), Vector3(-0.8, 1.5, -1.12), ModelesMaisons.VERRE)
	_b(b, Vector3(0.8, 1.9, 0.08), Vector3(0.9, 0.95, -1.12), Color(0.9, 0.9, 0.92))
	Construction.collision_boite(b, Vector3(3.2, 2.4, 2.2), Vector3(0, 1.2, 0))


## Briques sur palette, tas de sable, tuyaux, sacs de ciment.
static func materiaux(h: Node3D, pos: Vector3) -> void:
	var m := Node3D.new()
	m.position = pos
	h.add_child(m)
	_b(m, Vector3(1.6, 0.15, 1.2), Vector3(4.5, 0.08, 0), Palette.BOIS)
	for i in 3:
		_b(m, Vector3(1.4, 0.3, 1.0), Vector3(4.5, 0.3 + i * 0.3, 0), ModelesMaisons.BRIQUE)
	Construction.cylindre(m, 1.5, 1.3, Vector3(0.0, 0.65, 0), Color(0.85, 0.75, 0.5), 0.1)
	for i in 4:
		var t := Construction.cylindre(m, 0.18, 3.0, Vector3(-4.0, 0.2 + (i % 2) * 0.36, (i / 2) * 0.4 - 0.2), Color(0.55, 0.57, 0.62))
		t.rotation_degrees.z = 90.0
	for i in 3:
		_b(m, Vector3(0.8, 0.2, 0.5), Vector3(-2.2, 0.1 + i * 0.2, 0.9), Color(0.75, 0.75, 0.78))


# ----- Échafaudage -----

static func _echafaudage(h: Node3D, lx: float, lz: float, z0: float, haut: float) -> void:
	var z := z0 - 0.9
	var n := int(lx / 2.5) + 1
	var pas := (lx + 1.0) / maxf(n - 1, 1)
	for i in n:
		_b(h, Vector3(0.08, haut, 0.08), Vector3(-lx * 0.5 - 0.5 + i * pas, haut * 0.5, z), Palette.METAL)
		_b(h, Vector3(0.08, haut, 0.08), Vector3(-lx * 0.5 - 0.5 + i * pas, haut * 0.5, z + 0.8), Palette.METAL)
	var niveaux := maxi(int(haut / 2.0), 1)
	for k in niveaux:
		var y := 1.0 + k * 2.0
		_b(h, Vector3(lx + 1.2, 0.06, 0.9), Vector3(0, y, z + 0.4), Palette.BOIS_CLAIR)
		_b(h, Vector3(lx + 1.2, 0.05, 0.05), Vector3(0, y + 0.9, z), Palette.METAL)
	for s: float in [-1.0, 1.0]:   # une diagonale de chaque côté
		var d := _b(h, Vector3(0.05, haut * 1.05, 0.05), Vector3(s * (lx * 0.5 + 0.5), haut * 0.5, z + 0.4), Palette.METAL)
		d.rotation.x = 0.0


# ----- Engins -----

## Pelleteuse jaune : chenilles, cabine, bras articulé qui creuse (si « active »).
static func pelleteuse(h: Node3D, pos: Vector3, lacet: float, active: bool) -> void:
	var e := Node3D.new()
	e.position = pos
	e.rotation.y = lacet
	h.add_child(e)
	for x: float in [-1.15, 1.15]:
		_b(e, Vector3(0.9, 0.7, 3.4), Vector3(x, 0.35, 0), PNEU)
		_b(e, Vector3(0.7, 0.2, 3.0), Vector3(x, 0.8, 0), Palette.METAL)
	_b(e, Vector3(2.8, 0.7, 3.0), Vector3(0, 1.15, 0), JAUNE)
	_b(e, Vector3(1.5, 1.7, 1.5), Vector3(0.45, 2.2, -0.6), JAUNE)
	_b(e, Vector3(1.3, 0.9, 0.06), Vector3(0.45, 2.3, 0.18), ModelesMaisons.VERRE)
	_b(e, Vector3(1.9, 0.9, 0.9), Vector3(0, 1.7, -1.1), Palette.METAL)
	# Bras : la flèche, le balancier et le godet tournent chacun autour de leur articulation
	var fleche := Node3D.new()
	fleche.set_meta("mobile", true)
	fleche.position = Vector3(-0.5, 1.6, 0.9)
	fleche.rotation_degrees.x = -35.0
	e.add_child(fleche)
	_b(fleche, Vector3(0.4, 0.4, 3.4), Vector3(0, 0, 1.7), JAUNE)
	var balancier := Node3D.new()
	balancier.position = Vector3(0, 0, 3.4)
	balancier.rotation_degrees.x = 60.0
	fleche.add_child(balancier)
	_b(balancier, Vector3(0.3, 0.3, 2.4), Vector3(0, 0, 1.2), JAUNE.darkened(0.1))
	var godet := Node3D.new()
	godet.position = Vector3(0, 0, 2.4)
	godet.rotation_degrees.x = 40.0
	balancier.add_child(godet)
	_b(godet, Vector3(0.9, 0.7, 0.8), Vector3(0, 0.2, 0.2), Palette.METAL)
	if active and e.is_inside_tree():
		var tw := fleche.create_tween().set_loops()
		tw.tween_property(fleche, "rotation_degrees:x", -15.0, 2.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(fleche, "rotation_degrees:x", -45.0, 2.4).set_trans(Tween.TRANS_SINE)
		var tw2 := balancier.create_tween().set_loops()
		tw2.tween_property(balancier, "rotation_degrees:x", 85.0, 2.4).set_trans(Tween.TRANS_SINE)
		tw2.tween_property(balancier, "rotation_degrees:x", 45.0, 2.4).set_trans(Tween.TRANS_SINE)
	Construction.collision_boite(e, Vector3(2.8, 2.6, 3.4), Vector3(0, 1.3, 0))


## Camion-benne orange.
static func camion_benne(h: Node3D, pos: Vector3) -> void:
	var c := Node3D.new()
	c.position = pos
	h.add_child(c)
	_b(c, Vector3(2.2, 0.4, 5.6), Vector3(0, 0.75, 0), PNEU)
	_b(c, Vector3(2.2, 1.7, 1.6), Vector3(0, 1.75, 2.0), ORANGE)
	_b(c, Vector3(1.9, 0.7, 0.06), Vector3(0, 2.0, 2.82), ModelesMaisons.VERRE)
	_b(c, Vector3(2.3, 1.3, 3.6), Vector3(0, 1.75, -0.8), ORANGE.darkened(0.15))
	_b(c, Vector3(2.0, 0.2, 3.3), Vector3(0, 2.45, -0.8), TERRE)
	for z: float in [-1.8, -0.4, 2.0]:
		for x: float in [-1.15, 1.15]:
			var r := Construction.cylindre(c, 0.5, 0.35, Vector3(x, 0.5, z), PNEU)
			r.rotation_degrees.z = 90.0
	Construction.collision_boite(c, Vector3(2.4, 2.8, 5.6), Vector3(0, 1.4, 0))


## Toupie à béton : le tambour tourne.
static func toupie(h: Node3D, pos: Vector3) -> void:
	var c := Node3D.new()
	c.position = pos
	h.add_child(c)
	_b(c, Vector3(2.2, 0.4, 6.0), Vector3(0, 0.75, 0), PNEU)
	_b(c, Vector3(2.2, 1.7, 1.6), Vector3(0, 1.75, 2.2), Color(0.95, 0.95, 0.95))
	_b(c, Vector3(1.9, 0.7, 0.06), Vector3(0, 2.0, 3.02), ModelesMaisons.VERRE)
	for z: float in [-2.0, -0.6, 2.2]:
		for x: float in [-1.15, 1.15]:
			var r := Construction.cylindre(c, 0.5, 0.35, Vector3(x, 0.5, z), PNEU)
			r.rotation_degrees.z = 90.0
	var pivot := Node3D.new()
	pivot.position = Vector3(0, 2.3, -0.9)
	pivot.rotation_degrees.x = -75.0
	c.add_child(pivot)
	var tambour := Node3D.new()
	tambour.set_meta("mobile", true)
	pivot.add_child(tambour)
	Construction.cylindre(tambour, 1.2, 3.8, Vector3.ZERO, Color(0.9, 0.9, 0.92), 0.6)
	for k in 4:
		var a := TAU * k / 4.0
		_b(tambour, Vector3(0.14, 3.6, 0.14), Vector3(cos(a) * 1.0, 0.0, sin(a) * 1.0), ORANGE)
	FusionDecor.fusionner(tambour)
	if c.is_inside_tree():
		tambour.create_tween().set_loops().tween_property(tambour, "rotation:y", TAU, 5.0).from(0.0)
	Construction.collision_boite(c, Vector3(2.4, 3.0, 6.0), Vector3(0, 1.5, 0))


## Grue à tour : le mât, la flèche qui tourne lentement, le contrepoids, un bloc de béton au crochet.
static func grue(h: Node3D, pos: Vector3, hauteur: float) -> void:
	var g := Node3D.new()
	g.position = pos
	h.add_child(g)
	_b(g, Vector3(2.2, 0.5, 2.2), Vector3(0, 0.25, 0), BETON.darkened(0.15))
	_b(g, Vector3(0.7, hauteur, 0.7), Vector3(0, hauteur * 0.5, 0), JAUNE)
	for k in int(hauteur / 2.0):   # croisillons du mât
		_b(g, Vector3(0.9, 0.1, 0.9), Vector3(0, 1.0 + k * 2.0, 0), JAUNE.darkened(0.25))
	Construction.collision_boite(g, Vector3(1.0, hauteur, 1.0), Vector3(0, hauteur * 0.5, 0))
	var tete := Node3D.new()
	tete.set_meta("mobile", true)
	tete.position = Vector3(0, hauteur, 0)
	g.add_child(tete)
	_b(tete, Vector3(0.9, 0.9, 0.9), Vector3(0, 0.45, 0), JAUNE)
	_b(tete, Vector3(15.0, 0.5, 0.5), Vector3(4.5, 1.2, 0), JAUNE)
	_b(tete, Vector3(5.0, 0.4, 0.4), Vector3(-3.5, 1.2, 0), JAUNE)
	_b(tete, Vector3(1.6, 1.2, 1.6), Vector3(-5.5, 0.5, 0), BETON.darkened(0.3))
	_b(tete, Vector3(1.0, 1.2, 1.0), Vector3(0.9, 1.2, 0), Color(0.25, 0.45, 0.75))
	_b(tete, Vector3(0.04, 0.04, 0.04), Vector3(7.0, 0.5, 0), PNEU)
	_b(tete, Vector3(0.05, 5.0, 0.05), Vector3(7.0, -1.3, 0), PNEU)
	_b(tete, Vector3(1.5, 0.8, 1.5), Vector3(7.0, -4.2, 0), BETON)
	FusionDecor.fusionner(tete)
	if g.is_inside_tree():
		tete.create_tween().set_loops().tween_property(tete, "rotation:y", TAU, 90.0).from(0.0)


static func _b(parent: Node3D, taille: Vector3, pos: Vector3, c: Color, emission: float = 0.0) -> MeshInstance3D:
	return Construction.boite(parent, taille, pos, c, emission)
