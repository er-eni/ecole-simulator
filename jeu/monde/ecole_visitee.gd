class_name EcoleVisitee
extends "res://jeu/ecoles/nantes/ecole_nantes.gd"
## L'école d'un autre joueur, à sa vraie place : construite avec le même code que la mienne (murs, postes, élèves,
## personnel, décor), d'après sa dernière sauvegarde. On y entre et on en sort à pied ; on ne peut rien y actionner.

const DIAPO_S := 4.0

const ELEVES_PAR_ETAPE := 4

## Construite en entier et visible (jusque-là, la façade fermée reste affichée).
signal prete

var pret: bool = false
## Mesure : durée (ms) de la plus longue étape de construction, c'est la durée du plus gros à-coup.
var pire_etape_ms: float = 0.0

var _theme: String = "classique"
var _diapo_dans: float = DIAPO_S
var _etapes: Array[Callable] = []
var _etape: int = 0
var _sortie_batiment: Dictionary = {}
var _fusion: FusionDecor.Chantier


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
	# L'école se construit par morceaux, quelques millisecondes par image (voir _construire_par_etapes) : tout d'un coup,
	# elle figeait le jeu. Elle reste invisible jusqu'au bout ; la façade fermée est montrée entre-temps.
	visible = false
	# Le bâtiment, phase par phase (la plus grosse partie du travail), puis son décor fixe fusionné.
	for phase: Callable in BatimentNantes.phases(self, modele.id, false, _sortie_batiment):
		_etapes.append(phase)
	_etapes.append(_etape_fusion)
	_etapes.append(func() -> void:
		_construire_postes()
		_construire_tableaux()
		_construire_accueil())
	_etapes.append(func() -> void:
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
			_sur_session_change(s, modele.session_active(s)))
	# Les élèves, par petits groupes : chacun est un modèle animé à instancier.
	var cles: Array = modele.eleves.keys()
	for i in range(0, cles.size(), ELEVES_PAR_ETAPE):
		var groupe: Array = cles.slice(i, i + ELEVES_PAR_ETAPE)
		_etapes.append(func() -> void:
			for cle: int in groupe:
				var poste := int(modele.eleves[cle]["poste"])
				var e := Personnage.creer(self, PlanNantes.chaise(poste), "", self)
				_asseoir(e, poste)
				e.definir_progression(modele.progression_eleve(cle))
				_eleves[cle] = e)
	_etapes.append(func() -> void:
		if modele.a_employe("secretaire"):
			_creer_secretaire(false)
		for c in modele.confort:
			DecorAmeliorations.confort(self, c))
	_etapes.append(func() -> void:
		DecorSalles.construire(self, _theme)
		DecorPauses.construire(self))
	_etapes.append(func() -> void:
		for s in modele.profs:
			_creer_prof(s, false)
		if modele.agent_niveau > 0:
			_creer_agent(false))


## Après les phases du bâtiment : matériaux, lumières des salles, et décor fixe fusionné.
## Renvoie vrai tant qu'elle n'est pas finie (voir _construire_par_etapes).
func _etape_fusion() -> bool:
	if _fusion == null:
		_creer_materiaux()
		_lumieres_salles = _sortie_batiment["lumieres"]
		for s in _lumieres_salles.size():
			_lumieres_salles[s] = (_lumieres_salles[s] as Array).filter(func(n: Node3D) -> bool: return n is OmniLight3D)
		_fusion = FusionDecor.Chantier.new(self)
	# Deux écoles peuvent être à l'écran : le décor fixe de celle-ci est fusionné (bien moins d'appels de rendu).
	return not _fusion.avancer(Equilibrage.FUSION_PIECES_PAR_PAS)


## Exécute des étapes de construction jusqu'à avoir pris VISITE_BUDGET_MS, puis rend la main (reprise à l'image suivante).
## Une étape qui renvoie vrai n'est pas terminée : on la rappelle (c'est le cas de la fusion du décor, faite par petits pas).
func _construire_par_etapes() -> void:
	var debut := Time.get_ticks_usec()
	var visitee := DonneesEcoles.definition(modele.id)
	while _etape < _etapes.size():
		# Le plan de l'école est global : visité le temps d'une étape, jamais entre deux images (mon école s'en sert).
		PlanNantes.configurer(visitee["salles"], bool(visitee["bureau"]))
		var avant := Time.get_ticks_usec()
		if _etapes[_etape].call() != true:   # une étape qui renvoie vrai n'est pas finie : on la reprend
			_etape += 1
		_remettre_mon_plan()
		pire_etape_ms = maxf(pire_etape_ms, float(Time.get_ticks_usec() - avant) / 1000.0)
		if float(Time.get_ticks_usec() - debut) / 1000.0 >= Equilibrage.VISITE_BUDGET_MS:
			return
	_terminer()


func _remettre_mon_plan() -> void:
	var mienne := DonneesEcoles.definition(EtatJeu.ecole_actuelle)
	PlanNantes.configurer(mienne["salles"], bool(mienne["bureau"]))


func _terminer() -> void:
	# Chez les autres, on regarde : aucune zone d'action.
	for z: Node in find_children("*", "Area3D", true, false):
		if z is Interactif:
			(z as Interactif).actif = false
	pret = true
	visible = true
	prete.emit()


## Pour les tests et les captures : termine toute la construction tout de suite.
func tout_construire() -> void:
	var visitee := DonneesEcoles.definition(modele.id)
	while _etape < _etapes.size():
		PlanNantes.configurer(visitee["salles"], bool(visitee["bureau"]))
		if _etapes[_etape].call() != true:
			_etape += 1
	_remettre_mon_plan()
	_terminer()


## Juste de quoi faire vivre la visite : les diapos des cours en route défilent.
func _process(delta: float) -> void:
	if not pret:
		_construire_par_etapes()
		return
	_diapo_dans -= delta
	if _diapo_dans > 0.0:
		return
	_diapo_dans = DIAPO_S
	for s in _tableaux.size():
		if modele.session_active(s):
			_diapo_suivante(s)
	for prof in _profs:
		prof.geste("interact-right")
