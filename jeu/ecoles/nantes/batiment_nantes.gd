class_name BatimentNantes
extends RefCounted
## Construction du décor fixe d'une école (couleurs et taille selon la ville) : extérieur, murs,
## sols, lumières, mobilier.
## (Les objets interactifs sont créés par ecole_nantes.gd.)



## Construit tout le décor. Renvoie les lumières de chaque salle de classe (pour les éteindre si fermée).
static func construire(racine: Node3D, ville: String = "nantes") -> Array:
	_ville = ville
	PlanNantes.configurer(DonneesEcoles.definition(ville)["salles"], bool(DonneesEcoles.definition(ville)["bureau"]))
	_environnement(racine)
	_exterieur(racine)
	_embellissements(racine)
	_sols_et_plafond(racine)
	_murs(racine)
	_mobilier(racine)
	_enseignes(racine)
	return _lumieres(racine)


static var _ville: String = "nantes"


static func _couleur(element: String) -> Color:
	return DonneesEcoles.couleur(_ville, element)


static func _environnement(racine: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var ciel := ProceduralSkyMaterial.new()
	ciel.sky_top_color = Ambiance.CIEL_HAUT
	ciel.sky_horizon_color = Ambiance.CIEL_HORIZON
	ciel.ground_horizon_color = Ambiance.CIEL_HORIZON
	ciel.ground_bottom_color = Ambiance.CIEL_SOL
	var sky := Sky.new()
	sky.sky_material = ciel
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Ambiance.AMBIANTE
	env.ambient_light_energy = Ambiance.AMBIANTE_ENERGIE * Ambiance.facteur_rendu()
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = Ambiance.EXPOSITION
	env.fog_enabled = true
	env.fog_light_color = Ambiance.BRUME
	env.fog_density = Ambiance.BRUME_DENSITE
	env.fog_sky_affect = 0.0
	env.glow_enabled = Parametres.graphismes_eleves
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = Parametres.graphismes_eleves
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	racine.add_child(we)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Ambiance.SOLEIL_ANGLE
	soleil.light_energy = Ambiance.SOLEIL_ENERGIE * Ambiance.facteur_soleil()
	soleil.light_color = Ambiance.SOLEIL
	soleil.shadow_enabled = true
	soleil.directional_shadow_max_distance = 60.0 if Parametres.graphismes_eleves else 30.0
	if not Parametres.graphismes_eleves:
		soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	racine.add_child(soleil)


## Plus la ville est loin, plus l'école est belle : étages, massifs, drapeaux, parvis, fontaine.
static func _embellissements(racine: Node3D) -> void:
	var rang := DonneesEcoles.ORDRE.find(_ville)
	if rang <= 0:
		return
	var haut := PlanNantes.HAUTEUR_MUR + 0.5
	var zm := PlanNantes.Z_MAX
	# Étages (façade seulement) au-dessus de l'aile d'accueil
	var etages := mini(rang, 4)
	for e in etages:
		var y := haut + e * 2.4
		Construction.boite(racine, Vector3(22.0 - e * 2.0, 2.2, 6.0), Vector3(0, y + 1.1, 4.0), _couleur("mur"))
		Construction.boite(racine, Vector3(22.6 - e * 2.0, 0.2, 6.4), Vector3(0, y + 2.3, 4.0), _couleur("toit"))
		var x := -9.0 + e
		while x <= 9.0 - e:
			Construction.boite(racine, Vector3(1.2, 1.1, 0.06), Vector3(x, y + 1.15, 7.02), Color(0.65, 0.85, 0.95), 0.25)
			x += 2.0
	# Massifs fleuris
	var fleurs: Array[Color] = [Color(0.95, 0.3, 0.45), Color(1.0, 0.8, 0.2), Color(0.65, 0.4, 0.9)]
	for cote: float in [-1.0, 1.0]:
		Construction.boite(racine, Vector3(6.0, 0.35, 0.7), Vector3(cote * 7.0, 0.18, zm + 0.8), Color(0.35, 0.55, 0.28))
		for i in 12:
			Construction.boite(racine, Vector3(0.18, 0.18, 0.18), Vector3(cote * 7.0 - 2.75 + i * 0.5, 0.45, zm + 0.8), fleurs[i % 3])
	# Drapeaux
	if rang >= 2:
		for i in 3:
			var x := -9.5 + i * 1.2
			Construction.cylindre(racine, 0.05, 4.4, Vector3(x, 2.2, zm + 2.6), Palette.METAL)
			Construction.boite(racine, Vector3(0.9, 0.55, 0.03), Vector3(x + 0.5, 4.05, zm + 2.6), fleurs[(i + rang) % 3])
	# Auvent à colonnes devant l'entrée
	if rang >= 3:
		for x: float in [-2.6, 2.6]:
			Construction.cylindre(racine, 0.2, 3.2, Vector3(x, 1.6, zm + 1.8), Color(0.95, 0.94, 0.9))
		Construction.boite(racine, Vector3(6.0, 0.25, 2.2), Vector3(0, 3.32, zm + 1.1), _couleur("toit"))
	# Fontaine
	if rang >= 4:
		Construction.cylindre(racine, 1.4, 0.4, Vector3(9.5, 0.2, zm + 2.4), Color(0.8, 0.8, 0.82))
		Construction.cylindre(racine, 1.2, 0.1, Vector3(9.5, 0.43, zm + 2.4), Color(0.35, 0.7, 0.95))
		Construction.cylindre(racine, 0.18, 1.4, Vector3(9.5, 0.9, zm + 2.4), Color(0.8, 0.8, 0.82))
		Construction.cylindre(racine, 0.5, 0.15, Vector3(9.5, 1.6, zm + 2.4), Color(0.35, 0.7, 0.95))


static func _exterieur(racine: Node3D) -> void:
	# Pelouse, trottoir, parking, route
	Construction.boite(racine, Vector3(PlanNantes.X_AILE * 2.0 + 2.0, 0.02, 3.6), Vector3(0, 0.0, 9.8), Color(0.78, 0.76, 0.72))
	# En ligne, le sol et la route sont ceux de la carte ronde (MondeRond) ; en solo, la rue droite d'avant.
	if not MondeJeu.en_ligne:
		Construction.boite_solide(racine, Vector3(200, 0.2, 140), Vector3(0, -0.12, 0), Color(0.45, 0.72, 0.38))
		Construction.boite(racine, Vector3(200, 0.02, 4.0), Vector3(0, 0.0, PlanNantes.ROUTE_Z), Color(0.3, 0.31, 0.35))
		for i in 36:
			Construction.boite(racine, Vector3(1.6, 0.025, 0.15), Vector3(-86.0 + i * 5.0, 0.0, PlanNantes.ROUTE_Z), Color(0.95, 0.93, 0.85))
		Construction.boite(racine, Vector3(14, 0.02, 5.0), Vector3(-6.5, 0.0, 18.6), Color(0.36, 0.37, 0.41))
		for i in 5:
			Construction.boite(racine, Vector3(0.1, 0.025, 4.0), Vector3(-12.5 + i * 3.0, 0.0, 18.6), Color.WHITE)
		Modeles.vehicule(racine, "sedan", Vector3(-11.0, 0, 18.6), 180.0)
		Modeles.vehicule(racine, "hatchback-sports", Vector3(-5.0, 0, 18.6), 180.0)
	# Palette de livraison devant l'entrée
	Construction.boite(racine, Vector3(2.0, 0.12, 1.6), Vector3(PlanNantes.PALETTE.x + 0.6, 0.06, PlanNantes.PALETTE.z + 0.3), Palette.BOIS)
	# Arbres
	var cote := PlanNantes.X_MAX + 5.0
	for pos: Vector3 in [Vector3(-16, 0, 11), Vector3(16, 0, 10), Vector3(-cote, 0, -4), Vector3(cote, 0, -6),
			Vector3(9, 0, 22), Vector3(-20, 0, 19), Vector3(-15, 0, -13), Vector3(4, 0, -14), Vector3(40, 0, 10), Vector3(-40, 0, 19)]:
		# En ligne, ceux qui tomberaient sur la route circulaire sont retirés.
		if MondeJeu.en_ligne and (absf(pos.x) > 30.0 or pos.z > 18.0):
			continue
		_arbre(racine, pos)


static func _arbre(racine: Node3D, pos: Vector3) -> void:
	var a := Node3D.new()
	a.position = pos
	racine.add_child(a)
	Construction.cylindre(a, 0.22, 2.2, Vector3(0, 1.1, 0), Palette.BOIS)
	Construction.sphere(a, 1.4, Vector3(0, 3.0, 0), Palette.PLANTE)
	Construction.sphere(a, 1.0, Vector3(0.6, 3.8, 0.3), Palette.PLANTE.lightened(0.12))
	Construction.collision_boite(a, Vector3(0.5, 2.5, 0.5), Vector3(0, 1.25, 0))


static func _sols_et_plafond(racine: Node3D) -> void:
	var largeur := PlanNantes.X_MAX - PlanNantes.X_MIN
	var aile := PlanNantes.X_AILE - PlanNantes.X_OUEST
	# Sol et plafond : aile des salles (z -10..0) puis aile d'accueil (z 0..8)
	for bloc: Array in [[largeur, -10.0, 0.0, 0.0], [aile, 0.0, 8.0, (PlanNantes.X_AILE + PlanNantes.X_OUEST) * 0.5]]:
		var l: float = bloc[0]
		var profondeur: float = bloc[2] - bloc[1]
		var centre := Vector3(bloc[3], 0, (bloc[1] + bloc[2]) * 0.5)
		Construction.boite_solide(racine, Vector3(l, 0.2, profondeur), centre + Vector3(0, -0.09, 0), _couleur("sol"))
		Construction.boite(racine, Vector3(l, 0.2, profondeur), centre + Vector3(0, PlanNantes.HAUTEUR_MUR + 0.1, 0), Palette.PLAFOND)
		Construction.boite(racine, Vector3(l + 0.8, 0.3, profondeur + 0.4), centre + Vector3(0, PlanNantes.HAUTEUR_MUR + 0.35, 0), _couleur("toit"))
	# Revêtements par zone (légèrement au-dessus du sol)
	Construction.boite(racine, Vector3(largeur, 0.02, 3.0), Vector3(0, 0.02, -1.5), Color(0.86, 0.84, 0.8))   # couloir
	Construction.boite(racine, Vector3(10, 0.02, 8.0), Vector3(0, 0.02, 4.0), Color(0.9, 0.87, 0.8))     # hall
	Construction.boite(racine, Vector3(7, 0.02, 8.0), Vector3(8.5, 0.02, 4.0), Color(0.62, 0.8, 0.78))  # pause
	Construction.boite(racine, Vector3(3.0, 0.025, 2.0), Vector3(0, 0.03, 6.6), Palette.MUR_BAS)          # tapis d'accueil

static func _murs(racine: Node3D) -> void:
	var e := PlanNantes.EPAISSEUR
	# Murs extérieurs (fenêtres sur les façades)
	var a := PlanNantes.X_AILE
	var o := PlanNantes.X_OUEST
	_mur_x(racine, PlanNantes.Z_MAX, o, a, [[0.0, 2.4]], true)
	_mur_x(racine, PlanNantes.Z_MIN, PlanNantes.X_MIN, PlanNantes.X_MAX, [], true)
	_mur_z(racine, PlanNantes.X_MIN, PlanNantes.Z_MIN, 0.0, [], true)
	_mur_z(racine, PlanNantes.X_MAX, PlanNantes.Z_MIN, 0.0, [], true)
	_mur_z(racine, o, 0.0, PlanNantes.Z_MAX, [], true)
	_mur_z(racine, a, 0.0, PlanNantes.Z_MAX, [], true)
	# Façades de l'aile des salles, de part et d'autre de l'accueil
	if PlanNantes.X_MIN < o - 0.1:
		_mur_x(racine, 0.0, PlanNantes.X_MIN, o, [], true)
	if PlanNantes.X_MAX > a + 0.1:
		_mur_x(racine, 0.0, a, PlanNantes.X_MAX, [], true)
	# Couloir / salles de classe
	var portes: Array = []
	for x in PlanNantes.PORTES_SALLES_X:
		portes.append([x, 1.6])
	_mur_x(racine, -3.0, PlanNantes.X_MIN + e, PlanNantes.X_MAX - e, portes, false)
	for s in range(1, PlanNantes.CENTRES_SALLES_X.size()):
		_mur_z(racine, PlanNantes.X_MIN + PlanNantes.LARGEUR_SALLE * s, PlanNantes.Z_MIN + e, -3.0, [], false)
	# Bureau et salle de pause
	if PlanNantes.AVEC_BUREAU:
		_mur_x(racine, 0.0, -a + e, -5.0, [[-8.0, 1.4]], false)
		_mur_z(racine, -5.0, 0.0, PlanNantes.Z_MAX - e, [], false)
	_mur_x(racine, 0.0, 5.0, a - e, [[8.0, 1.4]], false)
	_mur_z(racine, 5.0, 0.0, PlanNantes.Z_MAX - e, [], false)


## Mur parallèle à l'axe X (à la profondeur z), de x1 à x2, avec ouvertures [centre_x, largeur].
static func _mur_x(racine: Node3D, z: float, x1: float, x2: float, ouvertures: Array, exterieur: bool) -> void:
	var segments := _segments(x1, x2, ouvertures)
	for s: Vector2 in segments:
		var longueur := s.y - s.x
		if longueur > 0.01:
			_bloc_mur(racine, Vector3(longueur, PlanNantes.HAUTEUR_MUR, PlanNantes.EPAISSEUR), Vector3((s.x + s.y) * 0.5, PlanNantes.HAUTEUR_MUR * 0.5, z), true)
	for o: Array in ouvertures:
		var h := PlanNantes.HAUTEUR_MUR - PlanNantes.HAUTEUR_PORTE
		_bloc_mur(racine, Vector3(float(o[1]), h, PlanNantes.EPAISSEUR), Vector3(float(o[0]), PlanNantes.HAUTEUR_PORTE + h * 0.5, z), true)
	if exterieur:
		var pas := 3.0
		var x := x1 + 2.0
		while x < x2 - 1.5:
			var libre := true
			for o: Array in ouvertures:
				if absf(x - float(o[0])) < float(o[1]) * 0.5 + 1.2:
					libre = false
			if libre:
				for cote: float in [-1.0, 1.0]:
					var zz := z + cote * (PlanNantes.EPAISSEUR * 0.5 + 0.015)
					Construction.boite(racine, Vector3(1.7, 1.4, 0.03), Vector3(x, 1.75, zz), Color.WHITE)
					Construction.boite(racine, Vector3(1.5, 1.2, 0.04), Vector3(x, 1.75, zz), Palette.FENETRE, 1.0)
			x += pas


## Mur parallèle à l'axe Z (à l'abscisse x), de z1 à z2.
static func _mur_z(racine: Node3D, x: float, z1: float, z2: float, ouvertures: Array, exterieur: bool) -> void:
	for s: Vector2 in _segments(z1, z2, ouvertures):
		var longueur := s.y - s.x
		if longueur > 0.01:
			_bloc_mur(racine, Vector3(PlanNantes.EPAISSEUR, PlanNantes.HAUTEUR_MUR, longueur), Vector3(x, PlanNantes.HAUTEUR_MUR * 0.5, (s.x + s.y) * 0.5), false)
	if exterieur:
		var z := z1 + 2.0
		while z < z2 - 1.5:
			for cote: float in [-1.0, 1.0]:
				var xx := x + cote * (PlanNantes.EPAISSEUR * 0.5 + 0.015)
				Construction.boite(racine, Vector3(0.03, 1.4, 1.7), Vector3(xx, 1.75, z), Color.WHITE)
				Construction.boite(racine, Vector3(0.04, 1.2, 1.5), Vector3(xx, 1.75, z), Palette.FENETRE, 1.0)
			z += 3.0


static func _segments(debut: float, fin: float, ouvertures: Array) -> Array[Vector2]:
	var bornes: Array[Vector2] = []
	var curseur := debut
	var triees := ouvertures.duplicate()
	triees.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for o: Array in triees:
		var g := float(o[0]) - float(o[1]) * 0.5
		bornes.append(Vector2(curseur, g))
		curseur = float(o[0]) + float(o[1]) * 0.5
	bornes.append(Vector2(curseur, fin))
	return bornes


## Bloc de mur avec soubassement coloré sur les deux faces.
static func _bloc_mur(racine: Node3D, taille: Vector3, centre: Vector3, le_long_de_x: bool) -> void:
	Construction.boite_solide(racine, taille, centre, _couleur("mur"))
	if centre.y > PlanNantes.HAUTEUR_PORTE:
		return
	var h := 1.0
	if le_long_de_x:
		Construction.boite(racine, Vector3(taille.x, h, taille.z + 0.04), Vector3(centre.x, h * 0.5, centre.z), _couleur("bas"))
	else:
		Construction.boite(racine, Vector3(taille.x + 0.04, h, taille.z), Vector3(centre.x, h * 0.5, centre.z), _couleur("bas"))


static func _mobilier(racine: Node3D) -> void:
	# Hall : plantes, bancs d'attente, porte-manteau
	Modeles.meuble(racine, "pottedPlant", Vector3(-4.4, 0, 7.4))
	Modeles.meuble(racine, "pottedPlant", Vector3(4.4, 0, 7.4))
	Modeles.meuble(racine, "bench", Vector3(-4.3, 0, 4.5), 90.0)
	Modeles.meuble(racine, "coatRackStanding", Vector3(4.4, 0, 0.6))
	Construction.collision_boite(racine, Vector3(0.6, 1.2, 1.6), Vector3(-4.3, 0.6, 4.5))
	# Couloir
	Modeles.meuble(racine, "pottedPlant", Vector3(-11.5, 0, -0.5))
	Modeles.meuble(racine, "pottedPlant", Vector3(11.5, 0, -0.5))
	Modeles.meuble(racine, "trashcan", Vector3(-0.6, 0, -2.6))
	# Bureau du directeur (avec le téléphone), à partir de la 2e ville
	if PlanNantes.AVEC_BUREAU:
		Modeles.meuble(racine, "desk", PlanNantes.TELEPHONE_BUREAU + Vector3(0, 0, -0.15), 180.0)
		Construction.collision_boite(racine, Vector3(1.5, 0.8, 0.8), PlanNantes.TELEPHONE_BUREAU + Vector3(0, 0.4, -0.15))
		Modeles.meuble(racine, "chairDesk", PlanNantes.TELEPHONE_BUREAU + Vector3(0, 0, -1.0), 180.0)
		Modeles.meuble(racine, "bookcaseClosedWide", Vector3(-11.6, 0, 3.5), 90.0)
		Construction.collision_boite(racine, Vector3(0.6, 2.0, 1.8), Vector3(-11.6, 1.0, 3.5))
		Modeles.meuble(racine, "pottedPlant", Vector3(-11.4, 0, 7.4))
		Modeles.meuble(racine, "loungeChair", Vector3(-7.5, 0, 6.4), 200.0)
	# Salle de pause
	Modeles.meuble(racine, "kitchenBar", PlanNantes.MACHINE_CAFE + Vector3(0.2, 0, 0), -90.0)
	Modeles.meuble(racine, "kitchenBar", PlanNantes.MACHINE_CAFE + Vector3(0.2, 0, 1.0), -90.0)
	Modeles.meuble(racine, "kitchenFridgeLarge", Vector3(11.4, 0, 6.8), -90.0)
	Construction.collision_boite(racine, Vector3(0.9, 1.0, 3.0), Vector3(11.3, 0.5, 5.3))
	Modeles.meuble(racine, "loungeSofa", Vector3(7.5, 0, 7.2), 180.0)
	Modeles.meuble(racine, "tableCoffee", Vector3(7.5, 0, 5.8))
	Construction.collision_boite(racine, Vector3(2.6, 0.8, 1.1), Vector3(7.5, 0.4, 7.3))
	Modeles.meuble(racine, "pottedPlant", Vector3(5.6, 0, 7.4))
	# Salles de classe : bureau du formateur, plantes, poubelles
	for s in PlanNantes.CENTRES_SALLES_X.size():
		var cx: float = PlanNantes.CENTRES_SALLES_X[s]
		Modeles.meuble(racine, "desk", Vector3(cx + 2.8, 0, -9.0), 0.0)
		Construction.collision_boite(racine, Vector3(1.5, 0.8, 0.8), Vector3(cx + 2.8, 0.4, -9.0))
		var bord := 1.0 if cx > 0.0 else -1.0
		Modeles.meuble(racine, "pottedPlant", Vector3(cx + bord * 5.4, 0, -9.5))
		Modeles.meuble(racine, "bookcaseOpenLow", Vector3(cx + bord * 5.5, 0, -6.0), -90.0 * bord)


static func _enseignes(racine: Node3D) -> void:
	_texte(racine, Textes.t("ecole.enseigne", {"ville": str(DonneesEcoles.ECOLES[_ville]["nom"])}),
		Vector3(0, 3.9 if DonneesEcoles.ORDRE.find(_ville) >= 3 else 2.75,
			PlanNantes.Z_MAX + (2.25 if DonneesEcoles.ORDRE.find(_ville) >= 3 else 0.16)), 0.0, 96, _couleur("enseigne"))
	var salles: Array = DonneesEcoles.definition(_ville)["salles"]
	for s in salles.size():
		_texte(racine, str(salles[s]["nom"]), Vector3(PlanNantes.PORTES_SALLES_X[s], 2.6, -2.88), 0.0, 56, Palette.TEXTE)
	if PlanNantes.AVEC_BUREAU:
		_texte(racine, Textes.t("ecole.bureau"), Vector3(-8.0, 2.6, -0.12), 180.0, 48, Palette.TEXTE)
	_texte(racine, Textes.t("ecole.pause"), Vector3(8.0, 2.6, -0.12), 180.0, 48, Palette.TEXTE)
	_texte(racine, Textes.t("ecole.accueil"), Vector3(0, 2.75, 1.2), 0.0, 64, Palette.ACCENT_2)


static func _texte(racine: Node3D, texte: String, pos: Vector3, rot_y: float, taille: int, couleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texte
	l.font = StyleJeu.police_noire
	l.font_size = taille
	l.outline_size = 16
	l.modulate = couleur
	l.outline_modulate = Color(0.1, 0.08, 0.15, 0.9)
	l.pixel_size = 0.005
	l.position = pos
	l.rotation_degrees.y = rot_y
	racine.add_child(l)
	return l


## Plafonniers et lumières. Renvoie les lumières de chaque salle de classe.
static func _lumieres(racine: Node3D) -> Array:
	var par_salle: Array = []
	var points := [
		[Vector3(0, 0, 5.5), -1], [Vector3(0, 0, 1.8), -1], [Vector3(8.5, 0, 4), -1],
	]
	if PlanNantes.AVEC_BUREAU:
		points.append([Vector3(-8.5, 0, 4), -1])
	var x := PlanNantes.X_MIN + 6.0
	while x < PlanNantes.X_MAX:
		points.append([Vector3(x, 0, -1.5), -1])
		x += 12.0
	for s in PlanNantes.CENTRES_SALLES_X.size():
		par_salle.append([])
		# Une lampe par salle en mode performance, deux en mode qualité.
		var cx: float = PlanNantes.CENTRES_SALLES_X[s]
		if Parametres.graphismes_eleves:
			points.append([Vector3(cx - 2.5, 0, -6.5), s])
			points.append([Vector3(cx + 2.5, 0, -6.5), s])
		else:
			points.append([Vector3(cx, 0, -6.5), s])
	for point: Array in points:
		var pos: Vector3 = point[0]
		var salle: int = point[1]
		var plafonnier := Construction.boite(racine, Vector3(1.4, 0.04, 0.6), Vector3(pos.x, PlanNantes.HAUTEUR_MUR - 0.02, pos.z),
			Color(1.0, 0.93, 0.8), 1.4)
		var lampe := OmniLight3D.new()
		lampe.position = Vector3(pos.x, PlanNantes.HAUTEUR_MUR - 0.4, pos.z)
		lampe.omni_range = 7.5
		lampe.light_energy = Ambiance.LAMPE_ENERGIE * Ambiance.facteur_rendu()
		lampe.light_color = Ambiance.LAMPE
		lampe.distance_fade_enabled = true
		lampe.distance_fade_begin = 28.0
		racine.add_child(lampe)
		if salle >= 0:
			(par_salle[salle] as Array).append(lampe)
			(par_salle[salle] as Array).append(plafonnier)
	return par_salle
