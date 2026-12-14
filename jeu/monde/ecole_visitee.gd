class_name EcoleVisitee
extends "res://jeu/ecoles/nantes/ecole_nantes.gd"
## L'école d'un autre joueur, à sa vraie place : construite avec le même code que la mienne (murs, postes, élèves,
## personnel, décor), d'après sa dernière sauvegarde. On y entre et on en sort à pied ; on ne peut rien y actionner.

const DIAPO_S := 4.0

var _theme: String = "classique"
var _diapo_dans: float = DIAPO_S


## À appeler avant add_child. visite : voir Protocole.lire_visite.
func preparer(visite: Dictionary) -> void:
	var id := str(visite.get("ecole", "nantes"))
	if not DonneesEcoles.ECOLES.has(id):
		id = "nantes"
	# Un modèle à part, jamais avancé : il ne sert qu'à dire quoi montrer (et valide chaque valeur reçue).
	modele = ModeleEcole.new(id, Portefeuille.new(), {})
	var etat: Variant = visite.get("etat", {})
	modele.depuis_dictionnaire(etat if etat is Dictionary else {})
	_theme = str(visite.get("theme", "classique"))


func _ready() -> void:
	_creer_materiaux()
	# Construire règle le plan sur l'école visitée : on remet celui de la mienne juste après (voir la fin).
	_lumieres_salles = BatimentNantes.construire(self, modele.id, false)
	# Deux écoles peuvent être à l'écran : le décor fixe de celle-ci est fusionné (bien moins d'appels de rendu).
	for s in _lumieres_salles.size():
		_lumieres_salles[s] = (_lumieres_salles[s] as Array).filter(func(n: Node3D) -> bool: return n is OmniLight3D)
	FusionDecor.fusionner(self)
	_construire_postes()
	_construire_tableaux()
	_construire_accueil()
	_construire_equipements()
	if PlanNantes.AVEC_BUREAU:
		_construire_telephone()
		_construire_ordinateur()
		(_telephone["bulle"] as Label3D).visible = false
		_bulle_pc.visible = false
	_construire_barrieres()
	for p in modele.nb_postes_total():
		_definir_poste_present(p, modele.postes_installes[p])
	for s in modele.nb_salles():
		_appliquer_salle_ouverte(s, modele.salles_debloquees[s], false)
		_sur_session_change(s, modele.session_active(s))
	for cle: int in modele.eleves:
		var poste := int(modele.eleves[cle]["poste"])
		var e := Personnage.creer(self, PlanNantes.chaise(poste), "", self)
		_asseoir(e, poste)
		e.definir_progression(modele.progression_eleve(cle))
		_eleves[cle] = e
	if modele.a_employe("secretaire"):
		_creer_secretaire(false)
	for c in modele.confort:
		DecorAmeliorations.confort(self, c)
	DecorSalles.construire(self, _theme)
	DecorPauses.construire(self)
	for s in modele.profs:
		_creer_prof(s, false)
	if modele.agent_niveau > 0:
		_creer_agent(false)
	# Chez les autres, on regarde : aucune zone d'action.
	for z: Node in find_children("*", "Area3D", true, false):
		if z is Interactif:
			(z as Interactif).actif = false
	var mienne := DonneesEcoles.definition(EtatJeu.ecole_actuelle)
	PlanNantes.configurer(mienne["salles"], bool(mienne["bureau"]))


## Juste de quoi faire vivre la visite : les diapos des cours en route défilent.
func _process(delta: float) -> void:
	_diapo_dans -= delta
	if _diapo_dans > 0.0:
		return
	_diapo_dans = DIAPO_S
	for s in _tableaux.size():
		if modele.session_active(s):
			_diapo_suivante(s)
	for prof in _profs:
		prof.geste("interact-right")
