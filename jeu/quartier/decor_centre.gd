class_name DecorCentre
extends RefCounted
## Les deux routes qui se croisent au centre du monde (en ligne) : chaussée, trottoirs, ligne blanche, passages piétons,
## lampadaires, panneaux de rues et quelques arbres. Les commerces qui les bordent sont posés par Quartier.

const ASPHALTE := Color(0.3, 0.31, 0.35)
const TROTTOIR := Color(0.78, 0.76, 0.72)
const LAMPE := Color(1.0, 0.9, 0.6)
const ARBRES: Array[Vector2] = [Vector2(-11.0, 15.0), Vector2(22.0, 16.0), Vector2(-57.0, 15.0), Vector2(60.0, 16.0),
	Vector2(-12.0, 56.0), Vector2(46.0, 30.0)]


static func construire(q: Quartier) -> void:
	var centre := Vector3(DonneesReseau.CENTRE_QUARTIER.x, 0.0, DonneesReseau.CENTRE_QUARTIER.y)
	var racine := Node3D.new()
	racine.name = "Routes"
	racine.position = centre
	q.add_child(racine)
	for axe in 2:   # 0 : est-ouest ; 1 : nord-sud
		var pivot := Node3D.new()
		pivot.rotation.y = 0.0 if axe == 0 else PI * 0.5
		racine.add_child(pivot)
		_route(pivot)
	_panneaux(q, racine)
	for a: Vector2 in ARBRES:
		_arbre(racine, Vector3(a.x, 0.0, a.y))
	# Tout ce décor est fixe : un maillage par couleur au lieu de centaines de pièces.
	FusionDecor.fusionner(racine)


## Une route le long de l'axe x (le pivot la tourne pour l'autre).
static func _route(p: Node3D) -> void:
	var demi := DonneesCentre.LARGEUR_ROUTE * 0.5
	var lt := DonneesCentre.LARGEUR_TROTTOIR
	var longueur := DonneesCentre.LONGUEUR_BRAS * 2.0
	Construction.boite(p, Vector3(longueur, 0.03, DonneesCentre.LARGEUR_ROUTE), Vector3(0, 0.025, 0), ASPHALTE)
	for cote: float in [-1.0, 1.0]:
		Construction.boite(p, Vector3(longueur, 0.03, lt), Vector3(0, 0.02, cote * (demi + lt * 0.5)), TROTTOIR)
	# Ligne blanche discontinue (sauf aux abords du carrefour)
	var t := 9.0
	while t < DonneesCentre.LONGUEUR_BRAS - 4.0:
		for cote: float in [-1.0, 1.0]:
			Construction.boite(p, Vector3(2.0, 0.025, 0.14), Vector3(cote * t, 0.045, 0), Color(0.95, 0.93, 0.85))
		t += 5.0
	# Passages piétons de chaque côté du carrefour
	for cote: float in [-1.0, 1.0]:
		for i in 8:
			Construction.boite(p, Vector3(2.6, 0.025, 0.5), Vector3(cote * (demi + 1.6), 0.047, -demi + 0.5 + i * 1.0), Color.WHITE)
	# Lampadaires des deux côtés, à intervalles réguliers
	for k in 6:   # jusqu'aux maisons, au bout des bras
		var d := 16.0 + k * 22.0
		for cote_x: float in [-1.0, 1.0]:
			for cote_z: float in [-1.0, 1.0]:
				_lampadaire(p, Vector3(cote_x * d, 0.0, cote_z * (demi + lt - 0.4)), cote_z)


static func _lampadaire(parent: Node3D, pos: Vector3, cote: float) -> void:
	Construction.cylindre(parent, 0.07, 4.6, pos + Vector3(0, 2.3, 0), Palette.METAL)
	Construction.boite(parent, Vector3(0.12, 0.1, 1.0), pos + Vector3(0, 4.6, -cote * 0.4), Palette.METAL)
	Construction.boite(parent, Vector3(0.45, 0.1, 0.3), pos + Vector3(0, 4.52, -cote * 0.85), LAMPE, 2.5)


## Deux panneaux de rues sur des poteaux, aux coins du carrefour.
static func _panneaux(q: Quartier, racine: Node3D) -> void:
	var coin := DonneesCentre.LARGEUR_ROUTE * 0.5 + 1.0
	for signe: float in [1.0, -1.0]:
		var poteau := Node3D.new()
		poteau.position = Vector3(signe * coin, 0.0, signe * coin)
		racine.add_child(poteau)
		Construction.cylindre(poteau, 0.06, 3.2, Vector3(0, 1.6, 0), Palette.METAL)
		var i := 0
		for cle: String in ["centre.rue_ew", "centre.rue_ns"]:
			var panneau := Node3D.new()
			panneau.position = Vector3(0, 3.05 - i * 0.5, 0)
			panneau.rotation.y = PI * 0.5 * i
			poteau.add_child(panneau)
			Construction.boite(panneau, Vector3(2.4, 0.4, 0.05), Vector3.ZERO, Color(0.1, 0.3, 0.75))
			for face: float in [1.0, -1.0]:
				var l := q.texte_3d(panneau, Textes.t(cle), Vector3(0, 0, face * 0.04), 40, Color.WHITE, 0.0 if face > 0.0 else PI)
				l.outline_size = 0
			i += 1


static func _arbre(parent: Node3D, pos: Vector3) -> void:
	Construction.cylindre(parent, 0.22, 3.0, pos + Vector3(0, 1.5, 0), Color(0.4, 0.28, 0.16), 0.15)
	Construction.sphere(parent, 1.6, pos + Vector3(0, 3.6, 0), Palette.PLANTE)
	Construction.sphere(parent, 1.1, pos + Vector3(0.7, 4.3, 0.3), Palette.PLANTE.lightened(0.12))