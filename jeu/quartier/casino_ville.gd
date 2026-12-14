class_name CasinoVille
extends RefCounted
## Le casino et son petit quartier, dans l'angle sud-ouest du centre (en ligne) : la grande salle de jeu avec ses cinq
## tables (roulette, machines à sous, crash, mines, plinko), la tour de l'hôtel, un bar, une fontaine et des palmiers.
## Le repère local est celui de la façade : la salle s'étend vers +z, la route est du côté -z.

const LARGEUR := 28.0
const PROFONDEUR := 20.0
const HAUTEUR := 7.5
const NOIR := Color(0.24, 0.11, 0.3)
const OR := Color(1.0, 0.8, 0.25)
const ROUGE := Color(0.62, 0.08, 0.14)
const NEON := Color(1.0, 0.25, 0.6)
const FEUTRE := Color(0.04, 0.38, 0.2)
const COULEURS_SOUS: Array[Color] = [Color(0.75, 0.1, 0.15), Color(0.15, 0.3, 0.75), Color(0.5, 0.15, 0.65), Color(0.1, 0.55, 0.3)]


static func construire(q: Quartier, pos: Vector3, lacet: float) -> void:
	var v := q._poser_lieu("casino", pos, lacet)
	_salle(q, v)
	_roulette(q, v)
	_machines_a_sous(q, v)
	_bornes(q, v)
	_tour(q, v)
	_jardin(q, v)
	_bar(q, v)
	_place(v)


# ----- La grande salle -----

static func _salle(q: Quartier, v: Node3D) -> void:
	var demi := LARGEUR * 0.5
	var milieu := PROFONDEUR * 0.5
	# Sol (moquette rouge, bandes dorées), murs noirs, façade avec une porte de 8 m
	Construction.boite(v, Vector3(LARGEUR, 0.05, PROFONDEUR), Vector3(0, 0.03, milieu), ROUGE.darkened(0.3))
	for i in 5:
		Construction.boite(v, Vector3(LARGEUR - 1.0, 0.01, 0.12), Vector3(0, 0.06, 2.0 + i * 4.0), OR, 0.6)
	for cote: float in [-1.0, 1.0]:
		Construction.boite_solide(v, Vector3(0.4, HAUTEUR, PROFONDEUR), Vector3(cote * demi, HAUTEUR * 0.5, milieu), NOIR)
		Construction.boite_solide(v, Vector3(10.0, HAUTEUR, 0.4), Vector3(cote * 9.0, HAUTEUR * 0.5, 0.0), NOIR)
		# Montants dorés de la façade
		for x: float in [4.3, 13.7]:
			Construction.boite(v, Vector3(0.3, HAUTEUR, 0.12), Vector3(cote * x, HAUTEUR * 0.5, -0.25), OR, 0.9)
	Construction.boite_solide(v, Vector3(LARGEUR, HAUTEUR, 0.4), Vector3(0, HAUTEUR * 0.5, PROFONDEUR), NOIR)
	Construction.boite(v, Vector3(8.0, HAUTEUR - 4.4, 0.4), Vector3(0, 4.4 + (HAUTEUR - 4.4) * 0.5, 0.0), NOIR)
	# Plafond, toit et néons de la façade
	Construction.boite(v, Vector3(LARGEUR + 0.6, 0.5, PROFONDEUR + 0.6), Vector3(0, HAUTEUR + 0.25, milieu), NOIR.lightened(0.1))
	Construction.boite(v, Vector3(LARGEUR - 0.6, 0.1, PROFONDEUR - 0.6), Vector3(0, HAUTEUR - 0.05, milieu), Color(0.25, 0.08, 0.2), 0.5)
	Construction.boite(v, Vector3(LARGEUR + 0.6, 0.14, 0.14), Vector3(0, HAUTEUR - 0.3, -0.3), NEON, 2.5)
	Construction.boite(v, Vector3(LARGEUR + 0.6, 0.14, 0.14), Vector3(0, 0.5, -0.3), NEON, 2.5)
	for i in 29:   # guirlande d'ampoules sous le toit
		Construction.boite(v, Vector3(0.18, 0.18, 0.18), Vector3(-demi + i, HAUTEUR - 0.7, -0.32), OR, 3.0)
	# Grande enseigne sur le toit
	Construction.boite(v, Vector3(17.0, 3.4, 0.5), Vector3(0, HAUTEUR + 2.2, 0.2), NOIR)
	Construction.boite(v, Vector3(17.4, 0.16, 0.6), Vector3(0, HAUTEUR + 3.95, 0.2), OR, 1.2)
	Construction.boite(v, Vector3(17.4, 0.16, 0.6), Vector3(0, HAUTEUR + 0.45, 0.2), OR, 1.2)
	var enseigne := q.texte_3d(v, Textes.t("casino.enseigne"), Vector3(0, HAUTEUR + 2.2, -0.1), 240, OR, PI)
	enseigne.pixel_size = 0.0125
	enseigne.outline_size = 30
	var sous := q.texte_3d(v, Textes.t("casino.sous_enseigne"), Vector3(0, 5.9, -0.3), 120, NEON, PI)
	sous.pixel_size = 0.0072
	# Auvent de l'entrée et tapis rouge
	Construction.boite(v, Vector3(10.0, 0.25, 3.0), Vector3(0, 4.3, -1.5), ROUGE)
	Construction.boite(v, Vector3(10.2, 0.12, 0.12), Vector3(0, 4.15, -3.0), OR, 2.0)
	for x: float in [-4.6, 4.6]:
		Construction.cylindre(v, 0.18, 4.3, Vector3(x, 2.15, -2.8), OR)
	Construction.boite(v, Vector3(4.0, 0.03, 6.0), Vector3(0, 0.04, -2.0), Color(0.75, 0.05, 0.1))
	# Lumières de la salle
	for x: float in [-7.0, 7.0]:
		var lumiere := OmniLight3D.new()
		lumiere.position = Vector3(x, 6.0, milieu)
		lumiere.light_color = Color(1.0, 0.85, 0.6)
		lumiere.light_energy = 1.8
		lumiere.omni_range = 20.0
		v.add_child(lumiere)
	for x: float in [-7.0, 0.0, 7.0]:   # lustres
		Construction.cylindre(v, 0.04, 1.2, Vector3(x, HAUTEUR - 0.6, milieu), Palette.METAL)
		Construction.boite(v, Vector3(0.7, 0.5, 0.7), Vector3(x, HAUTEUR - 1.4, milieu), OR, 2.0)


# ----- La roulette : une vraie table, une roue qui tourne et une bille -----

static func _roulette(q: Quartier, v: Node3D) -> void:
	var r := Node3D.new()
	r.position = Vector3(0.0, 0.0, 11.0)
	v.add_child(r)
	Construction.boite(r, Vector3(5.0, 0.85, 2.4), Vector3(2.0, 0.425, 0), Palette.BOIS.darkened(0.3))
	var tapis := Construction.boite(r, Vector3(5.0, 0.06, 2.4), Vector3(2.0, 0.88, 0), FEUTRE)
	for z: float in [-1.25, 1.25]:
		Construction.boite(r, Vector3(5.3, 0.14, 0.14), Vector3(2.0, 0.93, z), OR, 0.5)
	for x: float in [-0.5, 4.5]:
		Construction.boite(r, Vector3(0.14, 0.14, 2.64), Vector3(x, 0.93, 0), OR, 0.5)
	# La grille des numéros : 12 colonnes de 3, et le zéro
	for i in 12:
		for k in 3:
			var couleur := Color(0.72, 0.08, 0.12) if (i + k) % 2 == 0 else Color(0.07, 0.07, 0.09)
			Construction.boite(r, Vector3(0.34, 0.012, 0.52), Vector3(0.5 + i * 0.38, 0.915, -0.6 + k * 0.6), couleur)
	Construction.boite(r, Vector3(0.3, 0.012, 1.7), Vector3(0.1, 0.915, 0), Color(0.1, 0.55, 0.25))
	# La roue
	Construction.cylindre(r, 1.1, 0.9, Vector3(-2.2, 0.45, 0), Palette.BOIS.darkened(0.4))
	Construction.cylindre(r, 1.0, 0.06, Vector3(-2.2, 0.93, 0), Color(0.12, 0.08, 0.06))
	var roue := Node3D.new()
	roue.position = Vector3(-2.2, 0.97, 0)
	r.add_child(roue)
	var teintes := {"rouge": Color(0.75, 0.08, 0.12), "noir": Color(0.06, 0.06, 0.08), "vert": Color(0.1, 0.6, 0.28)}
	for i in Casino.CASES_ROULETTE:
		var a := TAU * float(i) / Casino.CASES_ROULETTE
		var case_ := Construction.boite(roue, Vector3(0.15, 0.03, 0.36), Vector3(sin(a), 0.0, cos(a)) * 0.74,
			teintes[Casino.couleur_roulette(i)])
		case_.rotation.y = a
	Construction.cylindre(roue, 0.24, 0.14, Vector3(0, 0.06, 0), OR, 0.05)
	roue.create_tween().set_loops().tween_property(roue, "rotation:y", TAU, 9.0).from(0.0)
	var pivot := Node3D.new()
	pivot.position = Vector3(-2.2, 1.0, 0)
	r.add_child(pivot)
	Construction.sphere(pivot, 0.045, Vector3(0.86, 0.0, 0.0), Color.WHITE)
	pivot.create_tween().set_loops().tween_property(pivot, "rotation:y", -TAU, 2.4).from(0.0)
	var croupier := Personnage.creer(r, Vector3(2.0, 0.0, 1.9), "character-female-d", r)
	croupier.rotation.y = PI
	_enseigne_suspendue(q, v, Textes.t("casino.roulette").to_upper(), Vector3(0.0, 4.2, 11.0), PI)
	var zone := Construction.zone_interaction(r, Vector3(6.2, 1.6, 3.6), Vector3(0.0, 0.8, -0.2),
		Textes.t("action.casino", {"jeu": Textes.t("casino.roulette")}), 0.0, tapis)
	zone.interaction_terminee.connect(func(_j: Node) -> void: q.ouvrir_casino("roulette"))
	q.zones["casino_roulette"] = zone


## Un panneau lumineux suspendu au plafond.
static func _enseigne_suspendue(q: Quartier, v: Node3D, texte: String, pos: Vector3, lacet: float) -> void:
	for x: float in [-1.2, 1.2]:
		Construction.cylindre(v, 0.02, HAUTEUR - pos.y, pos + Vector3(x, (HAUTEUR - pos.y) * 0.5 + 0.2, 0), Palette.METAL)
	Construction.boite(v, Vector3(3.2, 0.7, 0.08), pos, NOIR)
	Construction.boite(v, Vector3(3.3, 0.06, 0.1), pos + Vector3(0, 0.38, 0), NEON, 2.0)
	var l := q.texte_3d(v, texte, pos + Vector3(0, 0, -0.06), 56, OR, lacet)
	l.pixel_size = 0.0055


# ----- Les machines à sous le long du mur ouest -----

static func _machines_a_sous(q: Quartier, v: Node3D) -> void:
	var demi := LARGEUR * 0.5 - 0.7
	for i in 5:
		var z := 3.5 + i * 3.0
		var x := -demi
		var couleur := COULEURS_SOUS[i % COULEURS_SOUS.size()]
		var corps := Construction.boite(v, Vector3(0.9, 1.9, 1.0), Vector3(x, 0.95, z), couleur)
		Construction.collision_boite(v, Vector3(0.9, 1.9, 1.0), Vector3(x, 0.95, z))
		Construction.boite(v, Vector3(0.06, 0.55, 0.8), Vector3(x + 0.47, 1.45, z), Color(1.0, 0.85, 0.3), 1.8)
		var chiffres := q.texte_3d(v, "7 7 7", Vector3(x + 0.51, 1.45, z), 80, Color(0.7, 0.05, 0.05), PI * 0.5)
		chiffres.outline_size = 0
		Construction.boite(v, Vector3(0.25, 0.12, 0.7), Vector3(x + 0.5, 0.8, z), Palette.METAL)
		Construction.boite(v, Vector3(0.3, 0.28, 0.9), Vector3(x + 0.2, 2.05, z), NEON, 1.8)
		Construction.cylindre(v, 0.04, 0.6, Vector3(x, 1.3, z + 0.58), Palette.METAL)
		Construction.sphere(v, 0.09, Vector3(x, 1.65, z + 0.58), Color(0.85, 0.1, 0.1))
		var zone := Construction.zone_interaction(v, Vector3(1.4, 2.0, 2.4), Vector3(x + 0.5, 1.0, z),
			Textes.t("action.casino", {"jeu": Textes.t("casino.sous")}), 0.0, corps)
		zone.interaction_terminee.connect(func(_j: Node) -> void: q.ouvrir_casino("sous"))
		if i == 0:
			q.zones["casino_sous"] = zone
	var panneau := q.texte_3d(v, Textes.t("casino.sous").to_upper(), Vector3(-demi - 0.2, 3.4, 9.5), 70, OR, PI * 0.5)
	panneau.pixel_size = 0.0065


# ----- Crash, mines et plinko le long du mur est -----

static func _bornes(q: Quartier, v: Node3D) -> void:
	var x := LARGEUR * 0.5 - 0.7
	# Crash : une borne d'arcade avec la courbe qui monte
	var crash := Construction.boite(v, Vector3(1.0, 2.2, 1.3), Vector3(x, 1.1, 4.5), Color(0.1, 0.18, 0.4))
	Construction.collision_boite(v, Vector3(1.0, 2.2, 1.3), Vector3(x, 1.1, 4.5))
	Construction.boite(v, Vector3(0.06, 1.0, 1.0), Vector3(x - 0.52, 1.5, 4.5), Color(0.2, 0.9, 1.0), 1.4)
	var courbe := q.texte_3d(v, "x2.45", Vector3(x - 0.56, 1.5, 4.5), 90, Color(0.02, 0.15, 0.25), -PI * 0.5)
	courbe.outline_size = 0
	_zone_table(q, v, "crash", Vector3(x - 0.5, 1.0, 4.5), Vector3(1.4, 2.0, 2.0), crash)
	# Mines : un pupitre incliné avec une grille de 25 cases
	var pupitre := Construction.boite(v, Vector3(1.0, 1.0, 1.4), Vector3(x, 0.5, 8.8), Color(0.25, 0.1, 0.4))
	Construction.collision_boite(v, Vector3(1.0, 1.0, 1.4), Vector3(x, 0.5, 8.8))
	for i in 5:
		for k in 5:
			var mine := (i * 5 + k) == 12
			Construction.boite(v, Vector3(0.17, 0.06, 0.17), Vector3(x - 0.24 + i * 0.12, 1.03, 8.8 - 0.56 + k * 0.28 + 0.0),
				Color(0.85, 0.1, 0.1) if mine else Color(0.55, 0.35, 0.85), 0.6)
	_zone_table(q, v, "mines", Vector3(x - 0.5, 0.8, 8.8), Vector3(1.4, 1.6, 1.8), pupitre)
	# Plinko : le panneau à clous, avec sa bille qui tombe sans arrêt
	var panneau := Construction.boite(v, Vector3(0.15, 3.2, 2.8), Vector3(x + 0.3, 1.9, 14.0), Color(0.08, 0.07, 0.16))
	Construction.collision_boite(v, Vector3(0.15, 3.2, 2.8), Vector3(x + 0.3, 1.9, 14.0))
	for r in 7:
		for i in r + 1:
			Construction.sphere(v, 0.045, Vector3(x + 0.18, 3.0 - r * 0.3, 14.0 + (i - r * 0.5) * 0.34), Color(0.8, 0.8, 0.95))
	for i in 8:
		Construction.boite(v, Vector3(0.1, 0.3, 0.34), Vector3(x + 0.18, 0.45, 14.0 + (i - 3.5) * 0.34),
			Color(0.1, 0.6, 0.3) if i in [3, 4] else (Color(0.8, 0.5, 0.1) if i in [2, 5] else Color(0.7, 0.12, 0.15)), 0.5)
	var bille := Construction.sphere(v, 0.09, Vector3(x + 0.12, 3.2, 14.0), OR)
	var tw := bille.create_tween().set_loops()
	tw.tween_property(bille, "position:y", 0.8, 2.2).from(3.2)
	bille.create_tween().set_loops().set_trans(Tween.TRANS_SINE).tween_property(bille, "position:z", 14.4, 0.55).from(13.6)
	_zone_table(q, v, "plinko", Vector3(x - 0.4, 1.0, 14.0), Vector3(1.6, 2.2, 3.0), panneau)
	for e: Array in [["casino.crash", 4.5], ["casino.mines", 8.8], ["casino.plinko", 14.0]]:
		var l := q.texte_3d(v, Textes.t(e[0]).to_upper(), Vector3(x + 0.1, 3.7, e[1]), 70, OR, -PI * 0.5)
		l.pixel_size = 0.0065


static func _zone_table(q: Quartier, v: Node3D, jeu: String, pos: Vector3, taille: Vector3, visuel: Node3D) -> void:
	var zone := Construction.zone_interaction(v, taille, pos, Textes.t("action.casino", {"jeu": Textes.t("casino." + jeu)}), 0.0, visuel)
	zone.interaction_terminee.connect(func(_j: Node) -> void: q.ouvrir_casino(jeu))
	q.zones["casino_" + jeu] = zone


# ----- La tour de l'hôtel -----

static func _tour(q: Quartier, v: Node3D) -> void:
	var tour := TourHotel.new()
	tour.quartier = q
	tour.position = Vector3(0.0, 0.0, PROFONDEUR + 16.0)
	tour.set_meta("mobile", true)
	v.add_child(tour)


## Devant la porte de la tour (entre elle et le casino) : le jardin de la résidence, son allée et son entrée. On y arrive
## par les deux côtés du casino.
static func _jardin(q: Quartier, v: Node3D) -> void:
	var fond := PROFONDEUR + 0.25   # le mur arrière du casino
	var porte := PROFONDEUR + 8.0   # la façade de la tour
	var milieu := (fond + porte) * 0.5
	var pierre := Color(0.82, 0.79, 0.72)
	var vert := Palette.PLANTE
	for cote: float in [-1.0, 1.0]:
		Construction.boite(v, Vector3(11.4, 0.05, porte - fond), Vector3(cote * 7.5, 0.03, milieu), vert)
		# Haies taillées, contre le casino et de chaque côté de l'entrée.
		Construction.boite_solide(v, Vector3(10.0, 0.9, 0.6), Vector3(cote * 7.6, 0.45, fond + 0.45), vert.darkened(0.3))
		Construction.boite_solide(v, Vector3(7.6, 0.7, 0.5), Vector3(cote * 8.4, 0.35, porte - 0.35), vert.darkened(0.3))
		# Massif de fleurs.
		Construction.cylindre(v, 1.15, 0.3, Vector3(cote * 7.0, 0.15, 22.2), pierre)
		Construction.cylindre(v, 1.0, 0.34, Vector3(cote * 7.0, 0.19, 22.2), vert.darkened(0.15))
		for i in 14:
			var a := i * 2.4
			var r := 0.18 + 0.055 * i
			Construction.sphere(v, 0.12, Vector3(cote * 7.0 + cos(a) * r, 0.45, 22.2 + sin(a) * r),
				[Color(0.95, 0.25, 0.35), Color(1.0, 0.82, 0.2), Color(0.98, 0.98, 1.0), Color(0.7, 0.35, 0.9)][i % 4])
		# Arbre taillé en boule.
		Construction.cylindre(v, 0.18, 2.2, Vector3(cote * 11.2, 1.1, 26.3), Color(0.42, 0.3, 0.2))
		Construction.sphere(v, 1.15, Vector3(cote * 11.2, 2.9, 26.3), vert)
		Construction.collision_boite(v, Vector3(0.5, 2.2, 0.5), Vector3(cote * 11.2, 1.1, 26.3))
		# Banc face au massif.
		Construction.boite_solide(v, Vector3(2.2, 0.14, 0.6), Vector3(cote * 6.6, 0.45, 26.2), Palette.BOIS)
		Construction.boite(v, Vector3(2.2, 0.6, 0.1), Vector3(cote * 6.6, 0.85, 26.52), Palette.BOIS)
		for x: float in [-0.95, 0.95]:
			Construction.boite(v, Vector3(0.12, 0.42, 0.55), Vector3(cote * 6.6 + x, 0.21, 26.2), Palette.METAL)
		# Lampadaires.
		for p: Vector3 in [Vector3(cote * 2.5, 0, 22.0), Vector3(cote * 9.6, 0, 25.4)]:
			Construction.cylindre(v, 0.07, 2.6, p + Vector3(0, 1.3, 0), Color(0.16, 0.16, 0.2))
			Construction.boite(v, Vector3(0.34, 0.34, 0.34), p + Vector3(0, 2.75, 0), Color(1.0, 0.85, 0.5), 0.8)
		# Le portail d'entrée du jardin, sur le côté.
		for z: float in [22.9, 25.5]:
			Construction.boite_solide(v, Vector3(0.45, 3.2, 0.45), Vector3(cote * 13.5, 1.6, z), pierre)
		Construction.boite(v, Vector3(0.5, 0.65, 3.4), Vector3(cote * 13.5, 3.45, 24.2), NOIR)
		var nom := q.texte_3d(v, Textes.t("tour.residence"), Vector3(cote * 13.78, 3.45, 24.2), 52, OR, cote * PI * 0.5)
		nom.pixel_size = 0.0058
		# Panneau côté rue, pour trouver le passage.
		Construction.cylindre(v, 0.07, 1.9, Vector3(cote * 15.7, 0.95, 0.4), Palette.METAL)
		Construction.boite(v, Vector3(2.5, 0.8, 0.1), Vector3(cote * 15.7, 2.1, 0.4), NOIR)
		var fleche := q.texte_3d(v, Textes.t("tour.panneau"), Vector3(cote * 15.7, 2.1, 0.33), 48, OR, PI)
		fleche.pixel_size = 0.0048
		# Colonnes de l'entrée, sous le store rouge.
		Construction.cylindre(v, 0.16, 3.25, Vector3(cote * 2.05, 1.62, porte - 1.25), Color(0.96, 0.94, 0.9))
		Construction.boite(v, Vector3(0.46, 0.12, 0.46), Vector3(cote * 2.05, 0.1, porte - 1.25), OR, 0.3)
		Construction.collision_boite(v, Vector3(0.34, 3.25, 0.34), Vector3(cote * 2.05, 1.62, porte - 1.25))
		# Deux buis en pot de part et d'autre des portes.
		Construction.cylindre(v, 0.3, 0.55, Vector3(cote * 2.75, 0.28, porte - 0.75), Color(0.5, 0.25, 0.18))
		Construction.sphere(v, 0.4, Vector3(cote * 2.75, 0.9, porte - 0.75), vert.darkened(0.2))
	# L'allée centrale, l'allée qui traverse, le parvis et le tapis rouge jusqu'aux portes.
	Construction.boite(v, Vector3(3.6, 0.07, porte - fond), Vector3(0, 0.04, milieu), pierre)
	Construction.boite(v, Vector3(28.0, 0.072, 2.2), Vector3(0, 0.041, 24.2), pierre)
	Construction.boite(v, Vector3(6.4, 0.085, 1.7), Vector3(0, 0.045, porte - 0.85), pierre.lightened(0.25))
	Construction.boite(v, Vector3(1.6, 0.02, 3.4), Vector3(0, 0.095, porte - 1.7), ROUGE)


# ----- Le bar -----

static func _bar(q: Quartier, v: Node3D) -> void:
	var b := Node3D.new()
	b.position = Vector3(22.5, 0.0, 0.0)
	v.add_child(b)
	var creme := Color(0.95, 0.88, 0.72)
	Construction.boite_solide(b, Vector3(9.0, 4.2, 6.0), Vector3(0, 2.1, 3.0), creme)
	Construction.boite(b, Vector3(9.4, 0.3, 6.4), Vector3(0, 4.35, 3.0), Color(0.1, 0.4, 0.25))
	for i in 9:   # store rayé
		Construction.boite(b, Vector3(1.0, 0.1, 1.2), Vector3(-4.0 + i, 3.2, -0.6), Color(0.1, 0.4, 0.25) if i % 2 == 0 else creme)
	for x: float in [-2.5, 2.5]:
		Construction.boite(b, Vector3(1.8, 1.4, 0.06), Vector3(x, 1.7, -0.04), Color(1.0, 0.85, 0.5), 1.2)
	Construction.boite(b, Vector3(1.2, 2.3, 0.06), Vector3(0, 1.15, -0.04), Color(0.3, 0.2, 0.12))
	var enseigne := q.texte_3d(b, Textes.t("casino.bar"), Vector3(0, 3.85, -0.12), 70, Color(0.1, 0.4, 0.25).darkened(0.5), PI)
	enseigne.outline_size = 0
	for x: float in [-3.4, 3.4]:   # tables de la terrasse
		Construction.cylindre(b, 0.5, 0.75, Vector3(x, 0.375, -2.2), Palette.BOIS)


# ----- La place : fontaine, palmiers, voitures de luxe -----

static func _place(v: Node3D) -> void:
	# Fontaine
	var f := Node3D.new()
	f.position = Vector3(-21.0, 0.0, 4.0)
	v.add_child(f)
	Construction.cylindre(f, 3.4, 0.5, Vector3(0, 0.25, 0), Color(0.72, 0.7, 0.66))
	Construction.cylindre(f, 3.1, 0.46, Vector3(0, 0.3, 0), Color(0.25, 0.55, 0.85), -1.0)
	Construction.cylindre(f, 0.35, 1.8, Vector3(0, 1.2, 0), Color(0.72, 0.7, 0.66))
	Construction.collision_boite(f, Vector3(6.8, 1.0, 6.8), Vector3(0, 0.5, 0))
	var jet := Construction.cylindre(f, 0.08, 1.8, Vector3(0, 2.4, 0), Color(0.7, 0.9, 1.0), 0.02)
	var tw := jet.create_tween().set_loops()
	tw.tween_property(jet, "scale:y", 0.6, 0.9)
	tw.tween_property(jet, "scale:y", 1.0, 0.9)
	for i in 6:
		var a := TAU * i / 6.0
		var petit := Construction.cylindre(f, 0.05, 1.0, Vector3(cos(a), 0.9, sin(a)) * 1.7 + Vector3(0, 0.0, 0), Color(0.7, 0.9, 1.0), 0.02)
		petit.rotation = Vector3(sin(a) * 0.5, 0.0, -cos(a) * 0.5)
	# Palmiers devant la façade et autour de la fontaine
	for p: Vector3 in [Vector3(-7.5, 0, -2.0), Vector3(7.5, 0, -2.0), Vector3(-12.0, 0, -2.0), Vector3(12.0, 0, -2.0),
			Vector3(-21.0, 0, 9.5), Vector3(-25.5, 0, 1.0), Vector3(-17.0, 0, 9.0)]:
		_palmier(v, p)
	# Deux voitures de luxe en vitrine devant l'entrée
	var ids: Array = Equilibrage.VOITURES.keys()
	for i in 2:
		var x := -9.5 if i == 0 else 9.5
		Construction.boite(v, Vector3(4.6, 0.12, 2.4), Vector3(x, 0.06, -1.9), OR.darkened(0.3), 0.3)
		var visuel := Node3D.new()
		visuel.position = Vector3(x, 0.12, -1.9)
		visuel.rotation.y = PI * 0.5 if i == 0 else -PI * 0.5
		v.add_child(visuel)
		Voiture.apparence(visuel, str(ids[mini(i + 1, ids.size() - 1)]))


static func _palmier(parent: Node3D, pos: Vector3) -> void:
	var tronc := Construction.cylindre(parent, 0.24, 4.4, pos + Vector3(0, 2.2, 0), Color(0.45, 0.32, 0.2), 0.14)
	tronc.rotation.z = 0.06
	var sommet := Node3D.new()
	sommet.position = pos + Vector3(0.27, 4.4, 0)
	parent.add_child(sommet)
	for i in 8:
		var pivot := Node3D.new()
		pivot.rotation.y = TAU * i / 8.0
		sommet.add_child(pivot)
		var feuille := Construction.boite(pivot, Vector3(0.45, 0.05, 2.4), Vector3(0, -0.15, 1.15), Palette.PLANTE.darkened(0.1))
		feuille.rotation_degrees.x = 18.0