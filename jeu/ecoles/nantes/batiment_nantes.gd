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
	var facade := Node3D.new()
	facade.name = "Facade"
	racine.add_child(facade)
	FacadeEcole.construire(facade, ville)
	FusionDecor.fusionner(facade)
	_abords(racine)
	_sols_et_plafond(racine)
	_murs(racine)
	_mobilier(racine)
	_enseignes(racine)
	return _lumieres(racine)


const DALLAGE := Color(0.78, 0.76, 0.72)
const ENROBE := Color(0.36, 0.37, 0.41)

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


## Parvis, cour, allée de livraison et ornements : plus la ville est loin, plus ils sont soignés.
static func _abords(racine: Node3D) -> void:
	var rang := DonneesEcoles.ORDRE.find(_ville)
	var facade := PlanNantes.Z_FACADE
	# Portes au bout des ailes : un cheminement jusqu'au trottoir
	for cote: int in [-1, 1]:
		if (PlanNantes.AILE_OUEST if cote < 0 else PlanNantes.AILE_EST) == 0:
			continue
		var porte := PlanNantes.porte_aile(cote)
		var longueur := 11.6 - porte.z
		Construction.boite(racine, Vector3(2.6, 0.02, longueur), Vector3(porte.x, 0.008, porte.z + longueur * 0.5), DALLAGE)
	if PlanNantes.AVEC_ALLEE:
		# Allée centrale, parvis devant la porte, pelouse et arbres de part et d'autre
		var profondeur := 11.6 - facade
		Construction.boite(racine, Vector3(5.0, 0.02, profondeur), Vector3(0, 0.01, facade + profondeur * 0.5), DALLAGE)
		Construction.boite(racine, Vector3(11.0, 0.02, 4.0), Vector3(0, 0.012, facade + 2.0), DALLAGE)
		# Allée de livraison
		var depart := PlanNantes.PALETTE.z - 1.8
		var fin := PlanNantes.ROUTE_Z - 2.0
		Construction.boite(racine, Vector3(PlanNantes.LARGEUR_ALLEE, 0.02, fin - depart),
			Vector3(PlanNantes.X_ALLEE, 0.016, (depart + fin) * 0.5), ENROBE)
		var z := facade + 7.0
		while z < 6.0:
			for x: float in [-10.5, 11.0]:
				_arbre(racine, Vector3(x, 0, z))
			Modeles.meuble(racine, "bench", Vector3(-4.0, 0, z + 3.0), 90.0)
			z += 8.0
	# Massifs fleuris le long de l'accueil
	if rang >= 1:
		var fleurs: Array[Color] = [Color(0.95, 0.3, 0.45), Color(1.0, 0.8, 0.2), Color(0.65, 0.4, 0.9)]
		for x: float in [-8.5, 10.9]:
			if x < PlanNantes.X_OUEST:
				continue
			var largeur := 5.0 if x < 0.0 else 2.0
			Construction.boite(racine, Vector3(largeur, 0.35, 0.7), Vector3(x, 0.18, facade + 0.8), FacadeEcole.CADRE)
			var nb := int(largeur / 0.5) - 1
			for i in nb:
				Construction.boite(racine, Vector3(0.18, 0.18, 0.18), Vector3(x - (nb - 1) * 0.25 + i * 0.5, 0.45, facade + 0.8), fleurs[i % 3])
	# Drapeaux
	if rang >= 2:
		var couleurs: Array[Color] = [_couleur("enseigne"), _couleur("bas"), Color.WHITE]
		for i in 3:
			var x := -9.5 + i * 1.2
			Construction.cylindre(racine, 0.05, 4.4, Vector3(x, 2.2, 10.6), Palette.METAL)
			Construction.boite(racine, Vector3(0.9, 0.55, 0.03), Vector3(x + 0.5, 4.05, 10.6), couleurs[i])
	# Fontaine dans la cour
	if rang >= 4:
		var centre := Vector3(-7.5, 0, facade + 12.0)
		Construction.cylindre(racine, 1.4, 0.4, centre + Vector3(0, 0.2, 0), Color(0.8, 0.8, 0.82))
		Construction.cylindre(racine, 1.2, 0.1, centre + Vector3(0, 0.43, 0), Color(0.35, 0.7, 0.95))
		Construction.cylindre(racine, 0.18, 1.4, centre + Vector3(0, 0.9, 0), Color(0.8, 0.8, 0.82))
		Construction.cylindre(racine, 0.5, 0.15, centre + Vector3(0, 1.6, 0), Color(0.35, 0.7, 0.95))
		Construction.collision_boite(racine, Vector3(2.4, 0.6, 2.4), centre + Vector3(0, 0.3, 0))


static func _exterieur(racine: Node3D) -> void:
	# Pelouse, trottoir, parking, route
	Construction.boite(racine, Vector3(PlanNantes.X_BORD * 2.0 + 2.0, 0.02, 3.6), Vector3(0, 0.0, 9.8), DALLAGE)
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
	var cote := PlanNantes.X_BORD + 4.0
	var derriere := PlanNantes.Z_FOND - 3.0
	for pos: Vector3 in [Vector3(-19.5, 0, 11), Vector3(19.5, 0, 10), Vector3(-cote, 0, -4), Vector3(cote, 0, -6),
			Vector3(9, 0, 22), Vector3(-20, 0, 19), Vector3(-7, 0, derriere), Vector3(5, 0, derriere - 1.0),
			Vector3(40, 0, 10), Vector3(-40, 0, 19)]:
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
	var emprises := PlanNantes.emprises(PlanNantes.SALLES.size(), PlanNantes.AVEC_BUREAU)
	for i in emprises.size():
		var r := emprises[i]
		var centre := Vector3(r.get_center().x, 0, r.get_center().y)
		Construction.boite_solide(racine, Vector3(r.size.x, 0.2, r.size.y), centre + Vector3(0, -0.09, 0), _couleur("sol"))
		Construction.boite(racine, Vector3(r.size.x, 0.2, r.size.y), centre + Vector3(0, PlanNantes.HAUTEUR_MUR + 0.1, 0), Palette.PLAFOND)
		# Bandeau de toiture (décalé d'un cheveu d'une emprise à l'autre pour éviter le scintillement)
		Construction.boite(racine, Vector3(r.size.x + 0.3, 0.35, r.size.y + 0.3),
			centre + Vector3(0, PlanNantes.HAUTEUR_MUR + 0.275 + i * 0.002, 0), FacadeEcole.CADRE)
	# Revêtements par zone (légèrement au-dessus du sol)
	var h := PlanNantes.HZ
	var couloir := Color(0.86, 0.84, 0.8)
	Construction.boite(racine, Vector3(PlanNantes.bord_fond(PlanNantes.SALLES.size()) * 2.0, 0.02, 3.0),
		Vector3(0, 0.02, PlanNantes.Z_COULOIR), couloir)
	for cote: int in [-1, 1]:
		var longueur := PlanNantes.porte_aile(cote).z - h
		if longueur > 0.0:
			Construction.boite(racine, Vector3(3.0, 0.02, longueur), Vector3(cote * PlanNantes.X_COULOIR_AILE, 0.02, h + longueur * 0.5), couloir)
	Construction.boite(racine, Vector3(10, 0.02, 8.0), Vector3(0, 0.02, h + 4.0), Color(0.9, 0.87, 0.8))     # hall
	Construction.boite(racine, Vector3(7, 0.02, 8.0), Vector3(8.5, 0.02, h + 4.0), Color(0.62, 0.8, 0.78))  # pause
	Construction.boite(racine, Vector3(3.0, 0.025, 2.0), Vector3(0, 0.03, h + 6.6), Palette.MUR_BAS)          # tapis d'accueil


static func _murs(racine: Node3D) -> void:
	var e := PlanNantes.EPAISSEUR
	var h := PlanNantes.HZ
	var f := PlanNantes.Z_FACADE
	var fond := PlanNantes.Z_FOND
	var cloison := h - PlanNantes.LARGEUR_COULOIR
	var a := PlanNantes.X_AILE
	var o := PlanNantes.X_OUEST
	var b := PlanNantes.X_BORD
	var cour := PlanNantes.X_COUR
	var couloir_aile := PlanNantes.X_COULOIR_AILE

	# Salles d'angle et bouts du couloir du fond
	var bf := PlanNantes.bord_fond(PlanNantes.SALLES.size())
	var interieur := bf - PlanNantes.LARGEUR_SALLE
	for s: int in 2:
		var cote := -1.0 if s == 0 else 1.0
		var x1 := minf(cote * interieur, cote * bf)
		var x2 := maxf(cote * interieur, cote * bf)
		_mur_x(racine, fond, x1, x2, [], true)
		_mur_z(racine, cote * bf, fond, h, [], true)
		if interieur > 0.0:
			_mur_z(racine, cote * interieur, fond, cloison, [], true)
		_mur_x(racine, cloison, x1 + e * 0.5, x2 - e * 0.5, [[PlanNantes.devant_porte(s).x, 1.6]], false)
	if interieur > 0.0:
		_mur_x(racine, cloison, -interieur, interieur, [], true)
	else:
		_mur_z(racine, 0.0, fond + e, cloison, [], false)

	# Côté sud du couloir du fond, hors accueil : passage vers les ailes
	if PlanNantes.AILE_OUEST > 0:
		_mur_x(racine, h, -b, -cour, [[-couloir_aile, 2.8]], false)
		_mur_x(racine, h, -cour, o, [], true)
	else:
		_mur_x(racine, h, -bf, o, [], true)
	if PlanNantes.AILE_EST > 0:
		_mur_x(racine, h, a, cour, [], true)
		_mur_x(racine, h, cour, b, [[couloir_aile, 2.8]], false)
	else:
		_mur_x(racine, h, a, maxf(bf, a), [], true)

	# Accueil
	_mur_x(racine, f, o, a, [[0.0, 2.4]], true)
	_mur_z(racine, o, h, f, [], true)
	_mur_z(racine, a, h, f, [], true)
	if PlanNantes.AVEC_BUREAU:
		_mur_x(racine, h, -a + e, -5.0, [[-8.0, 1.4]], false)
		_mur_z(racine, -5.0, h, f - e, [], false)
	_mur_x(racine, h, 5.0, a - e, [[8.0, 1.4]], false)
	_mur_z(racine, 5.0, h, f - e, [], false)

	# Ailes
	for cote: int in [-1, 1]:
		var n := PlanNantes.AILE_OUEST if cote < 0 else PlanNantes.AILE_EST
		if n == 0:
			continue
		var bout := PlanNantes.porte_aile(cote).z
		var x_salles := minf(cote * PlanNantes.X_CLOISON, cote * b)
		var portes: Array = []
		for k in n:
			var salle := 2 + 2 * k + (0 if cote < 0 else 1)
			portes.append([PlanNantes.devant_porte(salle).z, 1.6])
			if k > 0:
				_mur_x(racine, h + PlanNantes.LARGEUR_SALLE * k, x_salles, x_salles + PlanNantes.PROFONDEUR_SALLE, [], false)
		_mur_z(racine, cote * b, h, bout, [], true)
		_mur_z(racine, cote * cour, h, bout, [], true)
		_mur_z(racine, cote * PlanNantes.X_CLOISON, h, bout - e * 0.5, portes, false)
		# Bout de l'aile, avec la porte sur la cour
		_mur_x(racine, bout, minf(cote * cour, cote * b), maxf(cote * cour, cote * b),
			[[cote * couloir_aile, PlanNantes.LARGEUR_PORTE_AILE]], true)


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
					Construction.boite(racine, Vector3(1.9, 1.55, 0.03), Vector3(x, 1.75, zz), FacadeEcole.CADRE)
					Construction.boite(racine, Vector3(1.74, 1.4, 0.04), Vector3(x, 1.75, zz), Palette.FENETRE, 1.0)
					Construction.boite(racine, Vector3(0.07, 1.4, 0.05), Vector3(x, 1.75, zz), FacadeEcole.CADRE)
			x += pas


## Mur parallèle à l'axe Z (à l'abscisse x), de z1 à z2, avec ouvertures [centre_z, largeur].
static func _mur_z(racine: Node3D, x: float, z1: float, z2: float, ouvertures: Array, exterieur: bool) -> void:
	for s: Vector2 in _segments(z1, z2, ouvertures):
		var longueur := s.y - s.x
		if longueur > 0.01:
			_bloc_mur(racine, Vector3(PlanNantes.EPAISSEUR, PlanNantes.HAUTEUR_MUR, longueur), Vector3(x, PlanNantes.HAUTEUR_MUR * 0.5, (s.x + s.y) * 0.5), false)
	for o: Array in ouvertures:
		var h := PlanNantes.HAUTEUR_MUR - PlanNantes.HAUTEUR_PORTE
		_bloc_mur(racine, Vector3(PlanNantes.EPAISSEUR, h, float(o[1])), Vector3(x, PlanNantes.HAUTEUR_PORTE + h * 0.5, float(o[0])), false)
	if exterieur:
		var z := z1 + 2.0
		while z < z2 - 1.5:
			for cote: float in [-1.0, 1.0]:
				var xx := x + cote * (PlanNantes.EPAISSEUR * 0.5 + 0.015)
				Construction.boite(racine, Vector3(0.03, 1.55, 1.9), Vector3(xx, 1.75, z), FacadeEcole.CADRE)
				Construction.boite(racine, Vector3(0.04, 1.4, 1.74), Vector3(xx, 1.75, z), Palette.FENETRE, 1.0)
				Construction.boite(racine, Vector3(0.05, 1.4, 0.07), Vector3(xx, 1.75, z), FacadeEcole.CADRE)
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
	# Tout ce qui suit dans l'accueil est mesuré depuis le fond de l'accueil.
	var h := PlanNantes.HZ
	var accueil := Node3D.new()
	accueil.position.z = h
	racine.add_child(accueil)
	# Hall : plantes, bancs d'attente, porte-manteau
	Modeles.meuble(accueil, "pottedPlant", Vector3(-4.4, 0, 7.4))
	Modeles.meuble(accueil, "pottedPlant", Vector3(4.4, 0, 7.4))
	Modeles.meuble(accueil, "bench", Vector3(-4.3, 0, 4.5), 90.0)
	Modeles.meuble(accueil, "coatRackStanding", Vector3(4.4, 0, 0.6))
	Construction.collision_boite(accueil, Vector3(0.6, 1.2, 1.6), Vector3(-4.3, 0.6, 4.5))
	# Couloir du fond
	var bout := PlanNantes.bord_fond(PlanNantes.SALLES.size()) - 0.5
	Modeles.meuble(accueil, "pottedPlant", Vector3(-bout, 0, -0.5))
	Modeles.meuble(accueil, "pottedPlant", Vector3(bout, 0, -0.5))
	Modeles.meuble(accueil, "trashcan", Vector3(-0.6, 0, -2.6))
	# Bureau du directeur (avec le téléphone), à partir de la 2e ville
	if PlanNantes.AVEC_BUREAU:
		var telephone := PlanNantes.TELEPHONE_BUREAU - Vector3(0, 0, h)
		Modeles.meuble(accueil, "desk", telephone + Vector3(0, 0, -0.15), 180.0)
		Construction.collision_boite(accueil, Vector3(1.5, 0.8, 0.8), telephone + Vector3(0, 0.4, -0.15))
		Modeles.meuble(accueil, "chairDesk", telephone + Vector3(0, 0, -1.0), 180.0)
		Modeles.meuble(accueil, "bookcaseClosedWide", Vector3(-11.6, 0, 3.5), 90.0)
		Construction.collision_boite(accueil, Vector3(0.6, 2.0, 1.8), Vector3(-11.6, 1.0, 3.5))
		Modeles.meuble(accueil, "pottedPlant", Vector3(-11.4, 0, 7.4))
		Modeles.meuble(accueil, "loungeChair", Vector3(-7.5, 0, 6.4), 200.0)
	# Salle de pause
	var cafe := PlanNantes.MACHINE_CAFE - Vector3(0, 0, h)
	Modeles.meuble(accueil, "kitchenBar", cafe + Vector3(0.2, 0, 0), -90.0)
	Modeles.meuble(accueil, "kitchenBar", cafe + Vector3(0.2, 0, 1.0), -90.0)
	Modeles.meuble(accueil, "kitchenFridgeLarge", Vector3(11.4, 0, 6.8), -90.0)
	Construction.collision_boite(accueil, Vector3(0.9, 1.0, 3.0), Vector3(11.3, 0.5, 5.3))
	Modeles.meuble(accueil, "loungeSofa", Vector3(7.5, 0, 7.2), 180.0)
	Modeles.meuble(accueil, "tableCoffee", Vector3(7.5, 0, 5.8))
	Construction.collision_boite(accueil, Vector3(2.6, 0.8, 1.1), Vector3(7.5, 0.4, 7.3))
	Modeles.meuble(accueil, "pottedPlant", Vector3(5.6, 0, 7.4))
	# Salles de classe : bureau du formateur, plantes, étagères (côté opposé à la porte)
	for s in PlanNantes.SALLES.size():
		var salle := Node3D.new()
		salle.transform = PlanNantes.SALLES[s]
		racine.add_child(salle)
		Modeles.meuble(salle, "desk", Vector3(2.8, 0, -2.5), 0.0)
		Construction.collision_boite(salle, Vector3(1.5, 0.8, 0.8), Vector3(2.8, 0.4, -2.5))
		var bord := -signf(PlanNantes.PORTES[s])
		Modeles.meuble(salle, "pottedPlant", Vector3(bord * 5.4, 0, -3.0))
		Modeles.meuble(salle, "bookcaseOpenLow", Vector3(bord * 5.5, 0, 0.5), -90.0 * bord)


static func _enseignes(racine: Node3D) -> void:
	var h := PlanNantes.HZ
	var salles: Array = DonneesEcoles.definition(_ville)["salles"]
	for s in salles.size():
		_texte(racine, str(salles[s]["nom"]), PlanNantes.dans_salle(s, PlanNantes.PORTES[s], PlanNantes.PROFONDEUR_SALLE * 0.5 + 0.12, 2.6),
			rad_to_deg(PlanNantes.angle_salle(s)), 56, Palette.TEXTE)
	if PlanNantes.AVEC_BUREAU:
		_texte(racine, Textes.t("ecole.bureau"), Vector3(-8.0, 2.6, h - 0.12), 180.0, 48, Palette.TEXTE)
	_texte(racine, Textes.t("ecole.pause"), Vector3(8.0, 2.6, h - 0.12), 180.0, 48, Palette.TEXTE)
	_texte(racine, Textes.t("ecole.accueil"), Vector3(0, 2.75, h + 1.2), 0.0, 64, Palette.ACCENT_2)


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
	var h := PlanNantes.HZ
	var points := [
		[Vector3(0, 0, h + 5.5), -1], [Vector3(0, 0, h + 1.8), -1], [Vector3(8.5, 0, h + 4.0), -1],
	]
	if PlanNantes.AVEC_BUREAU:
		points.append([Vector3(-8.5, 0, h + 4.0), -1])
	for x: float in [-18.0, -6.0, 6.0, 18.0]:
		if absf(x) < PlanNantes.bord_fond(PlanNantes.SALLES.size()):
			points.append([Vector3(x, 0, PlanNantes.Z_COULOIR), -1])
	for cote: int in [-1, 1]:
		for k in (PlanNantes.AILE_OUEST if cote < 0 else PlanNantes.AILE_EST):
			points.append([Vector3(cote * PlanNantes.X_COULOIR_AILE, 0, h + PlanNantes.LARGEUR_SALLE * (k + 0.5)), -1])
	for s in PlanNantes.SALLES.size():
		par_salle.append([])
		# Une lampe par salle en mode performance, deux en mode qualité.
		if Parametres.graphismes_eleves:
			points.append([PlanNantes.dans_salle(s, -2.5, 0.0), s])
			points.append([PlanNantes.dans_salle(s, 2.5, 0.0), s])
		else:
			points.append([PlanNantes.SALLES[s].origin, s])
	for point: Array in points:
		var pos: Vector3 = point[0]
		var salle: int = point[1]
		var plafonnier := Construction.boite(racine, Vector3(1.4, 0.04, 0.6), Vector3(pos.x, PlanNantes.HAUTEUR_MUR - 0.02, pos.z),
			Color(1.0, 0.93, 0.8), 1.4)
		if salle >= 0:
			plafonnier.rotation.y = PlanNantes.angle_salle(salle)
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
