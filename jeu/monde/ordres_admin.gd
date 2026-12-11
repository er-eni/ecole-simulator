class_name OrdresAdmin
extends Node
## Reçoit les ordres de l'administrateur (argent, changement d'école) et les applique à ma partie.
## Ceux qui sont arrivés pendant mon absence sont appliqués dès l'arrivée en jeu.

const DELAI_RECHARGEMENT_S := 1.6

var joueur: Joueur

var _recharge: bool = false


func _ready() -> void:
	Compte.ordre_recu.connect(appliquer)
	for ordre: Dictionary in Compte.prendre_ordres():
		appliquer.call_deferred(ordre)


func appliquer(ordre: Dictionary) -> void:
	if _recharge:
		return
	var effet := EtatJeu.appliquer_ordre(ordre)
	var texte := ""
	match effet:
		"argent":
			var montant := float(ordre["montant"])
			texte = Textes.t("admin.ordre_argent" if montant >= 0.0 else "admin.ordre_argent_moins",
				{"montant": FormatNombres.argent(absf(montant))})
		"ecole":
			texte = Textes.t("admin.ordre_ecole", {"ville": str(DonneesEcoles.ECOLES[EtatJeu.ecole_actuelle]["nom"])})
		_:
			return
	Effets.nombre_flottant(get_parent(), joueur.global_position + Vector3(0, 2.4, 0), texte, Palette.ARGENT, 56)
	Sauvegarde.sauvegarder()
	if effet == "ecole":
		_recharge = true
		joueur.controles_actifs = false
		await get_tree().create_timer(DELAI_RECHARGEMENT_S).timeout
		EcranChargement.changer_scene(get_tree(), "res://jeu/jeu.tscn", "chargement.ecole")