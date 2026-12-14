class_name LacEcole
extends Node3D
## Le lac derrière une école (débloqué par la renaissance) : eau, roseaux, ponton, cabane de pêche et le chemin qui
## y mène. Construit chez moi (avec les zones de la cabane) comme sur les parcelles des voisins (décor seul).
## Repère : le nœud est au centre du lac ; le ponton et la cabane regardent vers +z, c'est-à-dire vers l'école.

const EAU_Y := 0.035
## Les ombres des poissons nagent juste sous la surface.
const OMBRE_Y := 0.027
## Entre le fond du bâtiment et la berge.
const MARGE_ECOLE := 6.0
## La berge la plus lointaine reste avant le mur d'enceinte (z dans le repère de la parcelle).
const LIMITE_Z := -69.0
const PONTON_LARGEUR := 2.4
## Longueur du ponton au-dessus de l'eau.
const PONTON_AVANCEE := 3.6
const SEGMENTS := 32
const EAU := Color(0.2, 0.55, 0.8, 0.82)
const FOND := Color(0.06, 0.2, 0.32)
const SABLE := Color(0.86, 0.77, 0.55)
const BOIS_SOMBRE := Color(0.4, 0.27, 0.16)

var rayon: float = Equilibrage.PECHE_LAC_RAYON_M
var _ondes: Array[MeshInstance3D] = []
var _temps: float = 0.0
var _zone: Interactif
var _etiquette: Label3D
## Les poissons qui nagent (voir OmbrePoisson) et le temps avant qu'un autre arrive.
var ombres: Array[OmbrePoisson] = []
var _renfort: float = 0.0
var _hasard := RandomNumberGenerator.new()


## Centre du lac dans le repère d'une parcelle, derrière une école de « nb_salles » salles.
static func centre_local(nb_salles: int) -> Vector3:
	var fond := PlanNantes.recul(nb_salles) - PlanNantes.LARGEUR_COULOIR - PlanNantes.PROFONDEUR_SALLE
	var r := Equilibrage.PECHE_LAC_RAYON_M
	return Vector3(0.0, 0.0, maxf(fond - MARGE_ECOLE - r, LIMITE_Z + r))


## Construit le lac dans « parcelle » (repère de l'école) et le chemin qui y mène depuis le devant.
static func construire(parcelle: Node3D, nb_salles: int) -> LacEcole:
	var lac := LacEcole.new()
	lac.position = centre_local(nb_salles)
	parcelle.add_child(lac)
	var decor := Node3D.new()
	lac.add_child(decor)
	lac._eau(decor)
	lac._ponton(decor)
	lac._rives(decor)
	lac._cabane(decor)
	lac._chemin(decor, nb_salles)
	lac._collisions()
	FusionDecor.fusionner(decor)
	lac._ondes_sur_l_eau()
	lac._hasard.randomize()
	for i in Equilibrage.PECHE_OMBRES:
		lac.ajouter_ombre()
	return lac


# ----- Les poissons -----

## Un poisson de plus, tiré avec ma canne chez moi (chez les voisins, c'est du décor).
func ajouter_ombre() -> OmbrePoisson:
	var niveau := EtatJeu.peche.niveau() if is_in_group("mon_lac") else 0
	var o := OmbrePoisson.creer(self, Peche.tirer(_hasard, niveau), rayon - 1.0, _hasard.randi())
	ombres.append(o)
	return o


## Tous les poissons sont remplacés (nouvelle canne : d'autres chances).
func renouveler_ombres() -> void:
	for o in ombres:
		if is_instance_valid(o):
			o.queue_free()
	ombres.clear()
	for i in Equilibrage.PECHE_OMBRES:
		ajouter_ombre()


## Le poisson libre le plus proche de ce point (monde), à moins de « portee » mètres, ou null.
func ombre_proche(point: Vector3, portee: float) -> OmbrePoisson:
	var p := to_local(point)
	var meilleure: OmbrePoisson = null
	for o in ombres:
		if not is_instance_valid(o) or not o.libre():
			continue
		var d := Vector2(o.position.x - p.x, o.position.z - p.z).length()
		if d < portee:
			portee = d
			meilleure = o
	return meilleure


## Ce poisson est pris : il quitte le lac.
func retirer_ombre(o: OmbrePoisson) -> void:
	ombres.erase(o)
	o.queue_free()


## Vrai si ce point (monde) est au-dessus de l'eau.
func dans_l_eau(point: Vector3) -> bool:
	var p := to_local(point)
	return Vector2(p.x, p.z).length() <= rayon - 0.3


## Assez près pour lancer sa ligne.
func pres_du_bord(point: Vector3) -> bool:
	var p := to_local(point)
	return Vector2(p.x, p.z).length() <= rayon + 4.0


## Hauteur de la surface dans le monde.
func surface_y() -> float:
	return to_global(Vector3(0, EAU_Y, 0)).y


func _disque(parent: Node3D, r: float, y: float, matiere: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = 0.012
	mesh.radial_segments = 48
	mesh.rings = 1
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = matiere
	m.position.y = y
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


func _eau(decor: Node3D) -> void:
	_disque(decor, rayon + 0.9, 0.0, Construction.materiau(SABLE))
	_disque(decor, rayon, 0.015, Construction.materiau(FOND))
	var eau := StandardMaterial3D.new()
	eau.albedo_color = EAU
	eau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	eau.metallic = 0.35
	eau.roughness = 0.08
	_disque(self, rayon, EAU_Y, eau)


func _ponton(decor: Node3D) -> void:
	var debut := rayon - PONTON_AVANCEE
	var fin := rayon + 1.0
	var z := debut + 0.2
	while z < fin:
		Construction.boite(decor, Vector3(PONTON_LARGEUR, 0.05, 0.36), Vector3(0, 0.06, z), Palette.BOIS)
		z += 0.42
	for x: float in [-PONTON_LARGEUR * 0.5, PONTON_LARGEUR * 0.5]:
		for pz: float in [debut + 0.1, debut + 1.9, rayon - 0.1]:
			Construction.cylindre(decor, 0.09, 0.75, Vector3(x, 0.36, pz), BOIS_SOMBRE)


## Roseaux, cailloux et nénuphars (jamais devant le ponton).
func _rives(decor: Node3D) -> void:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 41
	for i in 26:
		var a := TAU * i / 26.0 + hasard.randf_range(-0.08, 0.08)
		if cos(a) > 0.55:
			continue   # côté école : la vue reste dégagée
		var p := Vector3(sin(a), 0, cos(a)) * (rayon + 0.25)
		if i % 3 == 0:
			var caillou := Construction.boite(decor, Vector3(0.8, 0.45, 0.6), p + Vector3(0, 0.2, 0), Color(0.55, 0.56, 0.6))
			caillou.rotation = Vector3(0.2, a * 3.0, 0.15)
		else:
			for k in 4:
				var h := hasard.randf_range(0.7, 1.3)
				var q := p + Vector3(hasard.randf_range(-0.35, 0.35), 0, hasard.randf_range(-0.35, 0.35))
				Construction.cylindre(decor, 0.025, h, q + Vector3(0, h * 0.5, 0), Color(0.35, 0.6, 0.25))
				Construction.cylindre(decor, 0.055, 0.22, q + Vector3(0, h, 0), BOIS_SOMBRE)
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		var p := Vector3(sin(a), 0, cos(a)) * rayon * hasard.randf_range(0.45, 0.85)
		if p.z > rayon * 0.3 and absf(p.x) < 3.0:
			continue
		Construction.cylindre(decor, hasard.randf_range(0.25, 0.45), 0.02, p + Vector3(0, EAU_Y + 0.015, 0), Color(0.25, 0.55, 0.28))
		if i % 3 == 0:
			Construction.cylindre(decor, 0.09, 0.1, p + Vector3(0.08, EAU_Y + 0.07, 0), Color(0.98, 0.65, 0.8))


## Place de la cabane (repère du lac) : sur la berge, à droite du ponton vu de l'école.
func place_cabane() -> Vector3:
	return Vector3(rayon * 0.8 + 2.2, 0.0, rayon * 0.7)


func _cabane(decor: Node3D) -> void:
	var c := place_cabane()
	var planche := Color(0.62, 0.44, 0.27)
	Construction.boite(decor, Vector3(4.4, 0.04, 3.4), c + Vector3(0, 0.03, 0), BOIS_SOMBRE)
	Construction.boite_solide(decor, Vector3(4.2, 2.7, 0.18), c + Vector3(0, 1.35, -1.4), planche)
	for x: float in [-2.1, 2.1]:
		Construction.boite_solide(decor, Vector3(0.18, 2.7, 2.4), c + Vector3(x, 1.35, -0.3), planche)
		Construction.cylindre(decor, 0.09, 2.6, c + Vector3(x, 1.3, 1.3), BOIS_SOMBRE)
	for i in 6:   # joints des planches du fond
		Construction.boite(decor, Vector3(4.2, 0.03, 0.02), c + Vector3(0, 0.4 + i * 0.42, -1.3), BOIS_SOMBRE)
	for cote: float in [-1.0, 1.0]:
		var pan := Construction.boite(decor, Vector3(2.6, 0.14, 3.6), c + Vector3(cote * 1.18, 3.1, -0.05), Color(0.7, 0.22, 0.18))
		pan.rotation.z = -cote * 0.34
	Construction.boite(decor, Vector3(3.2, 0.55, 0.12), c + Vector3(0, 2.55, 1.35), Color(0.14, 0.32, 0.42))
	_texte(self, Textes.t("peche.enseigne"), c + Vector3(0, 2.55, 1.43), 64, Color(1.0, 0.9, 0.6))
	# Comptoir et cannes rangées au mur.
	Construction.boite_solide(decor, Vector3(3.0, 0.95, 0.55), c + Vector3(0, 0.48, 0.75), planche)
	Construction.boite(decor, Vector3(3.2, 0.08, 0.7), c + Vector3(0, 0.99, 0.75), BOIS_SOMBRE)
	for i in 5:
		var canne := Construction.cylindre(decor, 0.018, 1.8, c + Vector3(-1.5 + i * 0.28, 1.6, -1.22), Color(0.2, 0.22, 0.26))
		canne.rotation.z = 0.12
	Construction.boite(decor, Vector3(0.9, 0.35, 0.08), c + Vector3(1.1, 1.75, -1.25), Color(0.55, 0.7, 0.75))


## Chemin de terre depuis le devant de l'école jusqu'à la cabane, avec son panneau au bord de la route.
func _chemin(decor: Node3D, nb_salles: int) -> void:
	var terre := Color(0.76, 0.65, 0.46)
	var x := PlanNantes.bord_fond(nb_salles) + 2.0
	var depart := 9.0 - position.z
	var arrivee := place_cabane().z + 3.0
	Construction.boite(decor, Vector3(1.6, 0.012, depart - arrivee), Vector3(x, 0.008, (depart + arrivee) * 0.5), terre)
	var c := place_cabane()
	Construction.boite(decor, Vector3(absf(x - c.x) + 1.6, 0.012, 1.6), Vector3((x + c.x) * 0.5, 0.009, arrivee), terre)
	var panneau := Vector3(x, 0.0, depart + 0.6)
	Construction.cylindre(decor, 0.07, 1.5, panneau + Vector3(0, 0.75, 0), BOIS_SOMBRE)
	Construction.boite(decor, Vector3(2.0, 0.6, 0.08), panneau + Vector3(0, 1.6, 0), Color(0.14, 0.32, 0.42))
	_texte(self, Textes.t("peche.panneau_chemin"), panneau + Vector3(0, 1.6, 0.06), 44, Color.WHITE)


## Un mur invisible tout autour de l'eau, ouvert à l'entrée du ponton, et des garde-fous le long du ponton.
func _collisions() -> void:
	var longueur := TAU * rayon / SEGMENTS + 0.12
	for i in SEGMENTS:
		var a := TAU * i / SEGMENTS
		if cos(a) > 0.0 and absf(sin(a) * rayon) < PONTON_LARGEUR * 0.5:
			continue
		var pivot := Node3D.new()
		pivot.position = Vector3(sin(a), 0.0, cos(a)) * rayon
		pivot.rotation.y = a
		add_child(pivot)
		Construction.collision_boite(pivot, Vector3(longueur, 1.2, 0.2), Vector3(0, 0.6, 0))
	for x: float in [-PONTON_LARGEUR * 0.5 - 0.1, PONTON_LARGEUR * 0.5 + 0.1]:
		Construction.collision_boite(self, Vector3(0.2, 1.2, PONTON_AVANCEE + 0.2), Vector3(x, 0.6, rayon - PONTON_AVANCEE * 0.5))
	Construction.collision_boite(self, Vector3(PONTON_LARGEUR + 0.4, 1.2, 0.2), Vector3(0, 0.6, rayon - PONTON_AVANCEE))


## Chez moi seulement : le comptoir (canne et améliorations) et le carnet de pêche.
func ouvrir_cabane() -> void:
	add_to_group("mon_lac")
	renouveler_ombres()
	var c := place_cabane()
	Personnage.creer(self, c + Vector3(0, 0, -0.1), "character-male-b", self)
	_etiquette = _texte(self, "", c + Vector3(0, 1.95, 1.2), 40, Palette.ACCENT)
	_zone = Construction.zone_interaction(self, Vector3(3.0, 1.5, 0.8), c + Vector3(0, 0.9, 0.95), "", 0.8, null)
	_zone.verificateur = func() -> String:
		var prix := EtatJeu.peche.prix_suivant()
		if prix < 0.0:
			return Textes.t("peche.max")
		var manque := prix - EtatJeu.argent
		return Textes.t("bloque.argent", {"montant": FormatNombres.argent(manque)}) if manque > 0.0 else ""
	_zone.interaction_terminee.connect(func(_j: Node) -> void:
		if EtatJeu.peche.acheter():
			renouveler_ombres()
		_actualiser_cabane())
	# Le carnet, sur un chevalet à gauche de la cabane.
	var p := c + Vector3(-3.0, 0.0, 1.0)
	Construction.cylindre(self, 0.06, 1.1, p + Vector3(0, 0.55, 0), BOIS_SOMBRE)
	Construction.boite(self, Vector3(1.3, 0.9, 0.1), p + Vector3(0, 1.45, 0), Color(0.14, 0.32, 0.42))
	_texte(self, Textes.t("peche.panneau"), p + Vector3(0, 1.45, 0.07), 40, Color.WHITE)
	var carnet := Construction.zone_interaction(self, Vector3(1.4, 1.6, 0.6), p + Vector3(0, 1.2, 0), Textes.t("peche.carnet"), 0.0, null)
	carnet.interaction_terminee.connect(func(_j: Node) -> void: get_tree().current_scene.add_child(CarnetPeche.new()))
	_actualiser_cabane()


func _actualiser_cabane() -> void:
	var peche := EtatJeu.peche
	var prix := peche.prix_suivant()
	if not peche.possede_canne():
		_zone.texte_action = Textes.t("peche.acheter", {"prix": FormatNombres.argent(prix)})
		_etiquette.text = Textes.t("peche.a_vendre", {"prix": FormatNombres.argent(prix)})
		return
	_zone.texte_action = Textes.t("peche.max") if prix < 0.0 \
		else Textes.t("peche.ameliorer", {"niveau": peche.canne + 1, "prix": FormatNombres.argent(prix)})
	_etiquette.text = Textes.t("peche.ma_canne", {"niveau": peche.canne,
		"chance": CarnetPeche.pourcent(Peche.chance("legendaire", peche.niveau()))})


## Le rond dans l'eau quand un poisson touche le bouchon.
func eclabousser(point: Vector3, grand: bool) -> void:
	var tore := TorusMesh.new()
	tore.inner_radius = 0.9
	tore.outer_radius = 1.0
	tore.rings = 24
	tore.ring_segments = 4
	var matiere := StandardMaterial3D.new()
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matiere.albedo_color = Color(1, 1, 1, 0.75)
	var m := MeshInstance3D.new()
	m.mesh = tore
	m.material_override = matiere
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = point + Vector3(0, 0.02, 0)
	m.scale = Vector3(0.1, 0.05, 0.1)
	var fin := 1.3 if grand else 0.6
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(fin, 0.05, fin), 0.6)
	tw.tween_property(matiere, "albedo_color:a", 0.0, 0.6)
	tw.chain().tween_callback(m.queue_free)


## Un poisson qui saute hors de l'eau (au point du bouchon).
func faire_sauter(point: Vector3, couleur: Color) -> void:
	var poisson := Node3D.new()
	add_child(poisson)
	poisson.global_position = point
	Construction.boite(poisson, Vector3(0.16, 0.24, 0.6), Vector3.ZERO, couleur, 0.3)
	var queue := Construction.boite(poisson, Vector3(0.05, 0.3, 0.2), Vector3(0, 0, 0.36), couleur.darkened(0.2))
	queue.rotation.x = 0.4
	var depart := poisson.position
	var tw := poisson.create_tween()
	tw.tween_method(func(k: float) -> void:
		poisson.position = depart + Vector3(0, sin(k * PI) * 1.6, 0)
		poisson.rotation.x = lerpf(-1.2, 1.2, k), 0.0, 1.0, 0.9)
	tw.tween_callback(poisson.queue_free)


func _ondes_sur_l_eau() -> void:
	var matiere := StandardMaterial3D.new()
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matiere.albedo_color = Color(1, 1, 1, 0.22)
	for i in 5:
		var tore := TorusMesh.new()
		tore.inner_radius = 0.92
		tore.outer_radius = 1.0
		tore.rings = 24
		tore.ring_segments = 4
		var m := MeshInstance3D.new()
		m.mesh = tore
		m.material_override = matiere
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * rayon * 0.5 + Vector3(0, EAU_Y + 0.008, 0)
		add_child(m)
		_ondes.append(m)


func _process(delta: float) -> void:
	_temps += delta
	# Les poissons pêchés ou enfuis sont remplacés au bout d'un moment.
	for i in range(ombres.size() - 1, -1, -1):
		if not is_instance_valid(ombres[i]) or ombres[i].is_queued_for_deletion():
			ombres.remove_at(i)
	if ombres.size() < Equilibrage.PECHE_OMBRES:
		_renfort += delta
		if _renfort >= Equilibrage.PECHE_RETOUR_S:
			_renfort = 0.0
			ajouter_ombre()
	for i in _ondes.size():
		var k := fmod(_temps * 0.28 + i * 0.2, 1.0)
		_ondes[i].scale = Vector3(0.2 + k * 1.6, 0.05, 0.2 + k * 1.6)
		_ondes[i].transparency = k


func _texte(parent: Node3D, texte: String, pos: Vector3, taille: int, couleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texte
	l.font = StyleJeu.police_noire
	l.font_size = taille
	l.outline_size = 12
	l.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
	l.modulate = couleur
	l.pixel_size = 0.005
	l.position = pos
	parent.add_child(l)
	return l