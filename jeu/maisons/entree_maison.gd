class_name EntreeMaison
extends RefCounted
## Entrer dans sa maison : la porte d'une maison finie du joueur propose « Entrer ». On est alors transporté dans
## l'intérieur (InterieurMaison), construit loin de la carte (hors zone libre : ni tir ni coups) ; la porte du rez-de-
## chaussée ramène devant la maison. L'intérieur dépend seulement du modèle de la maison.

const ORIGINE := Vector3(4000.0, 0.0, 4000.0)

static var _interieur: Node3D = null
static var _retour: Transform3D = Transform3D.IDENTITY
static var dedans: bool = false


## Pose la zone « Entrer » devant la porte de la maison construite « h » (modèle « id »).
static func poser_porte(h: Node3D, id: String) -> void:
	var g: Array = ModelesMaisons.GABARITS[id]
	var x_porte := -1.2 if id == "pavillon" else 0.0
	var zone := Construction.zone_interaction(h, Vector3(1.8, 2.2, 1.4), Vector3(x_porte, 1.1, float(g[3]) - 0.9),
		Textes.t("maison.entrer"), 0.0, null)
	zone.interaction_terminee.connect(func(j: Node) -> void: entrer(j as Joueur, id))


## Nouvelle scène de jeu : l'intérieur d'avant n'existe plus.
static func oublier() -> void:
	dedans = false
	_interieur = null


static func entrer(joueur: Joueur, id: String) -> void:
	if joueur == null or dedans:
		return
	dedans = true
	_retour = joueur.global_transform
	var scene := joueur.get_parent()
	var r := InterieurMaison.construire(scene, id)
	_interieur = r["racine"]
	_interieur.global_position = ORIGINE
	var depart: Vector3 = ORIGINE + r["depart"]
	joueur.global_transform = Transform3D(Basis(Vector3.UP, PI), depart)
	joueur.velocity = Vector3.ZERO
	joueur.liberer_cible()
	var sortie := Construction.zone_interaction(_interieur, Vector3(1.8, 2.2, 1.2), r["sortie"] + Vector3(0, 0.1, 0.6),
		Textes.t("maison.sortir"), 0.0, null)
	sortie.interaction_terminee.connect(func(j: Node) -> void: sortir(j as Joueur))


static func sortir(joueur: Joueur) -> void:
	if joueur == null or not dedans:
		return
	dedans = false
	joueur.global_transform = _retour
	joueur.velocity = Vector3.ZERO
	joueur.liberer_cible()
	if is_instance_valid(_interieur):
		_interieur.queue_free()
	_interieur = null
