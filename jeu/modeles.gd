class_name Modeles
extends RefCounted
## Chargement et placement des modèles CC0 (Kenney). Les modèles sont recentrés :
## l'origine du nœud renvoyé est au CENTRE DU BAS du modèle, quel que soit son pivot d'origine.

const DOSSIER_MOBILIER := "res://assets/kenney/furniture_kit/"
const DOSSIER_PERSONNAGES := "res://assets/kenney/mini_characters/"
const DOSSIER_VEHICULES := "res://assets/kenney/car_kit/"

## Échelles qui donnent des proportions cohérentes avec le joueur (1,75 m environ).
const ECHELLE_MOBILIER := 2.0
const ECHELLE_PERSONNAGE := 2.4
const ECHELLE_VEHICULE := 1.5

## Uniquement les tenues « civiles » du kit : on écarte le policier, le pirate, l'ouvrier
## et les personnages armés ou gantés (female-a, female-e, male-c, male-e, male-g, worker).
const PERSONNAGES: Array[String] = [
	"character-female-b", "character-female-c", "character-female-d", "character-female-f",
	"character-male-a", "character-male-b", "character-male-d", "character-male-f",
]

static var _scenes: Dictionary = {}
static var _boites: Dictionary = {}


static func scene(chemin: String) -> PackedScene:
	if not _scenes.has(chemin):
		_scenes[chemin] = load(chemin)
	return _scenes[chemin]


## Meuble du kit Kenney (nom sans extension), recentré, posé sur le sol.
static func meuble(parent: Node3D, nom: String, position: Vector3, rotation_y_deg: float = 0.0,
		echelle: float = ECHELLE_MOBILIER) -> Node3D:
	return placer(parent, DOSSIER_MOBILIER + nom + ".glb", position, rotation_y_deg, echelle)


static func vehicule(parent: Node3D, nom: String, position: Vector3, rotation_y_deg: float = 0.0) -> Node3D:
	return placer(parent, DOSSIER_VEHICULES + nom + ".glb", position, rotation_y_deg, ECHELLE_VEHICULE)


## Instancie un modèle : renvoie un pivot (origine = centre du bas) contenant le modèle.
static func placer(parent: Node3D, chemin: String, position: Vector3, rotation_y_deg: float, echelle: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = chemin.get_file().get_basename()
	pivot.position = position
	pivot.rotation_degrees.y = rotation_y_deg
	parent.add_child(pivot)
	var modele := scene(chemin).instantiate() as Node3D
	pivot.add_child(modele)
	var b := boite_englobante(chemin, modele)
	modele.scale = Vector3.ONE * echelle
	modele.position = -Vector3(b.get_center().x, b.position.y, b.get_center().z) * echelle
	return pivot


## Boîte englobante (non mise à l'échelle) d'un modèle, mise en cache par chemin.
static func boite_englobante(chemin: String, modele: Node3D) -> AABB:
	if _boites.has(chemin):
		return _boites[chemin]
	var b := AABB()
	var premiere := true
	for n: Node in modele.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var t := _transformation_relative(modele, mi)
		var boite := t * mi.get_aabb()
		if premiere:
			b = boite
			premiere = false
		else:
			b = b.merge(boite)
	_boites[chemin] = b
	return b


## Taille (mise à l'échelle) d'un meuble, utile pour poser des objets dessus.
static func taille_meuble(nom: String, echelle: float = ECHELLE_MOBILIER) -> Vector3:
	var chemin := DOSSIER_MOBILIER + nom + ".glb"
	if not _boites.has(chemin):
		var m := scene(chemin).instantiate() as Node3D
		boite_englobante(chemin, m)
		m.free()
	return (_boites[chemin] as AABB).size * echelle


static func _transformation_relative(racine: Node3D, noeud: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = noeud
	while n != null and n != racine:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t
