class_name Guide
extends Node
## Ouvre au bon moment la fiche d'une nouveauté ou le choix d'une carte : une seule fenêtre à la
## fois, et jamais pendant un mini-jeu, la tablette ou la conduite.

var joueur: Joueur
## Coupé par les outils automatiques (scénario, captures).
var actif: bool = true
var fenetre: FenetrePause
var _minuteur: float = 1.0


func _process(delta: float) -> void:
	if not actif or fenetre != null:
		return
	_minuteur -= delta
	if _minuteur > 0.0:
		return
	_minuteur = 0.5
	verifier()


func verifier() -> void:
	if fenetre != null or get_tree().paused or joueur == null or not joueur.controles_actifs:
		return
	var id := EtatJeu.aides.prochaine(EtatJeu.statistiques, EtatJeu.cartes.en_attente(),
		EtatJeu.ecole().dore_restant > 0.0, EtatJeu.ecole_actuelle)
	if id != "":
		var fiche := FicheNouveau.new()
		fiche.id = id
		_ouvrir(fiche)
	elif EtatJeu.cartes.en_attente():
		_ouvrir(ChoixCarte.new())


func _ouvrir(f: FenetrePause) -> void:
	fenetre = f
	f.fermee.connect(func() -> void:
		fenetre = null
		joueur.attendre_relachement = true   # le clic de fermeture n'agit pas dans le jeu
		_minuteur = 1.0)
	get_parent().add_child(f)
