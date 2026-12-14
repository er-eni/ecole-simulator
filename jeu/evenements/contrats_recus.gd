class_name ContratsRecus
extends Node
## Reçoit les messages et les contrats du téléphone (envoyés par les autres joueurs) et joue la scène chez moi :
## blocus devant l'école, tueurs à gages, livreur de pizzas, faux contrôleur, hélicoptère de paparazzi, dépanneur.
## Le serveur ne simule rien : il limite seulement la fréquence (voir serveur/src/telephone.js).

var joueur: Joueur
var blocus: BlocusCollectif
var _en_cours: Dictionary = {}    # type -> nœud de la scène


func _ready() -> void:
	add_to_group("contrats_recus")
	Compte.sms_recu.connect(_sur_sms)
	Compte.contrat_recu.connect(_sur_contrat)


func _exit_tree() -> void:
	if Compte.sms_recu.is_connected(_sur_sms):
		Compte.sms_recu.disconnect(_sur_sms)
	if Compte.contrat_recu.is_connected(_sur_contrat):
		Compte.contrat_recu.disconnect(_sur_contrat)
	ActeursTirables.vider()


func _sur_sms(de: String, texte: String) -> void:
	EtatJeu.telephone.recevoir(de, texte)
	Bandeau.afficher(self, Textes.t("tel.sms_de", {"nom": de}), texte, Palette.ACCENT_2)


func _sur_contrat(type: String, de: String, _duree_s: float) -> void:
	lancer(type, de)


## Joue le contrat « type » (aussi utilisé par l'outil de capture). Un seul de chaque type à la fois.
func lancer(type: String, de: String = "") -> void:
	if _actif(type) or joueur == null or not is_instance_valid(joueur):
		return
	var monde := get_parent() as Node3D
	var titre := Textes.t("contrat.%s.titre" % type)
	var corps := Textes.t("contrat.%s.corps" % type, {"nom": de if de != "" else Textes.t("tel.inconnu")})
	Bandeau.afficher(self, titre, corps, Palette.DANGER, 6.0)
	match type:
		"blocus":
			blocus = BlocusCollectif.creer(monde)
			_en_cours[type] = blocus
		"tueur":
			EquipeTueurs.grace_jusqu_a = 0
			_en_cours[type] = EquipeTueurs.creer(monde, joueur)
		"pizza":
			_en_cours[type] = LivreurPizza.creer(monde)
		"controleur":
			_en_cours[type] = FauxControleur.creer(monde, joueur)
		"paparazzi":
			_en_cours[type] = HelicoPaparazzi.creer(monde, joueur)
		"depanneur":
			_en_cours[type] = Depanneur.creer(monde, joueur)
	# Après son signal de fin, on oublie le nœud et on prévient le serveur (pour pouvoir en recommander un).
	var noeud: Variant = _en_cours.get(type)
	if noeud != null and (noeud as Node).has_signal("termine"):
		(noeud as Node).connect("termine", func(_a: Variant = null) -> void: _fin(type))


func _fin(type: String) -> void:
	_en_cours.erase(type)
	if type == "blocus":
		blocus = null


func _actif(type: String) -> bool:
	return _en_cours.has(type) and is_instance_valid(_en_cours[type])


func blocus_actif() -> bool:
	return is_instance_valid(blocus) and not blocus.fini


func brigade_appelee() -> bool:
	return is_instance_valid(blocus) and blocus.brigade_en_route


func appeler_brigade() -> void:
	if blocus_actif():
		blocus.appeler_brigade()
