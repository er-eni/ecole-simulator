class_name ModeleEcole
extends RefCounted
## Logique complète d'une école, indépendante de la 3D (testable et simulable en headless).
##
## La scène 3D de l'école OBSERVE ce modèle (signaux) et lui transmet les actions du joueur.
## Les 6 tâches : A accueil, B matériel, C cours, D pannes, E ménage, F téléphone.
## Postes numérotés globalement : salle 0 = 0..n0-1, salle 1 = n0..n0+n1-1, etc.

signal prospect_arrive
signal prospect_parti(index: int)
signal eleve_inscrit(id: int, poste: int)
signal eleve_diplome(id: int, poste: int, prime: float)
signal livraison_arrivee
signal poste_installe(poste: int)
signal salle_debloquee(salle: int)
signal session_change(salle: int, active: bool)
signal panne_apparue(cible: String)
signal panne_reparee(cible: String)
signal dechet_apparu(emplacement: int)
signal dechet_ramasse(emplacement: int)
signal contrat_signe(prime: float)
signal employe_embauche(type: String)
signal employe_forme(type: String)
signal employe_agit(type: String)
signal cours_ameliore(niveau: int)
signal confort_achete(id: String)
signal palier_debloque(palier: int)
signal prof_embauche(salle: int)
signal greve_change(en_greve: bool)
signal greve_eleves_change(en_greve: bool)
signal agent_change
signal agent_tache(cible: String)
signal agent_sommeil(endormi: bool)
signal dore_change(present: bool)

var id: String
var definition: Dictionary
var portefeuille: Portefeuille
var stats: Dictionary
var rng := RandomNumberGenerator.new()
## Portes ouvertes, salon étudiant, inspecteur.
var evenements: EvenementsEcole
## Multiplicateur venant d'ailleurs (Rush, prestige…), appliqué aux revenus.
var multiplicateur_externe: float = 1.0
## Cartes de promotion et Rush de la partie (absents dans les tests isolés).
var cartes: Cartes
var rush: Rush
var boulangerie: Boulangerie
## Améliorations du personnage et boosts de renaissance (absents dans les tests isolés).
var profil: ProfilJoueur
var renaissance: Renaissance
## Après une boîte de gâteaux, les profs se tiennent tranquilles un moment.
var calme_profs_s: float = 0.0
## Prospect doré : temps avant le suivant, et temps restant tant qu'il est là (non sauvegardés).
var minuteur_dore: float = Equilibrage.DORE_INTERVALLE_S
var dore_restant: float = 0.0

var postes_installes: Array[bool] = []
var salles_debloquees: Array[bool] = []
## id élève -> {"poste": int, "xp": float}
var eleves: Dictionary = {}
var prochain_id_eleve: int = 1
## Patience restante de chaque prospect, dans l'ordre de la file.
var file_prospects: Array[float] = []
var minuteur_prospect: float = 3.0
var cartons: int = 0
## Cartons dans les bras du joueur (comptés dans « cartons ») : l'agent n'y touche pas.
var cartons_portes: int = 0
## Vrai pendant que l'agent installe un poste (l'affichage retire alors un carton au sol).
var installation_agent: bool = false
var livraisons: Array[float] = []
var postes_commandes: int = 0
var sessions: Array[float] = []
var pannes: Array[String] = []
var dechets: Array[int] = []
var satisfaction: float = Equilibrage.SATISFACTION_BASE
var niveau_cours: int = 0
## Identifiants des équipements de confort achetés.
var confort: Array[String] = []
## Plus haut palier de contrats débloqué (0 = contrats simples).
var palier_max: int = 0
## Nombre de profs embauchés : le prof n s'occupe de la salle n.
var profs: int = 0
var _pauses_profs: Array[float] = []
## Depuis combien de temps la machine à café est en panne alors qu'il y a des profs.
var temps_sans_cafe: float = 0.0
var greve: bool = false
var greve_eleves: bool = false
## Agent d'entretien : 0 = pas embauché, sinon son niveau (1 à 3).
var agent_niveau: int = 0
var agent_endormi: bool = false
## Tâche en cours : "panne:<cible>", "dechet:<emplacement>" ou "".
var agent_cible: String = ""
var agent_reste_s: float = 0.0
var agent_sieste_s: float = 0.0
var reputation: float = 0.0
var diplomes: int = 0
var recharge_telephone: float = 0.0
var recharge_linkedin: float = 0.0
## type -> {"niveau": int, "minuteur": float}
var employes: Dictionary = {}
var minuteur_panne: float = Equilibrage.PANNE_INTERVALLE_S
var minuteur_dechet: float = Equilibrage.DECHET_INTERVALLE_S


func _init(p_id: String, p_portefeuille: Portefeuille, p_stats: Dictionary = {}) -> void:
	id = p_id
	definition = DonneesEcoles.definition(p_id)
	evenements = EvenementsEcole.new(self)
	portefeuille = p_portefeuille
	stats = p_stats
	var salles: Array = definition["salles"]
	for s: Dictionary in salles:
		salles_debloquees.append(float(s["prix"]) <= 0.0)
		sessions.append(0.0)
		_pauses_profs.append(0.0)
		for i in int(s["postes"]):
			postes_installes.append(false)
	for i in mini(int(definition["postes_depart"]), postes_installes.size()):
		postes_installes[i] = true


# ===================== Requêtes =====================

func nb_salles() -> int:
	return salles_debloquees.size()


func nb_postes_total() -> int:
	return postes_installes.size()


func nb_postes_installes() -> int:
	return postes_installes.count(true)


func nb_eleves() -> int:
	return eleves.size()


func salle_du_poste(poste: int) -> int:
	var cumul := 0
	var salles: Array = definition["salles"]
	for s in salles.size():
		cumul += int(salles[s]["postes"])
		if poste < cumul:
			return s
	return salles.size() - 1


func premier_poste_salle(salle: int) -> int:
	var cumul := 0
	var salles: Array = definition["salles"]
	for s in salle:
		cumul += int(salles[s]["postes"])
	return cumul


func nom_salle(salle: int) -> String:
	return str(definition["salles"][salle]["nom"])


func prix_salle(salle: int) -> float:
	return float(definition["salles"][salle]["prix"])


## Les salles les plus chères rapportent davantage par élève.
func rentabilite_salle(salle: int) -> float:
	return float(definition["salles"][salle]["rentabilite"])


## Prix adapté à la ville : moins cher au début de la route, plus cher au bout.
func prix_local(prix: float) -> float:
	return roundf(prix * float(definition["facteur_prix"]))


func prix_confort(c: String) -> float:
	return prix_local(float(Equilibrage.CONFORT[c]["prix"]))


## Somme des bonus de cartes et de renaissance pour un effet.
func bonus(effet: String) -> float:
	var total := cartes.bonus(effet) if cartes != null else 0.0
	if renaissance != null:
		total += renaissance.bonus(effet)
	return total


func delai_livraison() -> float:
	return Equilibrage.LIVRAISON_DELAI_S / (profil.vitesse_livraison() if profil != null else 1.0)


func poste_occupe(poste: int) -> bool:
	for e: Dictionary in eleves.values():
		if int(e["poste"]) == poste:
			return true
	return false


## Premier poste installé et libre dans une salle ouverte, ou -1.
func poste_libre() -> int:
	for p in nb_postes_total():
		if postes_installes[p] and salles_debloquees[salle_du_poste(p)] and not poste_occupe(p):
			return p
	return -1


func places_libres() -> int:
	var n := 0
	for p in nb_postes_total():
		if postes_installes[p] and salles_debloquees[salle_du_poste(p)] and not poste_occupe(p):
			n += 1
	return n


func places_totales() -> int:
	var n := 0
	for p in nb_postes_total():
		if postes_installes[p] and salles_debloquees[salle_du_poste(p)]:
			n += 1
	return n


## Emplacement pouvant recevoir un carton (salle ouverte, pas encore équipé).
func emplacement_installable(poste: int) -> bool:
	return poste >= 0 and poste < nb_postes_total() and not postes_installes[poste] \
		and salles_debloquees[salle_du_poste(poste)]


func eleves_dans_salle(salle: int) -> int:
	var n := 0
	for e: Dictionary in eleves.values():
		if salle_du_poste(int(e["poste"])) == salle:
			n += 1
	return n


func session_active(salle: int) -> bool:
	return sessions[salle] > 0.0


func eleve_du_poste(poste: int) -> int:
	for cle: int in eleves:
		if int(eleves[cle]["poste"]) == poste:
			return cle
	return -1


func progression_eleve(id_eleve: int) -> float:
	if not eleves.has(id_eleve):
		return 0.0
	return clampf(float(eleves[id_eleve]["xp"]) / Equilibrage.XP_DIPLOME, 0.0, 1.0)


func prix_poste() -> float:
	return prix_local(Equilibrage.POSTE_PRIX_BASE * pow(Equilibrage.POSTE_PRIX_CROISSANCE, postes_commandes))


## Postes encore commandables (emplacements libres des salles ouvertes, hors commandes en cours).
func postes_commandables() -> int:
	var libres := 0
	for p in nb_postes_total():
		if emplacement_installable(p):
			libres += 1
	return libres - cartons - livraisons.size()


func multiplicateur_satisfaction() -> float:
	return lerpf(Equilibrage.SATISFACTION_MULT_MIN, Equilibrage.SATISFACTION_MULT_MAX, satisfaction / 100.0)


func satisfaction_cible() -> float:
	var total := Equilibrage.SATISFACTION_BASE + bonus("satisfaction")
	if boulangerie != null:
		total += boulangerie.bonus_satisfaction()
	for c in confort:
		total += float(Equilibrage.CONFORT[c]["bonus"])
	var penalite := dechets.size() * Equilibrage.SATISFACTION_PENALITE_DECHET \
		+ pannes.size() * Equilibrage.SATISFACTION_PENALITE_PANNE
	return clampf(total - penalite, 0.0, 100.0)


func multiplicateur_arrivee() -> float:
	return lerpf(Equilibrage.ARRIVEE_MULT_MIN, Equilibrage.ARRIVEE_MULT_MAX, satisfaction / 100.0) * evenements.facteur_arrivee()


func duree_session() -> float:
	return Equilibrage.SESSION_DUREES_S[niveau_cours]


## Prix de la prochaine amélioration des cours, ou -1 au niveau maximum.
func prix_amelioration_cours() -> float:
	if niveau_cours >= Equilibrage.SESSION_AMELIORATIONS_PRIX.size():
		return -1.0
	return prix_local(Equilibrage.SESSION_AMELIORATIONS_PRIX[niveau_cours])


func a_confort(c: String) -> bool:
	return confort.has(c)


## Prix du prochain prof, ou -1 si toutes les salles ont le leur.
func prix_prof() -> float:
	if profs >= nb_salles():
		return -1.0
	return prix_local(Equilibrage.PROF_PRIX_BASE * pow(Equilibrage.PROF_PRIX_CROISSANCE, profs))


## Facteur de revenus de la ville.
func multiplicateur_ville() -> float:
	return float(definition["multiplicateur"])


## Prix de l'embauche (niveau 1) ou de la formation suivante de l'agent, -1 au niveau maximum.
func prix_agent() -> float:
	if agent_niveau >= Equilibrage.AGENT_PRIX.size():
		return -1.0
	return prix_local(Equilibrage.AGENT_PRIX[agent_niveau])


func revenu_par_seconde() -> float:
	if greve_eleves or eleves.is_empty():
		return 0.0
	var rentabilite := 0.0
	for e: Dictionary in eleves.values():
		rentabilite += rentabilite_salle(salle_du_poste(int(e["poste"])))
	return CalculsEconomie.revenu_par_seconde(nb_eleves(), Equilibrage.FRAIS_SCOLARITE_PAR_ELEVE_S,
		multiplicateur_satisfaction() * multiplicateur_externe * multiplicateur_ville() * (1.0 + bonus("frais")) \
			* rentabilite / nb_eleves())


## Le démarchage se fait depuis le bureau, qui n'existe qu'à partir de la 2e ville.
func a_telephone() -> bool:
	return bool(definition["bureau"])


func telephone_pret() -> bool:
	return a_telephone() and recharge_telephone <= 0.0


func prime_contrat(palier: int = 0) -> float:
	return (Equilibrage.TELEPHONE_PRIME_BASE + Equilibrage.TELEPHONE_PRIME_PAR_DIPLOME * diplomes) \
		* float(Equilibrage.CONTRATS[palier]["multiplicateur"]) * multiplicateur_ville()


func a_employe(type: String) -> bool:
	return employes.has(type)


func prix_employe(type: String) -> float:
	return prix_local(float(Equilibrage.EMPLOYES[type]["prix"]))


## Niveau de formation d'un employé (0 s'il n'est pas embauché).
func niveau_employe(type: String) -> int:
	return int(employes[type]["niveau"]) if employes.has(type) else 0


func vitesse_employe(type: String) -> float:
	var vitesses := Equilibrage.EMPLOYES_VITESSES
	return vitesses[clampi(niveau_employe(type) - 1, 0, vitesses.size() - 1)]


## Prix de la prochaine formation de l'employé, ou -1 s'il n'est pas embauché ou au niveau maximum.
func prix_formation_employe(type: String) -> float:
	var n := niveau_employe(type)
	if n < 1 or n > Equilibrage.EMPLOYES_FORMATION_PRIX.size():
		return -1.0
	return prix_local(Equilibrage.EMPLOYES_FORMATION_PRIX[n - 1])


func former_employe(type: String) -> bool:
	var prix := prix_formation_employe(type)
	if prix < 0.0 or not portefeuille.depenser(prix):
		return false
	employes[type]["niveau"] = niveau_employe(type) + 1
	_stat("employes_formes")
	employe_forme.emit(type)
	return true


## Cibles de panne possibles (PC occupés + équipements), hors cibles déjà en panne.
func cibles_panne_possibles() -> Array[String]:
	var candidates: Array[String] = []
	for e: Dictionary in eleves.values():
		candidates.append("poste_%d" % int(e["poste"]))
	var equipements: Array = definition["equipements"]
	for eq: String in equipements:
		candidates.append(eq)
	var cibles: Array[String] = []
	for c in candidates:
		if not pannes.has(c):
			cibles.append(c)
	return cibles


func poste_en_panne(poste: int) -> bool:
	return pannes.has("poste_%d" % poste)


# ===================== Actions =====================

## Tâche A. Renvoie "ok", "aucun_prospect" ou "places_pleines".
func accueillir() -> String:
	if file_prospects.is_empty():
		return "aucun_prospect"
	var poste := poste_libre()
	if poste < 0:
		return "places_pleines"
	file_prospects.pop_front()
	var id_eleve := prochain_id_eleve
	prochain_id_eleve += 1
	eleves[id_eleve] = {"poste": poste, "xp": 0.0}
	_stat("eleves_accueillis")
	eleve_inscrit.emit(id_eleve, poste)
	return "ok"


## Tâche B : commande d'un poste (livré par camion après un délai).
func commander_poste() -> bool:
	if postes_commandables() <= 0 or not portefeuille.depenser(prix_poste()):
		return false
	postes_commandes += 1
	_stat("postes_commandes")
	livraisons.append(delai_livraison())
	return true


## Tâche B : installation d'un carton sur un emplacement.
func installer_carton(poste: int) -> bool:
	if cartons <= 0 or not emplacement_installable(poste):
		return false
	cartons -= 1
	postes_installes[poste] = true
	_stat("postes_installes")
	poste_installe.emit(poste)
	return true


## Tâche C. Renvoie "ok", "greve", "greve_eleves", "deja" ou "aucun_eleve".
func lancer_session(salle: int) -> String:
	if greve:
		return "greve"
	if greve_eleves:
		return "greve_eleves"
	if session_active(salle):
		return "deja"
	if eleves_dans_salle(salle) <= 0:
		return "aucun_eleve"
	sessions[salle] = duree_session()
	_stat("cours_donnes")
	session_change.emit(salle, true)
	return "ok"


## Tâche D.
func reparer(cible: String) -> bool:
	if not pannes.has(cible):
		return false
	pannes.erase(cible)
	_stat("pannes_reparees")
	panne_reparee.emit(cible)
	if cible == "cafe":
		_avancer_greve(0.0)
	return true


## Tâche E.
func ramasser(emplacement: int) -> bool:
	if not dechets.has(emplacement):
		return false
	dechets.erase(emplacement)
	satisfaction = minf(satisfaction + Equilibrage.SATISFACTION_BONUS_MENAGE, 100.0)
	_stat("dechets_ramasses")
	dechet_ramasse.emit(emplacement)
	return true


## Tâche F : appel réussi. Renvoie la prime (0 si le téléphone n'est pas prêt).
func signer_contrat(palier: int = 0) -> float:
	if not telephone_pret() or palier < 0 or palier > palier_max:
		return 0.0
	var prime := prime_contrat(palier)
	portefeuille.ajouter(prime)
	reputation += Equilibrage.TELEPHONE_REPUTATION
	recharge_telephone = Equilibrage.TELEPHONE_RECHARGE_S
	_stat("contrats_signes")
	contrat_signe.emit(prime)
	return prime


## Post LinkedIn depuis l'ordinateur du bureau : des prospects arrivent d'un coup.
## Renvoie le nombre de prospects (0 si indisponible).
func publier_post() -> int:
	if not bool(definition["bureau"]) or recharge_linkedin > 0.0:
		return 0
	var n := mini(Equilibrage.LINKEDIN_PROSPECTS, file_max() - file_prospects.size())
	if n <= 0:
		return 0
	recharge_linkedin = Equilibrage.LINKEDIN_RECHARGE_S * (1.0 - minf(bonus("linkedin"), 0.6))
	for i in n:
		file_prospects.append(Equilibrage.PROSPECT_PATIENCE_S)
		prospect_arrive.emit()
	_stat("posts_linkedin")
	return n


## File la plus longue possible (arrivées normales et post compris).
func file_max() -> int:
	return Equilibrage.PROSPECT_FILE_MAX + Equilibrage.LINKEDIN_PROSPECTS


func appel_rate() -> void:
	recharge_telephone = Equilibrage.TELEPHONE_RECHARGE_ECHEC_S


## Améliorations payantes : durée des cours.
func ameliorer_cours() -> bool:
	var prix := prix_amelioration_cours()
	if prix < 0.0 or not portefeuille.depenser(prix):
		return false
	niveau_cours += 1
	_stat("cours_ameliores")
	cours_ameliore.emit(niveau_cours)
	return true


## Améliorations payantes : confort (chauffage, clim…).
func acheter_confort(c: String) -> bool:
	if not Equilibrage.CONFORT.has(c) or confort.has(c):
		return false
	if not portefeuille.depenser(prix_confort(c)):
		return false
	confort.append(c)
	_stat("conforts_achetes")
	confort_achete.emit(c)
	return true


## Le prof n donne seul les cours de la salle n (qui doit être ouverte).
func embaucher_prof() -> bool:
	var prix := prix_prof()
	if prix < 0.0 or not salles_debloquees[profs] or not portefeuille.depenser(prix):
		return false
	profs += 1
	_stat("profs_embauches")
	prof_embauche.emit(profs - 1)
	return true


## Embauche l'agent d'entretien, puis le forme au niveau suivant.
func ameliorer_agent() -> bool:
	var prix := prix_agent()
	if prix < 0.0 or not portefeuille.depenser(prix):
		return false
	agent_niveau += 1
	if agent_niveau == 1:
		_stat("agents_embauches")
		agent_sieste_s = _delai_sieste()
	agent_change.emit()
	return true


func reveiller_agent() -> bool:
	if not agent_endormi:
		return false
	agent_endormi = false
	agent_sieste_s = _delai_sieste()
	_stat("agents_reveilles")
	agent_sommeil.emit(false)
	return true


func _delai_sieste() -> float:
	return Equilibrage.AGENT_DELAIS_SIESTE_S[agent_niveau - 1] * rng.randf_range(0.7, 1.3)


## L'agent traite une panne, sinon un déchet ; il lui arrive de partir dormir.
func _avancer_agent(delta: float) -> void:
	if agent_niveau <= 0 or agent_endormi:
		return
	agent_sieste_s -= delta
	if agent_sieste_s <= 0.0:
		agent_endormi = true
		agent_cible = ""
		agent_sommeil.emit(true)
		return
	if agent_cible != "" and not _tache_agent_valide():
		agent_cible = ""   # le joueur s'en est chargé
	if agent_cible == "":
		var poste_a_monter := _poste_pour_agent()
		if not pannes.is_empty():
			agent_cible = "panne:" + pannes[0]
		elif poste_a_monter >= 0:
			agent_cible = "carton:%d" % poste_a_monter
		elif not dechets.is_empty():
			agent_cible = "dechet:%d" % dechets[0]
		else:
			return
		agent_reste_s = Equilibrage.AGENT_INSTALLATION_S if agent_cible.begins_with("carton:") \
			else Equilibrage.AGENT_DUREES_TACHE_S[agent_niveau - 1]
		agent_tache.emit(agent_cible)
		return
	agent_reste_s -= delta
	if agent_reste_s <= 0.0:
		var parties := agent_cible.split(":")
		agent_cible = ""
		if parties[0] == "panne":
			reparer(parties[1])
		elif parties[0] == "carton":
			installation_agent = true
			installer_carton(int(parties[1]))
			installation_agent = false
		else:
			ramasser(int(parties[1]))


func _tache_agent_valide() -> bool:
	var parties := agent_cible.split(":")
	if parties[0] == "carton":
		return cartons - cartons_portes > 0 and emplacement_installable(int(parties[1]))
	return pannes.has(parties[1]) if parties[0] == "panne" else dechets.has(int(parties[1]))


## Au niveau 3, l'agent monte les postes livrés : premier emplacement possible, ou -1.
func _poste_pour_agent() -> int:
	if agent_niveau < Equilibrage.AGENT_NIVEAU_INSTALLATION or cartons - cartons_portes <= 0:
		return -1
	for p in nb_postes_total():
		if emplacement_installable(p):
			return p
	return -1


## Des cacahuètes partout : salit jusqu'à « nombre » emplacements libres.
func salir(nombre: int) -> int:
	var faits := 0
	for e in int(definition["emplacements_dechets"]):
		if faits >= nombre:
			break
		if not dechets.has(e):
			dechets.append(e)
			dechet_apparu.emit(e)
			faits += 1
	return faits


func _avancer_greve_eleves() -> void:
	var en_greve := greve_eleves
	if eleves.is_empty() or satisfaction >= Equilibrage.GREVE_ELEVES_FIN:
		en_greve = false
	elif satisfaction < Equilibrage.GREVE_ELEVES_SEUIL:
		en_greve = true
	if en_greve == greve_eleves:
		return
	greve_eleves = en_greve
	if en_greve:
		_stat("greves_eleves")
		for s in sessions.size():
			if sessions[s] > 0.0:
				sessions[s] = 0.0
				session_change.emit(s, false)
	greve_eleves_change.emit(en_greve)


## École que le joueur ne visite pas : seuls les frais de scolarité rentrent.
func avancer_abstrait(delta: float) -> void:
	var revenu := revenu_par_seconde()
	if revenu > 0.0 and delta > 0.0:
		portefeuille.ajouter(revenu * delta)


func debloquer_salle(salle: int) -> bool:
	if salle < 0 or salle >= nb_salles() or salles_debloquees[salle]:
		return false
	if not portefeuille.depenser(prix_salle(salle)):
		return false
	salles_debloquees[salle] = true
	_stat("salles_debloquees")
	salle_debloquee.emit(salle)
	return true


func embaucher(type: String) -> bool:
	if not Equilibrage.EMPLOYES.has(type) or employes.has(type):
		return false
	if not portefeuille.depenser(prix_employe(type)):
		return false
	employes[type] = {"niveau": 1, "minuteur": 1.0}
	_stat("employes_embauches")
	employe_embauche.emit(type)
	return true


# ===================== Simulation du temps =====================

func avancer(delta: float) -> void:
	if delta <= 0.0:
		return
	# Frais de scolarité continus
	var revenu := revenu_par_seconde()
	if revenu > 0.0:
		portefeuille.ajouter(revenu * delta)
	_avancer_prospects(delta)
	_avancer_livraisons(delta)
	_avancer_cours(delta)
	_avancer_incidents(delta)
	# Satisfaction : rejoint progressivement sa cible
	satisfaction = move_toward(satisfaction, satisfaction_cible(), Equilibrage.SATISFACTION_VITESSE_S * delta)
	recharge_telephone = maxf(recharge_telephone - delta, 0.0)
	recharge_linkedin = maxf(recharge_linkedin - delta, 0.0)
	_avancer_employes(delta)
	evenements.avancer(delta)
	_avancer_agent(delta)
	_avancer_greve_eleves()
	_avancer_greve(delta)
	_avancer_profs(delta)
	_debloquer_paliers()
	_avancer_dore(delta)


## La machine à café en panne fait partir les profs en manifestation : plus aucun cours.
func _avancer_greve(delta: float) -> void:
	calme_profs_s = maxf(calme_profs_s - delta, 0.0)
	if profs > 0 and pannes.has("cafe") and calme_profs_s <= 0.0:
		temps_sans_cafe = minf(temps_sans_cafe + delta, Equilibrage.GREVE_DELAI_S)
	else:
		temps_sans_cafe = 0.0
	var en_greve := temps_sans_cafe >= Equilibrage.GREVE_DELAI_S
	if en_greve == greve:
		return
	greve = en_greve
	if greve:
		_stat("greves")
		for s in sessions.size():
			if sessions[s] > 0.0:
				sessions[s] = 0.0
				session_change.emit(s, false)
	greve_change.emit(greve)


## La boîte de gâteaux : les profs rentrent, les étudiants aussi.
func calmer_greve() -> void:
	calme_profs_s = Equilibrage.BOITE_CALME_S
	temps_sans_cafe = 0.0
	if greve:
		greve = false
		greve_change.emit(false)
	if greve_eleves:
		satisfaction = maxf(satisfaction, Equilibrage.GREVE_ELEVES_FIN)
		greve_eleves = false
		greve_eleves_change.emit(false)


func _avancer_profs(delta: float) -> void:
	if greve:
		return
	for s in profs:
		if session_active(s):
			_pauses_profs[s] = Equilibrage.PROF_PAUSE_S
			continue
		_pauses_profs[s] = maxf(_pauses_profs[s] - delta, 0.0)
		if _pauses_profs[s] <= 0.0:
			lancer_session(s)


func _debloquer_paliers() -> void:
	if not a_telephone():
		return
	while palier_max + 1 < Equilibrage.CONTRATS.size() \
			and satisfaction >= float(Equilibrage.CONTRATS[palier_max + 1]["satisfaction"]):
		palier_max += 1
		palier_debloque.emit(palier_max)


## Le prospect doré n'apparaît qu'une fois l'école lancée.
func dore_possible() -> bool:
	return float(stats.get("employes_embauches", 0.0)) >= 1.0 \
		or float(stats.get("eleves_diplomes", 0.0)) >= Equilibrage.DORE_DIPLOMES_REQUIS


func _avancer_dore(delta: float) -> void:
	if not dore_possible():
		return
	if dore_restant > 0.0:
		dore_restant -= delta
		if dore_restant <= 0.0:
			dore_restant = 0.0
			dore_change.emit(false)
		return
	minuteur_dore -= delta * (1.0 + bonus("dore"))
	if minuteur_dore <= 0.0:
		faire_venir_dore()


func faire_venir_dore() -> void:
	minuteur_dore = Equilibrage.DORE_INTERVALLE_S * rng.randf_range(0.6, 1.4)
	dore_restant = Equilibrage.DORE_DUREE_S
	dore_change.emit(true)


## Le joueur rattrape le prospect doré. Renvoie {"type": jackpot|pluie|folie, "montant", "n"},
## ou {} s'il est déjà parti.
func attraper_dore() -> Dictionary:
	if dore_restant <= 0.0:
		return {}
	dore_restant = 0.0
	dore_change.emit(false)
	_stat("dores_attrapes")
	var types: Array[String] = ["jackpot", "pluie", "folie"]
	var type: String = types[rng.randi_range(0, types.size() - 1)]
	var places := file_max() - file_prospects.size()
	if (type == "pluie" and places <= 0) or (type == "folie" and rush == null):
		type = "jackpot"
	var resultat := {"type": type, "montant": 0.0, "n": 0}
	match type:
		"jackpot":
			var montant := maxf(Equilibrage.DORE_JACKPOT_MIN * multiplicateur_ville(),
				revenu_par_seconde() * Equilibrage.DORE_JACKPOT_S) * (1.0 + bonus("dore_gain"))
			portefeuille.ajouter(montant)
			resultat["montant"] = montant
		"pluie":
			var n := mini(Equilibrage.DORE_PLUIE, places)
			for i in n:
				file_prospects.append(Equilibrage.PROSPECT_PATIENCE_S)
				prospect_arrive.emit()
			resultat["n"] = n
		"folie":
			rush.lancer_folie()
	return resultat


func _avancer_prospects(delta: float) -> void:
	if file_prospects.size() < Equilibrage.PROSPECT_FILE_MAX:
		var vitesse := (1.0 + reputation * Equilibrage.REPUTATION_EFFET_ARRIVEE) * multiplicateur_arrivee() * (1.0 + bonus("arrivees"))
		minuteur_prospect -= delta * vitesse
		if minuteur_prospect <= 0.0:
			minuteur_prospect = Equilibrage.PROSPECT_INTERVALLE_S * rng.randf_range(0.8, 1.2)
			file_prospects.append(Equilibrage.PROSPECT_PATIENCE_S)
			prospect_arrive.emit()
	var i := 0
	while i < file_prospects.size():
		file_prospects[i] -= delta
		if file_prospects[i] <= 0.0:
			file_prospects.remove_at(i)
			_stat("prospects_perdus")
			prospect_parti.emit(i)
		else:
			i += 1


func _avancer_livraisons(delta: float) -> void:
	var i := 0
	while i < livraisons.size():
		livraisons[i] -= delta
		if livraisons[i] <= 0.0:
			livraisons.remove_at(i)
			cartons += 1
			livraison_arrivee.emit()
		else:
			i += 1


func _avancer_cours(delta: float) -> void:
	# Temps de session réellement couvert pendant ce pas (exact même avec un grand delta).
	var temps_session: Array[float] = []
	for s in sessions.size():
		temps_session.append(minf(delta, sessions[s]))
	var diplomes_ce_tour: Array[int] = []
	for cle: int in eleves:
		var e: Dictionary = eleves[cle]
		var poste := int(e["poste"])
		if poste_en_panne(poste):
			continue
		if greve_eleves or evenements.est_guide(cle):
			continue   # un guide des portes ouvertes ne suit pas les cours
		var gain := Equilibrage.XP_PASSIF_S * delta + Equilibrage.XP_SESSION_S * temps_session[salle_du_poste(poste)]
		e["xp"] = float(e["xp"]) + gain * (1.0 + bonus("xp"))
		if float(e["xp"]) >= Equilibrage.XP_DIPLOME:
			diplomes_ce_tour.append(cle)
	for cle in diplomes_ce_tour:
		var poste := int(eleves[cle]["poste"])
		eleves.erase(cle)
		diplomes += 1
		reputation += Equilibrage.REPUTATION_PAR_DIPLOME
		var prime := Equilibrage.PRIME_DIPLOME * multiplicateur_externe * multiplicateur_ville() \
			* rentabilite_salle(salle_du_poste(poste)) * (1.0 + bonus("primes"))
		portefeuille.ajouter(prime)
		_stat("eleves_diplomes")
		eleve_diplome.emit(cle, poste, prime)
	for s in sessions.size():
		if sessions[s] > 0.0:
			sessions[s] = maxf(sessions[s] - delta, 0.0)
			if sessions[s] <= 0.0:
				session_change.emit(s, false)


func _avancer_incidents(delta: float) -> void:
	if eleves.is_empty():
		return
	minuteur_panne -= delta
	if minuteur_panne <= 0.0:
		# Plus il y a de pannes en cours, plus la suivante tarde.
		minuteur_panne = Equilibrage.PANNE_INTERVALLE_S * rng.randf_range(0.7, 1.3) \
			* (1.0 + Equilibrage.PANNE_RALENTISSEMENT * pannes.size()) * (1.0 + bonus("pannes"))
		var cibles := cibles_panne_possibles()
		if pannes.size() < Equilibrage.PANNE_MAX and not cibles.is_empty():
			var cible: String = cibles[rng.randi_range(0, cibles.size() - 1)]
			pannes.append(cible)
			panne_apparue.emit(cible)
	minuteur_dechet -= delta
	if minuteur_dechet <= 0.0:
		minuteur_dechet = Equilibrage.DECHET_INTERVALLE_S * rng.randf_range(0.7, 1.3) * (1.0 + bonus("dechets"))
		var libres: Array[int] = []
		for e in int(definition["emplacements_dechets"]):
			if not dechets.has(e):
				libres.append(e)
		if dechets.size() < Equilibrage.DECHET_MAX and not libres.is_empty():
			var emplacement := libres[rng.randi_range(0, libres.size() - 1)]
			dechets.append(emplacement)
			dechet_apparu.emit(emplacement)


func _avancer_employes(delta: float) -> void:
	for type: String in employes:
		var emp: Dictionary = employes[type]
		emp["minuteur"] = float(emp["minuteur"]) - delta
		if float(emp["minuteur"]) > 0.0:
			continue
		var intervalle := float(Equilibrage.EMPLOYES[type]["intervalle_s"]) / vitesse_employe(type)
		emp["minuteur"] = intervalle
		if _travail_employe(type):
			employe_agit.emit(type)


## Action automatique d'un employé. Renvoie true s'il a fait quelque chose.
func _travail_employe(type: String) -> bool:
	match type:
		"secretaire":
			return accueillir() == "ok"
	return false


func _stat(cle: String, valeur: float = 1.0) -> void:
	stats[cle] = float(stats.get(cle, 0.0)) + valeur


# ===================== Sérialisation =====================

func vers_dictionnaire() -> Dictionary:
	var liste_eleves: Array = []
	for cle: int in eleves:
		liste_eleves.append({"id": cle, "poste": eleves[cle]["poste"], "xp": eleves[cle]["xp"]})
	return {
		"postes_installes": postes_installes.duplicate(),
		"salles_debloquees": salles_debloquees.duplicate(),
		"eleves": liste_eleves,
		"prochain_id_eleve": prochain_id_eleve,
		"evenements": evenements.vers_dictionnaire(),
		"file_prospects": file_prospects.duplicate(),
		"minuteur_prospect": minuteur_prospect,
		"cartons": cartons,
		"livraisons": livraisons.duplicate(),
		"postes_commandes": postes_commandes,
		"sessions": sessions.duplicate(),
		"pannes": pannes.duplicate(),
		"dechets": dechets.duplicate(),
		"satisfaction": satisfaction,
		"niveau_cours": niveau_cours,
		"confort": confort.duplicate(),
		"palier_max": palier_max,
		"profs": profs,
		"temps_sans_cafe": temps_sans_cafe,
		"greve_eleves": greve_eleves,
		"agent_niveau": agent_niveau,
		"agent_endormi": agent_endormi,
		"agent_sieste_s": agent_sieste_s,
		"reputation": reputation,
		"diplomes": diplomes,
		"recharge_telephone": recharge_telephone,
		"recharge_linkedin": recharge_linkedin,
		"employes": employes.duplicate(true),
		"minuteur_panne": minuteur_panne,
		"minuteur_dechet": minuteur_dechet,
	}


## Charge un état sauvegardé en validant chaque valeur (les données invalides sont ignorées).
func depuis_dictionnaire(d: Dictionary) -> void:
	var pi: Variant = d.get("postes_installes")
	if pi is Array:
		for i in mini((pi as Array).size(), postes_installes.size()):
			postes_installes[i] = bool(pi[i])
	var sd: Variant = d.get("salles_debloquees")
	if sd is Array:
		for i in mini((sd as Array).size(), salles_debloquees.size()):
			salles_debloquees[i] = salles_debloquees[i] or bool(sd[i])
	eleves.clear()
	var le: Variant = d.get("eleves")
	if le is Array:
		for e: Variant in le:
			if not (e is Dictionary):
				continue
			var poste := int(_n(e.get("poste"), -1.0))
			var cle := int(_n(e.get("id"), -1.0))
			if poste < 0 or poste >= nb_postes_total() or not postes_installes[poste] or poste_occupe(poste) or cle < 0:
				continue
			eleves[cle] = {"poste": poste, "xp": clampf(_n(e.get("xp"), 0.0), 0.0, Equilibrage.XP_DIPLOME)}
	prochain_id_eleve = maxi(int(_n(d.get("prochain_id_eleve"), 1.0)), 1)
	for cle: int in eleves:
		prochain_id_eleve = maxi(prochain_id_eleve, cle + 1)
	file_prospects.clear()
	var fp: Variant = d.get("file_prospects")
	if fp is Array:
		for v: Variant in fp:
			if file_prospects.size() < file_max():
				file_prospects.append(clampf(_n(v, 0.0), 1.0, Equilibrage.PROSPECT_PATIENCE_S))
	minuteur_prospect = clampf(_n(d.get("minuteur_prospect"), 3.0), 0.0, 1000.0)
	cartons = clampi(int(_n(d.get("cartons"), 0.0)), 0, nb_postes_total())
	livraisons.clear()
	var lv: Variant = d.get("livraisons")
	if lv is Array:
		for v: Variant in lv:
			livraisons.append(clampf(_n(v, 0.0), 0.0, Equilibrage.LIVRAISON_DELAI_S))
	postes_commandes = maxi(int(_n(d.get("postes_commandes"), 0.0)), 0)
	# Avant les sessions : la durée maximale d'un cours dépend du niveau d'amélioration.
	niveau_cours = clampi(int(_n(d.get("niveau_cours"), 0.0)), 0, Equilibrage.SESSION_DUREES_S.size() - 1)
	var ss: Variant = d.get("sessions")
	if ss is Array:
		for i in mini((ss as Array).size(), sessions.size()):
			sessions[i] = clampf(_n(ss[i], 0.0), 0.0, duree_session())
	pannes.clear()
	var pn: Variant = d.get("pannes")
	if pn is Array:
		for v: Variant in pn:
			if v is String and not pannes.has(v):
				pannes.append(v)
	dechets.clear()
	var dc: Variant = d.get("dechets")
	if dc is Array:
		for v: Variant in dc:
			var e := int(_n(v, -1.0))
			if e >= 0 and e < int(definition["emplacements_dechets"]) and not dechets.has(e):
				dechets.append(e)
	satisfaction = clampf(_n(d.get("satisfaction"), Equilibrage.SATISFACTION_BASE), 0.0, 100.0)
	confort.clear()
	var cf: Variant = d.get("confort")
	if cf is Array:
		for v: Variant in cf:
			if v is String and Equilibrage.CONFORT.has(v) and not confort.has(v):
				confort.append(v)
	palier_max = clampi(int(_n(d.get("palier_max"), 0.0)), 0, Equilibrage.CONTRATS.size() - 1)
	profs = clampi(int(_n(d.get("profs"), 0.0)), 0, nb_salles())
	agent_niveau = clampi(int(_n(d.get("agent_niveau"), 0.0)), 0, Equilibrage.AGENT_PRIX.size())
	agent_endormi = agent_niveau > 0 and bool(d.get("agent_endormi", false))
	agent_sieste_s = clampf(_n(d.get("agent_sieste_s"), 60.0), 1.0, 1000.0)
	agent_cible = ""
	greve_eleves = bool(d.get("greve_eleves", false))
	temps_sans_cafe = clampf(_n(d.get("temps_sans_cafe"), 0.0), 0.0, Equilibrage.GREVE_DELAI_S)
	greve = profs > 0 and pannes.has("cafe") and temps_sans_cafe >= Equilibrage.GREVE_DELAI_S
	reputation = maxf(_n(d.get("reputation"), 0.0), 0.0)
	diplomes = maxi(int(_n(d.get("diplomes"), 0.0)), 0)
	recharge_telephone = clampf(_n(d.get("recharge_telephone"), 0.0), 0.0, Equilibrage.TELEPHONE_RECHARGE_S)
	recharge_linkedin = clampf(_n(d.get("recharge_linkedin"), 0.0), 0.0, Equilibrage.LINKEDIN_RECHARGE_S)
	employes.clear()
	var em: Variant = d.get("employes")
	if em is Dictionary:
		for type: Variant in em:
			if type is String and Equilibrage.EMPLOYES.has(type) and em[type] is Dictionary:
				employes[type] = {"niveau": maxi(int(_n(em[type].get("niveau"), 1.0)), 1),
					"minuteur": clampf(_n(em[type].get("minuteur"), 1.0), 0.0, 100.0)}
	var ev: Variant = d.get("evenements")
	evenements.depuis_dictionnaire(ev if ev is Dictionary else {})
	minuteur_panne = clampf(_n(d.get("minuteur_panne"), Equilibrage.PANNE_INTERVALLE_S), 0.0, 1000.0)
	minuteur_dechet = clampf(_n(d.get("minuteur_dechet"), Equilibrage.DECHET_INTERVALLE_S), 0.0, 1000.0)


## Nombre fini lu depuis le JSON, sinon valeur par défaut.
static func _n(valeur: Variant, defaut: float) -> float:
	if valeur is int or valeur is float:
		var f := float(valeur)
		return f if is_finite(f) else defaut
	return defaut
