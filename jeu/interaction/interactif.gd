class_name Interactif
extends Area3D
## Zone d'interaction : tout objet que le joueur peut viser puis activer avec [E].
##
## - Interaction instantanée (duree_maintien = 0) ou maintenue (jauge circulaire).
## - verificateur : Callable optionnel renvoyant "" si l'action est possible,
##   sinon la raison du refus (affichée en rouge sous le réticule).
## - Surbrillance automatique des maillages de « visuel » quand le joueur vise l'objet.

signal interaction_terminee(joueur: Node)

const COUCHE_INTERACTION := 4   # couche physique 3 « interaction »

static var _materiau_surbrillance: ShaderMaterial

## Texte de l'action, déjà traduit (ex. Textes.t("action.accueillir")).
@export var texte_action: String = ""
## Durée de maintien en secondes (0 = instantané).
@export var duree_maintien: float = 0.0
## Une zone inactive quitte la couche d'interaction : invisible pour la visée, elle ne doit
## pas masquer un autre objet situé derrière ou à l'intérieur.
@export var actif: bool = true:
	set(valeur):
		actif = valeur
		collision_layer = COUCHE_INTERACTION if valeur else 0
## Nœud visuel à mettre en surbrillance et à faire rebondir (par défaut : le parent).
@export var visuel: Node3D

var verificateur: Callable
var survole: bool = false
var _maillages: Array[MeshInstance3D] = []


func _ready() -> void:
	collision_layer = COUCHE_INTERACTION if actif else 0
	collision_mask = 0
	monitoring = false
	monitorable = true
	if visuel == null:
		visuel = get_parent() as Node3D
	if _materiau_surbrillance == null:
		_materiau_surbrillance = ShaderMaterial.new()
		_materiau_surbrillance.shader = preload("res://jeu/interaction/surbrillance.gdshader")
	_collecter_maillages.call_deferred()


func _collecter_maillages() -> void:
	_maillages.clear()
	if visuel == null:
		return
	for n: Node in visuel.find_children("*", "MeshInstance3D", true, false):
		_maillages.append(n as MeshInstance3D)
	if visuel is MeshInstance3D:
		_maillages.append(visuel as MeshInstance3D)


## Raison pour laquelle l'action est impossible ("" si possible).
func raison_blocage() -> String:
	if not actif:
		return "-"
	if verificateur.is_valid():
		return str(verificateur.call())
	return ""


func definir_survol(valeur: bool) -> void:
	survole = valeur
	for m in _maillages:
		if is_instance_valid(m):
			m.material_overlay = _materiau_surbrillance if valeur else null


## Appelé par le joueur quand l'interaction est validée.
func interagir(joueur: Node) -> void:
	if visuel != null:
		Effets.rebond(visuel)
	interaction_terminee.emit(joueur)


## Point au-dessus de l'objet pour faire jaillir les effets (+50 €, particules).
func point_effet() -> Vector3:
	return global_position + Vector3(0.0, 0.6, 0.0)
