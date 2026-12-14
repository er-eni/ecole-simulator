class_name MondeRond
extends Node3D
## Le décor commun de la carte ronde (en ligne) : le sol, la place du quartier au centre, la route circulaire qui
## l'entoure et le mur d'enceinte. Les écoles des joueurs sont à l'extérieur de la route (voir MondeJeu), le
## quartier commun est posé au centre par l'école (jeu/ecoles/nantes). Tout est tourné autour du centre du monde,
## donc identique pour tous les joueurs : seul le point de vue change.

const SEGMENTS := 144
const COULEUR_HERBE := Color(0.45, 0.72, 0.38)
const COULEUR_ROUTE := Color(0.3, 0.31, 0.35)
const COULEUR_TROTTOIR := Color(0.78, 0.76, 0.72)
## Rayon de la place du quartier (en dessous de la route : 146 - 4 - 2 - marge).
const RAYON_PLACE := 66.0

var _centre: Vector3


func _ready() -> void:
	_centre = MondeJeu.centre()
	_sol()
	_horizon()
	_anneau(RAYON_PLACE, 0.0, 0.012, COULEUR_TROTTOIR)
	var demi := DonneesReseau.LARGEUR_ROUTE * 0.5
	_anneau(DonneesReseau.RAYON_ROUTE - demi - 2.0, DonneesReseau.RAYON_ROUTE - demi, 0.012, COULEUR_TROTTOIR)
	_anneau(DonneesReseau.RAYON_ROUTE + demi, DonneesReseau.RAYON_ROUTE + demi + 2.0, 0.012, COULEUR_TROTTOIR)
	_anneau(DonneesReseau.RAYON_ROUTE - demi, DonneesReseau.RAYON_ROUTE + demi, 0.02, COULEUR_ROUTE)
	_pointilles()
	_mur()
	# Tout ce décor est fixe : un maillage par couleur au lieu de centaines de pièces.
	FusionDecor.fusionner(self)


## Le sol : un grand disque, plein (on marche et on roule dessus).
func _sol() -> void:
	var corps := StaticBody3D.new()
	corps.collision_layer = Construction.COUCHE_MONDE
	corps.collision_mask = 0
	corps.position = _centre + Vector3(0, -0.12, 0)
	add_child(corps)
	var forme := CollisionShape3D.new()
	var cylindre := CylinderShape3D.new()
	cylindre.radius = DonneesReseau.RAYON_MONDE
	cylindre.height = 0.2
	forme.shape = cylindre
	corps.add_child(forme)
	var mesh := CylinderMesh.new()
	mesh.top_radius = DonneesReseau.RAYON_MONDE
	mesh.bottom_radius = DonneesReseau.RAYON_MONDE
	mesh.height = 0.2
	mesh.radial_segments = 96
	mesh.rings = 1
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = Construction.materiau(COULEUR_HERBE)
	corps.add_child(instance)


## Au-delà du mur d'enceinte : de l'herbe jusqu'à l'horizon (et non le vide), pour que l'aéroport et le ciel aient un horizon vert.
func _horizon() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 6000.0
	mesh.bottom_radius = 6000.0
	mesh.height = 0.1
	mesh.radial_segments = 48
	mesh.rings = 1
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = Construction.materiau(COULEUR_HERBE.darkened(0.08))
	instance.position = _centre + Vector3(0, -0.4, 0)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


## Un anneau plat (ou un disque si r_int = 0) entre deux rayons, à la hauteur « y ».
func _anneau(r_int: float, r_ext: float, y: float, couleur: Color) -> void:
	var rayon_ext := r_ext if r_ext > 0.0 else r_int
	var rayon_int := r_int if r_ext > 0.0 else 0.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SEGMENTS:
		var a0 := TAU * float(i) / SEGMENTS
		var a1 := TAU * float(i + 1) / SEGMENTS
		var p00 := _centre + Vector3(sin(a0) * rayon_int, y, cos(a0) * rayon_int)
		var p01 := _centre + Vector3(sin(a0) * rayon_ext, y, cos(a0) * rayon_ext)
		var p10 := _centre + Vector3(sin(a1) * rayon_int, y, cos(a1) * rayon_int)
		var p11 := _centre + Vector3(sin(a1) * rayon_ext, y, cos(a1) * rayon_ext)
		for sommet: Vector3 in [p00, p01, p10, p01, p11, p10]:
			st.set_normal(Vector3.UP)
			st.add_vertex(sommet)
	var matiere := Construction.materiau(couleur).duplicate() as StandardMaterial3D
	matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = matiere
	add_child(instance)


## Les tirets blancs au milieu de la route.
func _pointilles() -> void:
	var nombre := int(TAU * DonneesReseau.RAYON_ROUTE / 5.0)
	for i in nombre:
		var a := TAU * float(i) / nombre
		var tiret := Construction.boite(self, Vector3(1.6, 0.025, 0.15), _centre + Vector3(sin(a), 0.0, cos(a)) * DonneesReseau.RAYON_ROUTE + Vector3(0, 0.03, 0),
			Color(0.95, 0.93, 0.85))
		tiret.rotation.y = a   # le tiret suit la route (sa longueur est tangente au cercle)


## Mur d'enceinte : une haie qu'on voit et un mur invisible qu'on ne franchit pas.
func _mur() -> void:
	var n := 144
	var rayon := DonneesReseau.RAYON_MONDE - 0.5
	var longueur := TAU * rayon / n + 0.6
	for i in n:
		var a := TAU * float(i) / n
		var pivot := Node3D.new()
		pivot.position = _centre + Vector3(sin(a), 0.0, cos(a)) * rayon
		pivot.rotation.y = a
		add_child(pivot)
		Construction.collision_boite(pivot, Vector3(longueur, 8.0, 1.0), Vector3(0, 4.0, 0))
		Construction.boite(pivot, Vector3(longueur, 1.3, 1.2), Vector3(0, 0.65, 0), Palette.PLANTE.darkened(0.2))