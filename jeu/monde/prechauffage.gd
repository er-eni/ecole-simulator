class_name Prechauffage
extends Node
## Sur le web, le navigateur prépare chaque matière la première fois qu'il la voit : d'où de petits à-coups en découvrant
## la ville. Derrière l'écran de chargement, une caméra provisoire regarde donc tout une fois (de près, de loin, d'en
## haut), puis l'écran se retire.

var scene: Node3D
var joueur: Joueur

var _caches: Array = []   # [nœud, portée d'affichage d'origine]


func _ready() -> void:
	var camera := Camera3D.new()
	camera.fov = 100.0
	camera.far = 4000.0
	scene.add_child(camera)
	await get_tree().process_frame   # la scène est entièrement en place
	tout_montrer()
	camera.make_current()
	for vue: Array in vues(joueur.global_position):
		camera.look_at_from_position(vue[0], vue[1])
		await get_tree().process_frame
	# L'explosion de la tour, pour que la première chute ne fige pas l'image.
	var tour := get_tree().get_first_node_in_group("tour_hotel") as TourHotel
	if tour != null:
		var amorce := tour.amorcer()
		camera.look_at_from_position(amorce.global_position + tour.global_basis * Vector3(0, 2, -12), amorce.global_position)
		for i in 3:
			await get_tree().process_frame
		amorce.queue_free()
	remettre()
	joueur.camera.make_current()
	camera.queue_free()
	EcranChargement.masquer_apres_frames(get_tree())
	queue_free()


## Les points de vue : [œil, point regardé], dans le repère de la scène.
static func vues(depart: Vector3) -> Array:
	var liste: Array = []
	# Depuis là où j'apparais, tout autour.
	var oeil := depart + Vector3(0, 1.6, 0)
	for i in 6:
		liste.append([oeil, oeil + Vector3(sin(i * TAU / 6.0), 0.0, cos(i * TAU / 6.0))])
	# Le centre, les quatre branches et les bords, à hauteur d'homme : les ombres et les détails proches.
	for point: Vector3 in [Vector3.ZERO, Vector3(90, 0, 0), Vector3(-90, 0, 0), Vector3(0, 0, 90), Vector3(0, 0, -90),
			Vector3(-40, 0, -40), Vector3(40, 0, 40)]:
		var local := MondeJeu.vers_local(point + Vector3(0, 3.0, 0))
		for cible: Vector3 in [Vector3(30, 0, 30), Vector3(-30, 0, -30)]:
			liste.append([local, MondeJeu.vers_local(point + cible)])
	# Devant et derrière mon école, puis l'aéroport.
	liste.append([Vector3(0, 4, 40), Vector3(0, 2, 0)])
	liste.append([Vector3(0, 25, -60), Vector3(0, 0, 0)])
	var piste := DonneesAeroport.vers_monde(Vector3(DonneesAeroport.PISTE_X, 0.0, 0.0))
	liste.append([MondeJeu.vers_local(piste + Vector3(0, 40, 0)), MondeJeu.vers_local(DonneesAeroport.vers_monde(Vector3.ZERO))])
	# Toute la carte d'en haut.
	for hauteur: float in [120.0, 380.0]:
		liste.append([MondeJeu.vers_local(Vector3(1.0, hauteur, 1.0)), MondeJeu.vers_local(Vector3.ZERO)])
	return liste


## Lève les limites d'affichage à distance et montre les personnages éloignés.
func tout_montrer() -> void:
	for n: Node in scene.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g.visibility_range_end > 0.0:
			_caches.append([g, g.visibility_range_end])
			g.visibility_range_end = 0.0
	for n: Node in scene.find_children("*", "Node3D", true, false):
		if n is Personnage:
			(n as Personnage).tout_montrer()


func remettre() -> void:
	for c: Array in _caches:
		if is_instance_valid(c[0]):
			(c[0] as GeometryInstance3D).visibility_range_end = c[1]
	_caches.clear()
