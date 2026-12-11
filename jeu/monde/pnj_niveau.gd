class_name PnjNiveau
extends Node3D
## La conseillère du réseau (en ligne) : elle apparaît devant l'école quand toutes les salles sont ouvertes
## et propose l'école du niveau suivant (voir MonteeNiveau). Accepter recharge la scène avec la nouvelle école.

## Devant l'entrée, côté route, à l'écart du chemin des élèves.
const PLACE := Vector3(5.6, 0.0, 11.0)
const DELAI_RECHARGEMENT_S := 1.6

var joueur: Joueur
var ecole: Node3D

var _perso: Personnage
var _zone: Interactif
var _modele: ModeleEcole


func _ready() -> void:
	_modele = ecole.get("modele")
	_modele.salle_debloquee.connect(func(_s: int) -> void: _actualiser(true))
	_actualiser(false)


## Montre ou cache la conseillère selon que l'école a quelque chose à proposer.
func _actualiser(avec_effet: bool) -> void:
	var propose := not MonteeNiveau.proposition(_modele).is_empty()
	if propose and _perso == null:
		_creer(avec_effet)
	elif not propose and _perso != null:
		_perso.queue_free()
		_perso = null


func _creer(avec_effet: bool) -> void:
	_perso = Personnage.creer(self, PLACE, "character-female-c")
	_perso.rotation.y = 0.0   # face à la route
	_perso.afficher_bulle("!", Palette.ACCENT)
	_zone = Construction.zone_interaction(_perso, Vector3(1.2, 1.9, 1.2), Vector3(0, 0.95, 0),
		Textes.t("montee.action"), 0.0, _perso.modele)
	_zone.interaction_terminee.connect(func(_j: Node) -> void: _parler())
	if avec_effet:
		Effets.apparition(_perso)


func _parler() -> void:
	var offre := MonteeNiveau.proposition(_modele)
	if offre.is_empty():
		return
	var fenetre := FenetreMontee.new()
	fenetre.offre = offre
	fenetre.acceptee.connect(_sur_acceptee)
	add_child(fenetre)


## Payé : on sauvegarde et on recharge la scène, qui construit alors l'école du nouveau niveau.
func _sur_acceptee(ville: String) -> void:
	joueur.controles_actifs = false
	Effets.nombre_flottant(get_parent(), joueur.global_position + Vector3(0, 2.2, 0) - joueur.global_transform.basis.z * 2.0,
		Textes.t("montee.bienvenue", {"ville": str(DonneesEcoles.ECOLES[ville]["nom"])}), Palette.ARGENT, 72)
	Sauvegarde.sauvegarder()
	await get_tree().create_timer(DELAI_RECHARGEMENT_S).timeout
	EcranChargement.changer_scene(get_tree(), "res://jeu/jeu.tscn", "chargement.ecole")