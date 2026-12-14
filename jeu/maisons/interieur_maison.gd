class_name InterieurMaison
extends RefCounted
## La maison elle-même, pièce par pièce : rez-de-chaussée et étages meublés, escaliers (rampes), fenêtres vitrées, lumières.
## La porte est ouverte : on entre à pied, sans écran ni clic, comme à l'école (ModelesMaisons ajoute le toit et le
## jardin). Origine = centre de la maison au sol du rez-de-chaussée ; la porte est sur le mur z = -D/2, le salon donne
## sur la porte.

const HAUTEUR := 3.3
const DALLE := 0.25
const NIVEAU := HAUTEUR + DALLE
const LARGEUR_ESCALIER := 1.5
## Au-delà de cette distance, on ne dessine plus les meubles (on ne les voit pas par les fenêtres).
const VUE_MEUBLES := 45.0

## Style de chaque modèle : couleurs, canapé et téléviseur, poutres apparentes, accent (rideaux, tableaux), et « niveau »
## de détail (0 à 5) qui suit le prix : plus la maison est chère, plus elle est décorée (voir _decorer).
const STYLES: Dictionary = {
	"petite": {"mur": Color(0.95, 0.91, 0.8), "plinthe": Color(0.55, 0.42, 0.3), "sol": Color(0.74, 0.58, 0.4), "plafond": Color(0.97, 0.97, 0.94),
		"canape": "loungeSofa", "tele": "televisionVintage", "accent": Color(0.85, 0.5, 0.3), "niveau": 0, "poutres": false, "ext": Color(0.94, 0.87, 0.72), "toit": Color(0.52, 0.3, 0.22), "forme": "pente"},
	"pavillon": {"mur": Color(0.9, 0.93, 0.96), "plinthe": Color(0.7, 0.7, 0.72), "sol": Color(0.8, 0.72, 0.58), "plafond": Color(0.98, 0.98, 0.98),
		"canape": "loungeDesignSofa", "tele": "televisionModern", "accent": Color(0.35, 0.55, 0.8), "niveau": 0, "poutres": false, "ext": Color(0.93, 0.93, 0.9), "toit": Color(0.25, 0.28, 0.34), "forme": "pente"},
	"bretonne": {"mur": Color(0.88, 0.86, 0.8), "plinthe": Color(0.3, 0.3, 0.38), "sol": Color(0.5, 0.36, 0.25), "plafond": Color(0.93, 0.92, 0.88),
		"canape": "loungeSofaLong", "tele": "televisionAntenna", "accent": Color(0.25, 0.4, 0.65), "niveau": 1, "poutres": true, "ext": Color(0.8, 0.78, 0.72), "toit": Color(0.25, 0.28, 0.34), "forme": "pente"},
	"etage": {"mur": Color(0.88, 0.94, 0.86), "plinthe": Color(0.45, 0.4, 0.33), "sol": Color(0.7, 0.52, 0.34), "plafond": Color(0.97, 0.97, 0.94),
		"canape": "loungeSofa", "tele": "televisionModern", "accent": Color(0.35, 0.6, 0.4), "niveau": 1, "poutres": false, "ext": Color(0.84, 0.9, 0.78), "toit": Color(0.55, 0.3, 0.22), "forme": "pente"},
	"longere": {"mur": Color(0.78, 0.72, 0.64), "plinthe": Color(0.4, 0.3, 0.22), "sol": Color(0.72, 0.4, 0.28), "plafond": Color(0.9, 0.88, 0.82),
		"canape": "loungeSofaLong", "tele": "televisionVintage", "accent": Color(0.7, 0.35, 0.25), "niveau": 2, "poutres": true, "ext": Color(0.68, 0.62, 0.54), "toit": Color(0.6, 0.3, 0.2), "forme": "pente"},
	"moderne": {"mur": Color(0.96, 0.96, 0.97), "plinthe": Color(0.2, 0.2, 0.24), "sol": Color(0.6, 0.6, 0.63), "plafond": Color(1.0, 1.0, 1.0),
		"canape": "loungeDesignSofaCorner", "tele": "televisionModern", "accent": Color(0.15, 0.15, 0.2), "niveau": 2, "poutres": false, "ext": Color(0.96, 0.96, 0.97), "toit": Color(0.2, 0.22, 0.26), "forme": "plat"},
	"piscine": {"mur": Color(0.88, 0.96, 0.96), "plinthe": Color(0.25, 0.6, 0.65), "sol": Color(0.82, 0.86, 0.84), "plafond": Color(1.0, 1.0, 1.0),
		"canape": "loungeDesignSofaCorner", "tele": "televisionModern", "accent": Color(0.15, 0.7, 0.75), "niveau": 3, "poutres": false, "ext": Color(0.92, 0.97, 0.96), "toit": Color(0.3, 0.32, 0.36), "forme": "plat"},
	"manoir": {"mur": Color(0.62, 0.25, 0.28), "plinthe": Color(0.28, 0.17, 0.12), "sol": Color(0.4, 0.26, 0.17), "plafond": Color(0.92, 0.88, 0.8),
		"canape": "loungeSofaLong", "tele": "televisionVintage", "accent": Color(0.8, 0.65, 0.25), "niveau": 3, "poutres": true, "ext": Color(0.66, 0.4, 0.3), "toit": Color(0.25, 0.28, 0.34), "forme": "pente"},
	"chateau": {"mur": Color(0.68, 0.66, 0.64), "plinthe": Color(0.3, 0.28, 0.27), "sol": Color(0.52, 0.5, 0.5), "plafond": Color(0.78, 0.76, 0.72),
		"canape": "loungeSofaLong", "tele": "televisionVintage", "accent": Color(0.7, 0.15, 0.2), "niveau": 4, "poutres": true, "ext": Color(0.87, 0.82, 0.71), "toit": Color(0.22, 0.27, 0.38), "forme": "chateau"},
	"palace": {"mur": Color(0.97, 0.94, 0.86), "plinthe": Color(0.85, 0.68, 0.25), "sol": Color(0.9, 0.9, 0.88), "plafond": Color(1.0, 0.99, 0.95),
		"canape": "loungeSofaLong", "tele": "televisionModern", "accent": Color(0.85, 0.68, 0.22), "niveau": 5, "poutres": false, "ext": Color(0.95, 0.92, 0.84), "toit": Color(0.3, 0.42, 0.56), "forme": "palais"},
}
const OR := Color(0.88, 0.7, 0.25)

## Style du modèle en cours de construction.
static var _s: Dictionary = STYLES["petite"]

## id -> [largeur, profondeur, étages]. Plus grandes que les gabarits extérieurs, pour que ce soit à l'échelle.
const PLANS: Dictionary = {
	"petite": [9.0, 8.0, 1], "pavillon": [14.0, 9.0, 1], "bretonne": [12.0, 9.0, 2], "etage": [12.0, 9.0, 2],
	"longere": [18.0, 8.0, 1], "moderne": [16.0, 10.0, 2], "piscine": [16.0, 10.0, 2], "manoir": [26.0, 13.0, 3],
	"chateau": [24.0, 14.0, 3], "palace": [27.0, 16.0, 3],
}


static func etages(id: String) -> int:
	return int((PLANS.get(id, PLANS["petite"]) as Array)[2])


## Le palace a un escalier du dernier étage jusqu'au toit-terrasse (et son héliport).
static func acces_toit(id: String) -> bool:
	return id == "palace"


## Trou laissé dans le toit-terrasse au-dessus de cet escalier, en coordonnées de l'intérieur (x, z), centre de la maison
## à l'origine : de l'arête du mur jusqu'au sommet de la volée.
static func trou_toit(id: String) -> Rect2:
	var plan: Array = PLANS.get(id, PLANS["petite"])
	var w: float = plan[0]
	var d: float = plan[1]
	var n: int = plan[2]
	var lt := LARGEUR_ESCALIER + 0.5
	var z_haut := -d * 0.5 + 1.0 + longueur_escalier(d)
	var gauche := (n - 1) % 2 == 0
	var x1 := -w * 0.5 if gauche else w * 0.5 - lt
	var z1 := -d * 0.5 if gauche else -d * 0.5 + 1.0
	return Rect2(x1, z1, lt, z_haut - z1)


## Longueur au sol d'une volée d'escalier : on monte NIVEAU sur cette distance.
static func longueur_escalier(profondeur: float) -> float:
	return minf(profondeur - 2.0, 6.4)


## Construit l'intérieur sous « parent » ; renvoie {"racine", "depart" (Vector3 local), "sortie" (Vector3 local)}.
## « complet » faux : seulement la coque (maquettes et aperçus), sans meubles ni lumières.
static func construire(parent: Node3D, id: String, complet: bool = true) -> Dictionary:
	var plan: Array = PLANS.get(id, PLANS["petite"])
	_s = STYLES.get(id, STYLES["petite"])
	var w: float = plan[0]
	var d: float = plan[1]
	var n: int = plan[2]
	var racine := Node3D.new()
	racine.name = "InterieurMaison"
	parent.add_child(racine)
	var l_esc := longueur_escalier(d)
	var z_bas := -d * 0.5 + 1.0
	var z_haut := z_bas + l_esc
	# Les meubles et les décorations ne se voient que de près : un nœud à part, masqué au loin.
	var meubles := Node3D.new()
	meubles.name = "Meubles"
	meubles.set_meta("mobile", true)
	racine.add_child(meubles)
	var fixes := Node3D.new()   # les cloisons se voient de loin, par les fenêtres : jamais masquées
	fixes.name = "Cloisons"
	racine.add_child(fixes)
	for k in n:
		var y := k * NIVEAU
		_sol(racine, w, d, y, k, z_bas, z_haut)
		_murs(racine, w, d, y, k == 0)
		if complet:
			var lampe := OmniLight3D.new()
			lampe.position = Vector3(0, y + HAUTEUR - 0.4, 0)
			lampe.omni_range = maxf(w, d) * 0.9
			lampe.light_energy = 1.1 * Ambiance.facteur_rendu()
			lampe.light_color = Ambiance.LAMPE
			lampe.distance_fade_enabled = true
			lampe.distance_fade_begin = VUE_MEUBLES
			racine.add_child(lampe)
			if InterieurNoble.est_noble(id):
				InterieurNoble.niveau(fixes, meubles, id, _s, w, d, y, k, n)
			else:
				_meubler(meubles, w, d, y, k, n, id)
				_decorer(meubles, w, d, y, k, n)
		if k < n - 1:
			_escalier(racine, w, d, y, k, z_bas, z_haut)
	# Plafond du dernier niveau (percé au-dessus d'une dernière volée quand on peut monter sur le toit)
	if acces_toit(id):
		_sol(racine, w, d, n * NIVEAU, n, z_bas, z_haut)
		_escalier(racine, w, d, (n - 1) * NIVEAU, n - 1, z_bas, z_haut)
	else:
		Construction.boite_solide(racine, Vector3(w, DALLE, d), Vector3(0, (n - 1) * NIVEAU + HAUTEUR + DALLE * 0.5, 0), _s["plafond"])
	FusionDecor.fusionner(meubles)
	FusionDecor.fusionner(fixes)
	for piece: Node in meubles.find_children("*", "GeometryInstance3D", true, false):
		(piece as GeometryInstance3D).visibility_range_end = VUE_MEUBLES
	return {"racine": racine, "depart": Vector3(0, 0.15, -d * 0.5 + 1.8), "sortie": Vector3(0, 1.0, -d * 0.5 + 0.35)}


## Dalle du niveau k ; au-dessus du rez-de-chaussée, elle est trouée au-dessus de la volée qui y monte
## (à gauche si la volée vient d'un étage pair, sinon à droite).
static func _sol(racine: Node3D, w: float, d: float, y: float, k: int, z_bas: float, z_haut: float) -> void:
	var haut := y - DALLE * 0.5
	if k == 0:
		Construction.boite_solide(racine, Vector3(w, DALLE, d), Vector3(0, haut, 0), _s["sol"])
		return
	var gauche := (k - 1) % 2 == 0
	var lt := LARGEUR_ESCALIER + 0.5
	var x_trou := (-w * 0.5 + lt * 0.5) if gauche else (w * 0.5 - lt * 0.5)
	var x_reste := (lt * 0.5) if gauche else (-lt * 0.5)
	Construction.boite_solide(racine, Vector3(w - lt, DALLE, d), Vector3(x_reste, haut, 0), _s["sol"])
	# Bande côté escalier : pleine d'un côté du trou ou des deux.
	var arriere := d * 0.5 - z_haut
	if arriere > 0.05:
		Construction.boite_solide(racine, Vector3(lt, DALLE, arriere), Vector3(x_trou, haut, z_haut + arriere * 0.5), _s["sol"])
	if not gauche:
		var avant := z_bas + d * 0.5
		if avant > 0.05:
			Construction.boite_solide(racine, Vector3(lt, DALLE, avant), Vector3(x_trou, haut, -d * 0.5 + avant * 0.5), _s["sol"])


static func _murs(racine: Node3D, w: float, d: float, y: float, rez: bool) -> void:
	# Fond et côtés percés de deux fenêtres chacun ; « cote » = côté extérieur dans le repère local du mur.
	_mur(racine, Vector3(0, 0, d * 0.5), 0.0, w, y, w * 0.28, 1.0, false)
	_mur(racine, Vector3(-w * 0.5, 0, 0), -PI * 0.5, d, y, d * 0.25, 1.0, false)
	_mur(racine, Vector3(w * 0.5, 0, 0), -PI * 0.5, d, y, d * 0.25, -1.0, false)
	# Façade côté route : deux fenêtres et, au rez-de-chaussée, la porte (1,4 m) laissée ouverte.
	_mur(racine, Vector3(0, 0, -d * 0.5), 0.0, w, y, w * 0.3, -1.0, rez)
	for x: float in [-w * 0.5 + 0.11, w * 0.5 - 0.11]:   # plinthes
		Construction.boite(racine, Vector3(0.04, 0.12, d), Vector3(x, y + 0.06, 0), _s["plinthe"])


## Un mur de 0,2 m : collision pleine (percée de la porte si « porte »), face extérieure à la couleur de la façade et
## face intérieure à celle des pièces, avec deux fenêtres à « ecart » du milieu. « angle » oriente sa longueur.
static func _mur(racine: Node3D, centre: Vector3, angle: float, longueur: float, y: float, ecart: float, cote: float, porte: bool) -> void:
	var noeud := Node3D.new()
	noeud.position = centre
	noeud.rotation.y = angle
	racine.add_child(noeud)
	var trous: Array[Rect2] = [Rect2(-ecart - 0.9, y + 1.05, 1.8, 1.3), Rect2(ecart - 0.9, y + 1.05, 1.8, 1.3)]
	var haut := y + HAUTEUR
	if porte:
		var reste := (longueur - 1.4) * 0.5
		for s: float in [-1.0, 1.0]:
			Construction.collision_boite(noeud, Vector3(reste, HAUTEUR, 0.2), Vector3(s * (0.7 + reste * 0.5), y + HAUTEUR * 0.5, 0))
		Construction.collision_boite(noeud, Vector3(1.4, HAUTEUR - 2.2, 0.2), Vector3(0, y + 2.2 + (HAUTEUR - 2.2) * 0.5, 0))
		trous.append(Rect2(-0.7, y, 1.4, 2.2))
	else:
		Construction.collision_boite(noeud, Vector3(longueur, HAUTEUR, 0.2), Vector3(0, y + HAUTEUR * 0.5, 0))
	Construction.mur_perce(noeud, -longueur * 0.5, longueur * 0.5, y, haut, 0.12, trous, _s["ext"], cote * 0.04)
	Construction.mur_perce(noeud, -longueur * 0.5, longueur * 0.5, y, haut, 0.08, trous, _s["mur"], -cote * 0.06)
	for t: Rect2 in trous:
		if t.size.y < 2.0:   # fenêtres (pas la porte)
			Construction.fenetre(noeud, t, 0.2, Color(0.97, 0.97, 0.95))
	if porte:
		for s: float in [-1.0, 1.0]:   # chambranles
			Construction.boite(noeud, Vector3(0.1, 2.25, 0.26), Vector3(s * 0.72, y + 1.12, 0), Palette.BOIS)
		Construction.boite(noeud, Vector3(1.54, 0.1, 0.26), Vector3(0, y + 2.25, 0), Palette.BOIS)
		var vantail := Construction.boite(noeud, Vector3(0.06, 2.1, 0.9), Vector3(-0.72, y + 1.05, cote * 0.5), Palette.BOIS)
		vantail.name = "Vantail"   # ouvert vers l'extérieur, le long du mur
	FusionDecor.fusionner(noeud)


## Volée de l'étage k vers k+1 : rampe praticable + marches visibles, puis un palier plat de 0,6 m (le joueur ne
## monte pas de marche : il doit arriver au niveau de la dalle). k pair à gauche (vers +z), k impair à droite (vers -z).
static func _escalier(racine: Node3D, w: float, _d: float, y: float, k: int, z_bas: float, z_haut: float) -> void:
	var gauche := k % 2 == 0
	var x := (-w * 0.5 + 0.2 + LARGEUR_ESCALIER * 0.5 + 0.1) if gauche else (w * 0.5 - 0.2 - LARGEUR_ESCALIER * 0.5 - 0.1)
	var palier := 0.6
	var l := z_haut - z_bas - palier
	var z_depart := z_bas if gauche else z_haut
	var sens := 1.0 if gauche else -1.0
	# Un seul coin convexe (rampe + palier) : pas de joint entre deux boîtes où le joueur resterait coincé.
	var hw := LARGEUR_ESCALIER * 0.5
	var profil: Array[Vector2] = [Vector2(0.0, -0.3), Vector2(0.0, 0.0), Vector2(l, NIVEAU), Vector2(l + palier + 0.1, NIVEAU), Vector2(l + palier + 0.1, NIVEAU - 0.3)]
	var points := PackedVector3Array()
	for q: Vector2 in profil:
		for cote: float in [-hw, hw]:
			points.append(Vector3(x + cote, y + q.y, z_depart + sens * q.x))
	var forme := ConvexPolygonShape3D.new()
	forme.points = points
	var corps := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = forme
	corps.add_child(cs)
	racine.add_child(corps)
	var marches := 16
	for i in marches:
		var t := (i + 0.5) / marches
		Construction.boite(racine, Vector3(LARGEUR_ESCALIER, 0.12, l / marches + 0.02),
			Vector3(x, y + NIVEAU * t - 0.06, z_depart + sens * l * t), Palette.BOIS_CLAIR if i % 2 == 0 else Palette.BOIS)
	Construction.boite(racine, Vector3(LARGEUR_ESCALIER, 0.2, palier + 0.1), Vector3(x, y + NIVEAU - 0.1, z_depart + sens * (l + palier * 0.5)), Palette.BOIS_CLAIR)
	var cote_garde := LARGEUR_ESCALIER * 0.5 if gauche else -LARGEUR_ESCALIER * 0.5
	Construction.boite(racine, Vector3(0.06, 1.0, l), Vector3(x + cote_garde, y + NIVEAU * 0.5 + 0.5, z_depart + sens * l * 0.5), Palette.METAL)


## Meubles : salon et cuisine au rez-de-chaussée, chambres et salle de bain aux étages, bureau tout en haut.
static func _meubler(racine: Node3D, w: float, d: float, y: float, k: int, n: int, id: String) -> void:
	var xg := -w * 0.5 + LARGEUR_ESCALIER + 1.4    # bord gauche libre (hors escalier)
	var xd := w * 0.5 - 0.7
	if n > 1 and k % 2 == 1:
		xg = -w * 0.5 + 0.7
		xd = w * 0.5 - LARGEUR_ESCALIER - 1.4
	var cx := (xg + xd) * 0.5
	var fond := d * 0.5 - 0.6
	if k == 0:
		Modeles.meuble(racine, "rugRounded", Vector3(cx, y + 0.02, 0.5), 0.0, 3.4)
		Modeles.meuble(racine, str(_s["canape"]), Vector3(cx, y, 0.2), 0.0, 2.4)
		Construction.collision_boite(racine, Vector3(2.4, 0.9, 1.0), Vector3(cx, y + 0.45, 0.2))
		Modeles.meuble(racine, "tableCoffee", Vector3(cx, y, 1.5), 0.0, 2.2)
		Modeles.meuble(racine, "cabinetTelevision", Vector3(cx, y, fond), 180.0, 2.4)
		Modeles.meuble(racine, str(_s["tele"]), Vector3(cx, y + 0.8, fond), 180.0, 2.4)
		Construction.collision_boite(racine, Vector3(2.2, 1.0, 0.7), Vector3(cx, y + 0.5, fond))
		Modeles.meuble(racine, "pottedPlant", Vector3(xd - 0.2, y, fond), 0.0, 2.4)
		Modeles.meuble(racine, "bookcaseClosedDoors", Vector3(xd, y, 2.5), -90.0, 2.4)
		Construction.collision_boite(racine, Vector3(0.6, 2.0, 1.4), Vector3(xd, y + 1.0, 2.5))
		# Coin cuisine et repas, près de la porte
		Modeles.meuble(racine, "kitchenFridgeSmall", Vector3(xd, y, -d * 0.5 + 1.0), -90.0, 2.4)
		Modeles.meuble(racine, "kitchenStove", Vector3(xd, y, -d * 0.5 + 2.1), -90.0, 2.4)
		Modeles.meuble(racine, "kitchenCabinet", Vector3(xd, y, -d * 0.5 + 3.2), -90.0, 2.4)
		Construction.collision_boite(racine, Vector3(0.8, 1.0, 3.4), Vector3(xd, y + 0.5, -d * 0.5 + 2.1))
		Modeles.meuble(racine, "tableRound", Vector3(xg + 1.6, y, -d * 0.5 + 3.2), 0.0, 2.4)
		Construction.collision_boite(racine, Vector3(1.4, 0.8, 1.4), Vector3(xg + 1.6, y + 0.4, -d * 0.5 + 3.2))
		for dx: float in [-0.9, 0.9]:
			Modeles.meuble(racine, "chair", Vector3(xg + 1.6 + dx, y, -d * 0.5 + 3.2), 90.0 * signf(dx), 2.2)
		if w > 16.0:   # grandes maisons : second salon
			Modeles.meuble(racine, "loungeSofaCorner", Vector3(xg + 1.2, y, fond - 0.6), 180.0, 2.4)
			Modeles.meuble(racine, "lampSquareFloor", Vector3(xg + 3.4, y, fond), 0.0, 2.4)
	elif k == n - 1 and n >= 3:
		# Bureau et bibliothèque
		Modeles.meuble(racine, "deskCorner", Vector3(cx, y, fond - 0.4), 180.0, 2.4)
		Construction.collision_boite(racine, Vector3(2.4, 0.9, 1.6), Vector3(cx, y + 0.45, fond - 0.4))
		Modeles.meuble(racine, "computerScreen", Vector3(cx, y + 0.78, fond - 0.2), 180.0, 2.4)
		Modeles.meuble(racine, "chairModernCushion", Vector3(cx, y, fond - 1.5), 0.0, 2.4)
		Modeles.meuble(racine, "bookcaseOpen", Vector3(xd, y, 0.0), -90.0, 2.4)
		Construction.collision_boite(racine, Vector3(0.6, 2.2, 2.0), Vector3(xd, y + 1.1, 0.0))
		Modeles.meuble(racine, "loungeDesignChair", Vector3(xg + 1.0, y, 0.0), 90.0, 2.4)
		Modeles.meuble(racine, "rugRectangle", Vector3(cx, y + 0.02, 0.0), 0.0, 3.0)
	else:
		# Chambre et salle de bain
		Modeles.meuble(racine, "bedDouble", Vector3(cx, y, fond - 0.8), 180.0, 2.4)
		Construction.collision_boite(racine, Vector3(2.4, 0.8, 2.6), Vector3(cx, y + 0.4, fond - 0.8))
		Modeles.meuble(racine, "cabinetBedDrawerTable", Vector3(cx + 1.8, y, fond - 0.4), 180.0, 2.4)
		Modeles.meuble(racine, "cabinetBedDrawerTable", Vector3(cx - 1.8, y, fond - 0.4), 180.0, 2.4)
		Modeles.meuble(racine, "rugRectangle", Vector3(cx, y + 0.02, fond - 2.8), 0.0, 3.0)
		Modeles.meuble(racine, "bathtub", Vector3(xd - 0.6, y, -d * 0.5 + 1.2), 90.0, 2.4)
		Construction.collision_boite(racine, Vector3(1.8, 0.7, 1.0), Vector3(xd - 0.6, y + 0.35, -d * 0.5 + 1.2))
		Modeles.meuble(racine, "toilet", Vector3(xd, y, -d * 0.5 + 3.0), -90.0, 2.4)
		Modeles.meuble(racine, "bathroomSink", Vector3(xd, y, -d * 0.5 + 4.0), -90.0, 2.4)
		Modeles.meuble(racine, "pottedPlant", Vector3(xg, y, fond), 0.0, 2.4)


## Détails selon le niveau du modèle (donc son prix) : 1 tableaux et lampes, 2 rideaux et plafonniers, 3 moulures et cheminée,
## 4 colonnes, lustre et sol en damier, 5 dorures, statues et tapis d'apparat. Les poutres dépendent du style.
static func _decorer(racine: Node3D, w: float, d: float, y: float, k: int, n: int) -> void:
	var niveau: int = _s["niveau"]
	var accent: Color = _s["accent"]
	var fond := d * 0.5 - 0.13
	var xd := w * 0.5 - 0.13
	if _s["poutres"]:
		for z in range(int(-d * 0.5 + 1.5), int(d * 0.5), 3):
			Construction.boite(racine, Vector3(w - 0.3, 0.22, 0.26), Vector3(0, y + HAUTEUR - 0.11, float(z)), Palette.BOIS)
	if niveau >= 1:
		var couleurs := [accent, accent.lightened(0.4), accent.darkened(0.3)]
		Construction.boite(racine, Vector3(1.0, 0.7, 0.04), Vector3(0, y + 2.0, fond), Palette.BOIS)
		Construction.boite(racine, Vector3(0.88, 0.58, 0.05), Vector3(0, y + 2.0, fond - 0.01), couleurs[0])
		for i in [1, 2]:
			var px := xd if i == 1 else -xd
			Construction.boite(racine, Vector3(0.04, 0.7, 1.0), Vector3(px, y + 2.0, 0), Palette.BOIS)
			Construction.boite(racine, Vector3(0.05, 0.58, 0.88), Vector3(px - signf(px) * 0.01, y + 2.0, 0), couleurs[i])
		if k == 0:
			Modeles.meuble(racine, "lampRoundFloor", Vector3(-w * 0.5 + 0.6, y, d * 0.5 - 0.7), 0.0, 2.4)
	if niveau >= 2:
		for x: float in [-w * 0.28, w * 0.28]:   # rideaux de part et d'autre des fenêtres du fond
			for dx: float in [-1.15, 1.15]:
				Construction.boite(racine, Vector3(0.45, 2.2, 0.08), Vector3(x + dx, y + 1.6, fond - 0.06), accent)
		Modeles.meuble(racine, "lampSquareCeiling", Vector3(0, y + HAUTEUR - 0.05, 0), 0.0, 2.4)
	if niveau >= 3:
		Construction.boite(racine, Vector3(w - 0.3, 0.14, 0.08), Vector3(0, y + HAUTEUR - 0.07, fond - 0.04), _s["plinthe"])   # moulure haute
		Construction.boite(racine, Vector3(w - 0.3, 0.12, 0.05), Vector3(0, y + 1.0, fond - 0.03), _s["plinthe"])              # lambris
		if k == 0:   # cheminée sur le mur de droite
			Construction.boite_solide(racine, Vector3(0.5, 1.2, 2.2), Vector3(xd - 0.25, y + 0.6, -d * 0.2), Color(0.45, 0.43, 0.42))
			Construction.boite(racine, Vector3(0.1, 0.6, 1.2), Vector3(xd - 0.52, y + 0.45, -d * 0.2), Color(1.0, 0.55, 0.15), 1.5)
			Construction.boite(racine, Vector3(0.6, 0.12, 2.5), Vector3(xd - 0.3, y + 1.26, -d * 0.2), Palette.BOIS)
	if niveau >= 4:
		if k == 0:
			for cx: float in [-w * 0.3, w * 0.3]:   # colonnes
				for cz: float in [-d * 0.2, d * 0.2]:
					Construction.boite_solide(racine, Vector3(0.6, HAUTEUR, 0.6), Vector3(cx, y + HAUTEUR * 0.5, cz), Color(0.92, 0.9, 0.86))
			var cases := mini(int(w / 1.5), 14)
			var largeur := (w - 0.6) / cases
			for i in cases:   # damier de marbre sur la moitié du rez-de-chaussée
				for j in 4:
					if (i + j) % 2 == 0:
						Construction.boite(racine, Vector3(largeur, 0.02, 1.5), Vector3(-w * 0.5 + 0.3 + largeur * (i + 0.5), y + 0.01, -d * 0.5 + 0.9 + j * 1.5), Color(0.2, 0.2, 0.24))
		_lustre(racine, Vector3(0, y + HAUTEUR - 0.7, 0), 0.5)
	if niveau >= 5:
		Construction.boite(racine, Vector3(w - 0.3, 0.2, 0.1), Vector3(0, y + HAUTEUR - 0.3, fond - 0.05), OR)   # frise dorée
		if k == 0:
			Construction.boite(racine, Vector3(3.0, 0.03, d - 3.0), Vector3(0, y + 0.03, 0), Color(0.6, 0.1, 0.15))   # tapis rouge
			for sx: float in [-w * 0.5 + 1.5, w * 0.5 - 1.5]:   # statues
				Construction.boite(racine, Vector3(0.7, 0.9, 0.7), Vector3(sx, y + 0.45, d * 0.5 - 1.2), Color(0.9, 0.9, 0.88))
				var corps := MeshInstance3D.new()
				var cap := CapsuleMesh.new()
				cap.radius = 0.28
				cap.height = 1.5
				corps.mesh = cap
				corps.position = Vector3(sx, y + 1.65, d * 0.5 - 1.2)
				corps.material_override = _mat(Color(0.95, 0.95, 0.92))
				racine.add_child(corps)
			_lustre(racine, Vector3(0, y + HAUTEUR - 0.7, -d * 0.25), 0.4)
			_lustre(racine, Vector3(0, y + HAUTEUR - 0.7, d * 0.25), 0.4)


static func _mat(c: Color) -> Material:
	return Construction.materiau(c, 0.85, 0.0)


## Lustre : un anneau doré, des bougies lumineuses et une chaîne.
static func _lustre(racine: Node3D, pos: Vector3, rayon: float) -> void:
	Construction.boite(racine, Vector3(0.04, 0.6, 0.04), pos + Vector3(0, 0.45, 0), OR)
	for i in 8:
		var a := TAU * i / 8.0
		Construction.boite(racine, Vector3(0.12, 0.12, 0.12), pos + Vector3(cos(a) * rayon, 0.1, sin(a) * rayon), Color(1.0, 0.9, 0.6), 1.5)
	Construction.boite(racine, Vector3(rayon * 2.0, 0.05, 0.05), pos, OR)
	Construction.boite(racine, Vector3(0.05, 0.05, rayon * 2.0), pos, OR)
