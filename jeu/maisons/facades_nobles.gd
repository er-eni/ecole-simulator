class_name FacadesNobles
extends RefCounted
## L'architecture du château et du palace, posée autour de leur intérieur (InterieurMaison) : façades ordonnées en
## travées (les vraies fenêtres et des baies assorties entre elles), corniches, toits, et jardin à la française.
## Coordonnées de la parcelle (voir ModelesMaisons) : la façade est à z = z0 et regarde vers -z.

const PIERRE := Color(0.72, 0.67, 0.57)        # encadrements et soubassement du château
const ARDOISE := Color(0.22, 0.27, 0.38)
const ROUGE := Color(0.66, 0.12, 0.16)
const BLANC := Color(0.98, 0.97, 0.94)
const ASSISE := Color(0.82, 0.78, 0.69)        # joints du rez-de-chaussée du palace
const OR := Color(0.9, 0.72, 0.26)
const FER := Color(0.12, 0.12, 0.14)
const BUIS := Color(0.16, 0.42, 0.2)
## Face extérieure des murs : à 0,1 m en dehors de l'emprise de l'intérieur.
const PAREMENT := 0.1
## Fenêtres (voir InterieurMaison._mur) : 1,8 x 1,3, à 1,05 du plancher.
const BAIE_L := 1.8
const BAIE_H := 1.3
const APPUI := 1.05
const SOL := 0.06
## L'héliport du palace : centre (x) et rayon de l'aire d'atterrissage, sur le toit-terrasse.
const HELIPORT_X := 8.6
const HELIPORT_R := 4.4


## Les quatre façades : chacune un repère dont l'origine est le milieu du mur au sol, +x le long du mur et -z
## vers l'extérieur. Renvoie [{noeud, longueur, vraies: [x des vraies fenêtres]}] dans l'ordre devant, fond, gauche, droite.
static func _faces(h: Node3D, w: float, d: float, z0: float, ecart_devant: float) -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	var donnees := [
		[Vector3(0, 0, z0 - PAREMENT), 0.0, w, ecart_devant],
		[Vector3(0, 0, z0 + d + PAREMENT), PI, w, w * 0.28],
		[Vector3(-w * 0.5 - PAREMENT, 0, z0 + d * 0.5), PI * 0.5, d, d * 0.25],
		[Vector3(w * 0.5 + PAREMENT, 0, z0 + d * 0.5), -PI * 0.5, d, d * 0.25],
	]
	for f: Array in donnees:
		var n := Node3D.new()
		n.position = f[0]
		n.rotation.y = f[1]
		h.add_child(n)
		faces.append({"noeud": n, "longueur": float(f[2]), "vraies": [-float(f[3]), float(f[3])]})
	return faces


## Encadrement de pierre autour d'une baie ; « feinte » : avec sa vitre (là où il n'y a pas de vraie fenêtre).
static func _baie(face: Node3D, x: float, y: float, cadre: Color, feinte: bool) -> void:
	var cy := y + APPUI + BAIE_H * 0.5
	if feinte:
		Construction.vitre(face, Vector3(BAIE_L, BAIE_H, 0.05), Vector3(x, cy, -0.02), true)
		Construction.boite(face, Vector3(0.07, BAIE_H, 0.06), Vector3(x, cy, -0.05), BLANC)
		Construction.boite(face, Vector3(BAIE_L, 0.06, 0.06), Vector3(x, cy + 0.2, -0.05), BLANC)
	for s: float in [-1.0, 1.0]:
		Construction.boite(face, Vector3(0.18, BAIE_H + 0.1, 0.12), Vector3(x + s * (BAIE_L * 0.5 + 0.09), cy, -0.04), cadre)
	Construction.boite(face, Vector3(BAIE_L + 0.56, 0.2, 0.2), Vector3(x, cy + BAIE_H * 0.5 + 0.14, -0.08), cadre)
	Construction.boite(face, Vector3(BAIE_L + 0.46, 0.12, 0.26), Vector3(x, cy - BAIE_H * 0.5 - 0.08, -0.1), cadre)


## Un bandeau saillant sur les quatre façades, à la hauteur y.
static func _bandeau(h: Node3D, w: float, d: float, z0: float, y: float, ht: float, saillie: float, c: Color) -> void:
	var e := PAREMENT + saillie
	for z: float in [z0 - e * 0.5, z0 + d + e * 0.5]:
		Construction.boite(h, Vector3(w + e * 2.0, ht, e), Vector3(0, y, z), c)
	for s: float in [-1.0, 1.0]:
		Construction.boite(h, Vector3(e, ht, d), Vector3(s * (w * 0.5 + e * 0.5), y, z0 + d * 0.5), c)


## Le soubassement : plus sombre, interrompu devant la porte.
static func _soubassement(h: Node3D, w: float, d: float, z0: float, c: Color) -> void:
	var e := PAREMENT + 0.1
	var demi := w * 0.5 + e
	for s: float in [-1.0, 1.0]:
		Construction.boite(h, Vector3(demi - 1.1, 0.7, e), Vector3(s * (1.1 + (demi - 1.1) * 0.5), 0.41, z0 - e * 0.5), c)
		Construction.boite(h, Vector3(e, 0.7, d), Vector3(s * (w * 0.5 + e * 0.5), 0.41, z0 + d * 0.5), c)
	Construction.boite(h, Vector3(demi * 2.0, 0.7, e), Vector3(0, 0.41, z0 + d + e * 0.5), c)


## Toit « à la française » : quatre pans raides qui montent d'une base lx x lz à un faîte hx x hz.
static func _croupe(h: Node3D, pos: Vector3, lx: float, lz: float, hx: float, hz: float, haut: float, c: Color) -> void:
	var bas: Array[Vector3] = [Vector3(-lx, 0, -lz) * 0.5, Vector3(lx, 0, -lz) * 0.5, Vector3(lx, 0, lz) * 0.5, Vector3(-lx, 0, lz) * 0.5]
	var faite: Array[Vector3] = []
	for p: Vector3 in [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]:
		faite.append(p * 0.5 + Vector3(0, haut, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centre := Vector3(0, haut * 0.3, 0)
	var quads: Array = [[bas[0], bas[1], faite[1], faite[0]], [bas[1], bas[2], faite[2], faite[1]], [bas[2], bas[3], faite[3], faite[2]],
		[bas[3], bas[0], faite[0], faite[3]], [faite[0], faite[1], faite[2], faite[3]], [bas[0], bas[1], bas[2], bas[3]]]
	for q: Array in quads:
		var milieu: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
		var premier: Vector3 = q[0]
		var normale: Vector3 = ((q[1] as Vector3) - premier).cross((q[3] as Vector3) - premier).normalized()
		if normale.dot(milieu - centre) < 0.0:
			normale = -normale
		ModelesMaisons._tri(st, q[0], q[1], q[2], normale)
		ModelesMaisons._tri(st, q[0], q[2], q[3], normale)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Construction.materiau(c)
	mi.position = pos
	h.add_child(mi)


static func _boule(h: Node3D, pos: Vector3, rayon: float, c: Color) -> void:
	Construction.sphere(h, rayon, pos, c)


## If taillé en cône dans son bac.
static func _if_taille(h: Node3D, x: float, z: float, ht: float) -> void:
	Construction.boite(h, Vector3(0.7, 0.45, 0.7), Vector3(x, 0.27, z), PIERRE)
	Construction.cylindre(h, 0.5, ht, Vector3(x, 0.45 + ht * 0.5, z), BUIS, 0.03)


## Parterre : une bordure de buis et des fleurs.
static func _parterre(h: Node3D, x: float, z: float, l: float, p: float, fleurs: Color) -> void:
	Construction.boite(h, Vector3(l, 0.22, p), Vector3(x, 0.14, z), BUIS)
	Construction.boite(h, Vector3(l - 0.5, 0.1, p - 0.5), Vector3(x, 0.28, z), fleurs)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_boule(h, Vector3(x + sx * (l * 0.5 - 0.2), 0.42, z + sz * (p * 0.5 - 0.2)), 0.24, BUIS)


# ----- Le château -----

static func chateau(h: Node3D, w: float, d: float, z0: float, haut: float, mur: Color) -> void:
	var sommet := haut + SOL
	var milieu_z := z0 + d * 0.5
	# Travées : les deux vraies fenêtres, une baie au milieu de chaque côté et une au centre aux étages.
	var faces := _faces(h, w, d, z0, w * 0.3)
	for i in faces.size():
		var f := faces[i]
		var vraies: Array = f["vraies"]
		var e := absf(float(vraies[1]))
		for k in 3:
			var y := SOL + k * InterieurMaison.NIVEAU
			for x: float in vraies:
				_baie(f["noeud"], x, y, PIERRE, false)
			if i < 2:
				for x: float in [-e * 0.5, e * 0.5]:
					_baie(f["noeud"], x, y, PIERRE, true)
			if k > 0:
				_baie(f["noeud"], 0.0, y, PIERRE, true)
	_soubassement(h, w, d, z0, PIERRE.darkened(0.25))
	for k in [1, 2]:
		_bandeau(h, w, d, z0, SOL + k * InterieurMaison.NIVEAU + 0.02, 0.22, 0.08, PIERRE)
	_bandeau(h, w, d, z0, sommet - 0.1, 0.4, 0.3, PIERRE)

	# Grand toit d'ardoise, crête de faîtage et épis dorés
	_croupe(h, Vector3(0, sommet + 0.08, milieu_z), w + 0.7, d + 0.7, w * 0.55, 0.3, 5.0, ARDOISE)
	Construction.boite(h, Vector3(w * 0.55, 0.18, 0.2), Vector3(0, sommet + 5.15, milieu_z), FER)
	for s: float in [-1.0, 1.0]:
		var bout := Vector3(s * w * 0.275, sommet + 5.2, milieu_z)
		Construction.cylindre(h, 0.07, 1.1, bout + Vector3(0, 0.45, 0), OR)
		_boule(h, bout + Vector3(0, 1.05, 0), 0.18, OR)
		# Hautes souches de cheminée, de part et d'autre
		Construction.boite(h, Vector3(1.0, 4.6, 0.8), Vector3(s * w * 0.37, sommet + 2.4, milieu_z), PIERRE)
		Construction.boite(h, Vector3(1.2, 0.3, 1.0), Vector3(s * w * 0.37, sommet + 4.75, milieu_z), PIERRE.darkened(0.2))
	# Lucarnes à fronton sur le pan de devant
	for x: float in [-w * 0.24, 0.0, w * 0.24]:
		var grande := x == 0.0
		var l := 2.2 if grande else 1.3
		var ht := 2.4 if grande else 1.5
		var z := z0 + 0.45
		Construction.boite(h, Vector3(l, ht, 1.4), Vector3(x, sommet + ht * 0.5, z + 0.4), mur)
		ModelesMaisons._prisme(h, Vector3(x, sommet + ht, z + 0.4), l + 0.3, 1.6, 0.9 if grande else 0.65, ARDOISE, true)
		if not grande:
			Construction.vitre(h, Vector3(l - 0.45, ht - 0.55, 0.05), Vector3(x, sommet + ht * 0.55, z - 0.32), true)
	# L'horloge de la lucarne centrale
	var cadran := Vector3(0, sommet + 1.35, z0 + 0.12)
	var disque := Construction.cylindre(h, 0.75, 0.08, cadran, OR)
	disque.rotation.x = PI * 0.5
	var blanc := Construction.cylindre(h, 0.62, 0.1, cadran + Vector3(0, 0, -0.01), BLANC)
	blanc.rotation.x = PI * 0.5
	Construction.boite(h, Vector3(0.07, 0.45, 0.02), cadran + Vector3(0, 0.2, -0.08), FER)
	Construction.boite(h, Vector3(0.32, 0.07, 0.02), cadran + Vector3(0.14, 0, -0.08), FER)

	# Quatre tours rondes, juste détachées des angles (rien ne dépasse dans les pièces)
	const DECALAGE := 1.05
	const RAYON := 1.45
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			var p := Vector3(s * (w * 0.5 + DECALAGE), 0.0, milieu_z + t * (d * 0.5 + DECALAGE))
			var ht := sommet + 1.4
			Construction.cylindre(h, RAYON, ht, p + Vector3(0, ht * 0.5, 0), mur)
			Construction.cylindre(h, RAYON + 0.12, 0.8, p + Vector3(0, 0.4, 0), PIERRE.darkened(0.25))
			for k in [1, 2]:
				Construction.cylindre(h, RAYON + 0.08, 0.22, p + Vector3(0, SOL + k * InterieurMaison.NIVEAU, 0), PIERRE)
			Construction.cylindre(h, RAYON + 0.22, 0.5, p + Vector3(0, ht, 0), PIERRE)
			Construction.cylindre(h, RAYON + 0.3, 4.6, p + Vector3(0, ht + 2.55, 0), ARDOISE, 0.02)
			Construction.cylindre(h, 0.05, 0.9, p + Vector3(0, ht + 5.2, 0), OR)
			_boule(h, p + Vector3(0, ht + 5.7, 0), 0.14, OR)
			if t < 0.0:
				for k in 3:
					Construction.vitre(h, Vector3(0.6, 1.2, 0.05), p + Vector3(0, SOL + k * InterieurMaison.NIVEAU + 1.7, -RAYON - 0.01), true)

	# Portail : pilastres, fronton armorié, perron, bannières
	var devant := z0 - PAREMENT
	for s: float in [-1.0, 1.0]:
		Construction.boite(h, Vector3(0.42, 2.9, 0.35), Vector3(s * 1.15, 1.45, devant - 0.12), PIERRE)
		_boule(h, Vector3(s * 1.15, 3.95, devant - 0.2), 0.2, PIERRE)
		# Bannières entre la travée du milieu et les baies voisines
		Construction.boite(h, Vector3(1.0, 0.08, 0.1), Vector3(s * w * 0.075, sommet - 1.0, devant - 0.3), OR)
		Construction.boite(h, Vector3(0.8, 3.6, 0.05), Vector3(s * w * 0.075, sommet - 2.85, devant - 0.3), ROUGE)
		Construction.boite(h, Vector3(0.4, 0.4, 0.07), Vector3(s * w * 0.075, sommet - 2.2, devant - 0.3), OR)
	Construction.boite(h, Vector3(2.9, 0.34, 0.4), Vector3(0, 3.05, devant - 0.14), PIERRE)
	ModelesMaisons._prisme(h, Vector3(0, 3.22, devant - 0.14), 2.9, 0.4, 0.75, PIERRE, true)
	var ecu := Construction.cylindre(h, 0.24, 0.08, Vector3(0, 3.5, devant - 0.36), ROUGE)
	ecu.rotation.x = PI * 0.5
	for k in 3:
		Construction.boite(h, Vector3(3.4 + k * 0.8, 0.06, 0.55), Vector3(0, 0.11 - k * 0.025, z0 - 0.55 - k * 0.55), PIERRE)

	# Jardin à la française, muret et piliers d'entrée
	for s: float in [-1.0, 1.0]:
		_parterre(h, s * 6.4, 3.6, 5.6, 3.0, ROUGE if s < 0.0 else Color(0.93, 0.79, 0.3))
		for z: float in [2.2, 4.4]:
			_if_taille(h, s * 2.4, z, 1.7)
		var demi := DonneesMaisons.LARGEUR * 0.5 - 0.5
		Construction.boite(h, Vector3(demi - 2.2, 0.7, 0.35), Vector3(s * (2.2 + (demi - 2.2) * 0.5), 0.35, 0.9), PIERRE)
		Construction.boite(h, Vector3(demi - 2.2, 0.12, 0.45), Vector3(s * (2.2 + (demi - 2.2) * 0.5), 0.76, 0.9), PIERRE.darkened(0.2))
		Construction.boite(h, Vector3(0.7, 2.0, 0.7), Vector3(s * 2.0, 1.0, 0.9), PIERRE)
		_boule(h, Vector3(s * 2.0, 2.3, 0.9), 0.33, PIERRE)
		ModelesMaisons._arbre(h, s * 12.4, 2.8, 0.8)
		ModelesMaisons._arbre(h, s * 11.0, z0 + d + 4.0, 1.3)
	# Aire d'atterrissage dans le jardin du fond, pour l'hélicoptère (gratuite, comme celle du palace sur son toit).
	_heliport(h, Vector3(0, SOL + 0.02, z0 + d + 4.0))


# ----- Le palace -----

static func palais(h: Node3D, w: float, d: float, z0: float, haut: float, mur: Color) -> void:
	var sommet := haut + SOL
	var milieu_z := z0 + d * 0.5
	var devant := z0 - PAREMENT
	# Travées régulières : les vraies fenêtres et des baies assorties.
	var faces := _faces(h, w, d, z0, w * 0.3)
	for i in faces.size():
		var f := faces[i]
		var vraies: Array = f["vraies"]
		var e := absf(float(vraies[1]))
		for k in 3:
			var y := SOL + k * InterieurMaison.NIVEAU
			for x: float in vraies:
				_baie(f["noeud"], x, y, BLANC, false)
			if i < 2:
				for x: float in [-e - 3.45, -e * 0.5, e * 0.5, e + 3.45]:
					_baie(f["noeud"], x, y, BLANC, true)
			if k > 0 or i >= 2:
				_baie(f["noeud"], 0.0, y, BLANC, true)
	# Rez-de-chaussée en pierre de taille : joints horizontaux entre les baies
	_soubassement(h, w, d, z0, ASSISE.darkened(0.15))
	for y: float in [0.95, 2.55, 2.95]:
		for s: float in [-1.0, 1.0]:
			Construction.boite(h, Vector3(w * 0.5 - 1.1, 0.06, 0.03), Vector3(s * (1.1 + (w * 0.5 - 1.1) * 0.5), y, devant - 0.015), ASSISE)
	_bandeau(h, w, d, z0, SOL + InterieurMaison.NIVEAU + 0.02, 0.3, 0.14, BLANC)
	_bandeau(h, w, d, z0, SOL + InterieurMaison.NIVEAU * 2.0 + 0.02, 0.18, 0.06, BLANC)
	_bandeau(h, w, d, z0, sommet - 0.12, 0.42, 0.36, BLANC)
	_bandeau(h, w, d, z0, sommet - 0.38, 0.09, 0.4, OR)

	# Toit en terrasse et sa balustrade
	_terrasse(h, w, d, milieu_z, sommet)
	var bx := w * 0.5 + 0.25
	var bz := d * 0.5 + 0.25
	for z: float in [milieu_z - bz, milieu_z + bz]:
		Construction.boite(h, Vector3(bx * 2.0, 0.14, 0.22), Vector3(0, sommet + 1.0, z), BLANC)
		for i in int(bx * 2.0 / 0.7) + 1:
			Construction.cylindre(h, 0.09, 0.72, Vector3(-bx + i * 0.7, sommet + 0.6, z), BLANC)
	for x: float in [-bx, bx]:
		Construction.boite(h, Vector3(0.22, 0.14, bz * 2.0), Vector3(x, sommet + 1.0, milieu_z), BLANC)
		for i in int(bz * 2.0 / 0.7) + 1:
			Construction.cylindre(h, 0.09, 0.72, Vector3(x, sommet + 0.6, milieu_z - bz + i * 0.7), BLANC)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var coin := Vector3(sx * bx, sommet, milieu_z + sz * bz)
			Construction.boite(h, Vector3(0.6, 1.2, 0.6), coin + Vector3(0, 0.6, 0), BLANC)
			Construction.cylindre(h, 0.16, 0.5, coin + Vector3(0, 1.45, 0), OR, 0.34)
			_boule(h, coin + Vector3(0, 1.85, 0), 0.2, OR)

	# Garde-corps : on ne tombe pas du toit ; le dôme est un obstacle rond.
	for z: float in [milieu_z - bz, milieu_z + bz]:
		Construction.collision_boite(h, Vector3(bx * 2.0, 1.1, 0.3), Vector3(0, sommet + 0.6, z))
	for x: float in [-bx, bx]:
		Construction.collision_boite(h, Vector3(0.3, 1.1, bz * 2.0), Vector3(x, sommet + 0.6, milieu_z))
	_heliport(h, Vector3(HELIPORT_X, sommet + 0.04, milieu_z))

	# Le dôme : tambour à fenêtres, coupole d'ardoise bleue à côtes dorées, lanternon
	var base := Vector3(0, sommet + 0.04, milieu_z)
	const R := 3.6
	const TAMBOUR := 3.4
	Construction.cylindre(h, R, TAMBOUR, base + Vector3(0, TAMBOUR * 0.5, 0), mur)
	var corps := StaticBody3D.new()
	corps.collision_layer = Construction.COUCHE_MONDE
	corps.collision_mask = 0
	corps.position = base + Vector3(0, TAMBOUR * 0.5, 0)
	var forme := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = R + 0.3
	cyl.height = TAMBOUR
	forme.shape = cyl
	corps.add_child(forme)
	h.add_child(corps)
	Construction.cylindre(h, R + 0.3, 0.3, base + Vector3(0, TAMBOUR, 0), BLANC)
	for k in 12:
		var a := TAU * k / 12.0
		var socle := Node3D.new()
		socle.position = base + Vector3(sin(a) * R, 0, cos(a) * R)
		socle.rotation.y = a + PI
		h.add_child(socle)
		Construction.vitre(socle, Vector3(0.75, 1.4, 0.06), Vector3(0, 1.3, -0.04), true)
		Construction.boite(socle, Vector3(0.2, TAMBOUR - 0.3, 0.2), Vector3(0.93, TAMBOUR * 0.5, -0.02), BLANC)
	var coupole := Construction.sphere(h, R - 0.15, base + Vector3(0, TAMBOUR, 0), Color(0.3, 0.42, 0.56))
	coupole.scale = Vector3(1.0, 0.9, 1.0)
	var rayon_coupole := R - 0.15
	for k in 8:
		var a := TAU * k / 8.0
		for j in 6:
			var phi0 := PI * 0.5 * j / 6.0
			var phi1 := PI * 0.5 * (j + 1) / 6.0
			var p0 := Vector3(sin(a) * cos(phi0), sin(phi0) * 0.9, cos(a) * cos(phi0)) * rayon_coupole
			var p1 := Vector3(sin(a) * cos(phi1), sin(phi1) * 0.9, cos(a) * cos(phi1)) * rayon_coupole
			var cote := Construction.boite(h, Vector3(0.14, 0.14, p0.distance_to(p1) + 0.08), base + Vector3(0, TAMBOUR, 0) + (p0 + p1) * 0.51, OR)
			cote.basis = Basis.looking_at(p1 - p0, ((p0 + p1) * 0.5).normalized())
	var cime := base + Vector3(0, TAMBOUR + rayon_coupole * 0.9, 0)
	Construction.cylindre(h, 0.7, 1.0, cime + Vector3(0, 0.3, 0), BLANC)
	Construction.cylindre(h, 0.95, 0.9, cime + Vector3(0, 1.25, 0), OR, 0.05)
	Construction.cylindre(h, 0.06, 1.2, cime + Vector3(0, 2.2, 0), OR)
	_boule(h, cime + Vector3(0, 2.8, 0), 0.22, OR)

	# Portique : quatre colonnes colossales entre les baies, entablement et fronton
	var z_colonnes := z0 - 1.7
	var colonnes: Array[float] = [-w * 0.3 + 2.03, -2.02, 2.02, w * 0.3 - 2.03]
	for x: float in colonnes:
		Construction.boite(h, Vector3(0.85, 0.35, 0.85), Vector3(x, 0.2, z_colonnes), BLANC)
		Construction.cylindre(h, 0.34, sommet - 1.05, Vector3(x, 0.35 + (sommet - 1.05) * 0.5, z_colonnes), BLANC, 0.28)
		Construction.boite(h, Vector3(0.8, 0.3, 0.8), Vector3(x, sommet - 0.55, z_colonnes), OR)
	var large := colonnes[3] * 2.0 + 1.3
	var profond := z0 - z_colonnes + 0.5
	Construction.boite(h, Vector3(large, 0.55, profond), Vector3(0, sommet - 0.12, z0 - profond * 0.5), BLANC)
	Construction.boite(h, Vector3(large + 0.1, 0.1, profond + 0.05), Vector3(0, sommet - 0.42, z0 - profond * 0.5), OR)
	ModelesMaisons._prisme(h, Vector3(0, sommet + 0.15, z0 - profond * 0.5), large + 0.3, profond + 0.1, 1.7, BLANC, true)
	var medaillon := Construction.cylindre(h, 0.46, 0.1, Vector3(0, sommet + 0.82, z0 - profond - 0.1), OR)
	medaillon.rotation.x = PI * 0.5
	_boule(h, Vector3(0, sommet + 2.05, z0 - profond * 0.5), 0.24, OR)
	# Pilastres aux angles
	for s: float in [-1.0, 1.0]:
		Construction.boite(h, Vector3(0.5, sommet - 0.3, 0.16), Vector3(s * (w * 0.5 - 0.2), (sommet - 0.3) * 0.5, devant - 0.06), BLANC)
	# Perron d'honneur
	for k in 4:
		Construction.boite(h, Vector3(7.0 + k * 0.7, 0.06, 0.55), Vector3(0, 0.13 - k * 0.025, z_colonnes - 0.3 - k * 0.5), BLANC)

	# Cour d'honneur : bassins symétriques, parterres, grille noire et or
	for s: float in [-1.0, 1.0]:
		ModelesMaisons._fontaine(h, Vector3(s * 7.4, 0.0, 3.6), 2.0)
		_parterre(h, s * 12.0, 3.8, 3.4, 4.4, Color(0.86, 0.3, 0.46))
		for z: float in [1.9, 3.9]:
			_if_taille(h, s * 2.7, z, 1.6)
		var demi := DonneesMaisons.LARGEUR * 0.5 - 0.5
		var longueur := demi - 2.2
		Construction.boite(h, Vector3(longueur, 0.07, 0.07), Vector3(s * (2.2 + longueur * 0.5), 1.45, 0.9), FER)
		Construction.boite(h, Vector3(longueur, 0.07, 0.07), Vector3(s * (2.2 + longueur * 0.5), 0.35, 0.9), FER)
		for i in int(longueur / 0.45) + 1:
			var x := s * (2.2 + i * 0.45)
			Construction.boite(h, Vector3(0.05, 1.55, 0.05), Vector3(x, 0.8, 0.9), FER)
			Construction.cylindre(h, 0.07, 0.18, Vector3(x, 1.66, 0.9), OR, 0.0)
		Construction.boite(h, Vector3(0.75, 2.4, 0.75), Vector3(s * 2.2, 1.2, 0.9), BLANC)
		Construction.cylindre(h, 0.18, 0.4, Vector3(s * 2.2, 2.6, 0.9), OR, 0.36)
		_boule(h, Vector3(s * 2.2, 2.98, 0.9), 0.24, OR)
		ModelesMaisons._arbre(h, s * 11.5, z0 + d + 4.0, 1.3)
		ModelesMaisons._arbre(h, s * 6.0, z0 + d + 5.0, 1.1)


## Toit-terrasse du palace : une dalle solide percée au-dessus de l'escalier du dernier étage (garde-corps autour du
## trou). Le dessus est une surface où un aéronef peut se poser.
static func _terrasse(h: Node3D, w: float, d: float, milieu_z: float, sommet: float) -> void:
	var gris := Color(0.62, 0.66, 0.72)
	var trou := InterieurMaison.trou_toit("palace")
	var x1 := -w * 0.5 - 0.2
	var x2 := w * 0.5 + 0.2
	var z1 := milieu_z - d * 0.5 - 0.2
	var z2 := milieu_z + d * 0.5 + 0.2
	var tx2 := trou.position.x + trou.size.x
	var tz1 := milieu_z + trou.position.y
	var tz2 := milieu_z + trou.position.y + trou.size.y
	var y := sommet + 0.01
	# Quatre morceaux autour du trou : à droite, derrière, devant, et rien au-dessus de l'escalier.
	Construction.toit_posable(h, Vector3(x2 - tx2, 0.06, z2 - z1), Vector3((tx2 + x2) * 0.5, y, (z1 + z2) * 0.5), gris)
	Construction.toit_posable(h, Vector3(tx2 - x1, 0.06, z2 - tz2), Vector3((x1 + tx2) * 0.5, y, (tz2 + z2) * 0.5), gris)
	if tz1 - z1 > 0.01:
		Construction.toit_posable(h, Vector3(tx2 - x1, 0.06, tz1 - z1), Vector3((x1 + tx2) * 0.5, y, (z1 + tz1) * 0.5), gris)
	# Garde-corps autour de la trémie (côtés ouverts sur la volée : on la prend dans le sens de la marche).
	for z: float in [tz1, tz2]:
		if z > z1 + 0.3:
			Construction.boite(h, Vector3(tx2 - x1 - 0.2, 0.9, 0.08), Vector3((x1 + tx2) * 0.5, sommet + 0.5, z), BLANC)
	Construction.boite(h, Vector3(0.08, 0.9, tz2 - tz1), Vector3(tx2, sommet + 0.5, (tz1 + tz2) * 0.5), BLANC)
	var panneau := Label3D.new()
	panneau.text = Textes.t("maison.heliport")
	panneau.font_size = 96
	panneau.pixel_size = 0.01
	panneau.outline_size = 12
	panneau.modulate = OR
	panneau.rotation.x = -PI * 0.5
	panneau.position = Vector3(HELIPORT_X, sommet + 0.09, milieu_z - HELIPORT_R - 0.9)
	h.add_child(panneau)


## Aire d'atterrissage : disque sombre, anneau blanc, « H », feux de bord et manche à air.
static func _heliport(h: Node3D, c: Vector3) -> void:
	# Une cible pour les parachutistes : atterrir sur le H rapporte une prime (voir PrecisionParachute).
	var cible := Node3D.new()
	cible.name = "CibleHeliport"
	cible.position = c
	h.add_child(cible)
	cible.add_to_group("cible_largage")
	Construction.cylindre(h, HELIPORT_R, 0.03, c + Vector3(0, 0.03, 0), Color(0.16, 0.17, 0.2))
	Construction.cylindre(h, HELIPORT_R - 0.35, 0.034, c + Vector3(0, 0.032, 0), BLANC)
	Construction.cylindre(h, HELIPORT_R - 0.6, 0.038, c + Vector3(0, 0.034, 0), Color(0.16, 0.17, 0.2))
	for dx: float in [-1.0, 1.0]:
		Construction.boite(h, Vector3(0.5, 0.04, 3.2), c + Vector3(dx * 0.9, 0.06, 0), BLANC)
	Construction.boite(h, Vector3(1.4, 0.04, 0.5), c + Vector3(0, 0.06, 0), BLANC)
	for i in 12:
		var a := TAU * i / 12.0
		Construction.boite(h, Vector3(0.16, 0.12, 0.16), c + Vector3(cos(a) * (HELIPORT_R - 0.18), 0.08, sin(a) * (HELIPORT_R - 0.18)),
			Color(1.0, 0.55, 0.1) if i % 2 == 0 else Color(1.0, 0.95, 0.5), 1.4)
	var pied := c + Vector3(-1.5, 0.0, HELIPORT_R + 1.2)
	Construction.cylindre(h, 0.04, 2.6, pied + Vector3(0, 1.3, 0), Palette.METAL)
	var manche := Construction.cylindre(h, 0.3, 0.9, pied + Vector3(0.45, 2.45, 0), Color(1.0, 0.45, 0.1), 0.08)
	manche.rotation.z = PI * 0.5
