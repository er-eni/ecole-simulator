class_name EvenementsEcole
extends RefCounted
## Événements d'une école : portes ouvertes (élèves guides), salon étudiant (stand payant) et visite de l'inspecteur.
## Logique pure ; ModeleEcole l'avance et lui prête son état. Les durées et les gains sont dans Equilibrage.

## type ("portes_ouvertes", "salon", "inspection") et détails (voir les émissions ci-dessous).
signal evenement(type: String, details: Dictionary)

## Référence faible : le modèle possède ses événements (sinon les deux ne seraient jamais libérés).
var modele: ModeleEcole:
	get:
		return _modele.get_ref() as ModeleEcole
var _modele: WeakRef

var po_restant: float = 0.0
var po_recharge: float = 0.0
var po_guides: Array[int] = []

## Blocus devant l'école, livreur de pizzas devant la porte : réduisent les arrivées (voir le téléphone).
var blocus: bool = false
var pizzas: bool = false
var salon_restant: float = 0.0
var salon_recharge: float = 0.0

var inspection_attente: float = Equilibrage.INSPECTION_INTERVALLE_S
var inspection_restant: float = 0.0


func _init(p_modele: ModeleEcole) -> void:
	_modele = weakref(p_modele)


# ----- Portes ouvertes -----

func portes_ouvertes_en_cours() -> bool:
	return po_restant > 0.0


func est_guide(id_eleve: int) -> bool:
	return po_restant > 0.0 and po_guides.has(id_eleve)


## "ok", "deja", "recharge" ou "eleves" (personne à missionner).
func lancer_portes_ouvertes() -> String:
	if po_restant > 0.0:
		return "deja"
	if po_recharge > 0.0:
		return "recharge"
	var ids: Array = modele.eleves.keys()
	ids.sort()
	if ids.is_empty():
		return "eleves"
	po_guides.clear()
	for i in mini(ids.size(), Equilibrage.PO_GUIDES_MAX):
		po_guides.append(int(ids[i]))
	po_restant = Equilibrage.PO_DUREE_S
	evenement.emit("portes_ouvertes", {"etat": "debut", "guides": po_guides.duplicate()})
	return "ok"


# ----- Salon étudiant -----

func salon_actif() -> bool:
	return salon_restant > 0.0


func facteur_arrivee() -> float:
	var f := Equilibrage.SALON_FACTEUR if salon_restant > 0.0 else 1.0
	# Les ennuis du téléphone (blocus, pile de pizzas) ne sont pas sauvegardés : ils durent le temps de la scène.
	return f * Equilibrage.BLOCUS_FACTEUR if blocus else f * Equilibrage.PIZZA_FACTEUR if pizzas else f


func prix_stand() -> float:
	return maxf(modele.prix_local(Equilibrage.SALON_PRIX_MIN), roundf(modele.revenu_par_seconde() * Equilibrage.SALON_PRIX_S))


## "ok", "deja", "recharge" ou "argent".
func acheter_stand() -> String:
	if salon_restant > 0.0:
		return "deja"
	if salon_recharge > 0.0:
		return "recharge"
	if not modele.portefeuille.depenser(prix_stand()):
		return "argent"
	salon_restant = Equilibrage.SALON_DUREE_S
	evenement.emit("salon", {"etat": "debut"})
	return "ok"


# ----- Inspecteur -----

func inspection_en_cours() -> bool:
	return inspection_restant > 0.0


## L'école serait-elle jugée conforme maintenant ?
func conforme() -> bool:
	return modele.satisfaction >= Equilibrage.INSPECTION_SATISFACTION_MIN and modele.pannes.is_empty() and modele.dechets.is_empty()


## Force la visite (débogage, tests) ; "ok" ou "deja".
func lancer_inspection() -> String:
	if inspection_restant > 0.0:
		return "deja"
	inspection_restant = Equilibrage.INSPECTION_DUREE_S
	inspection_attente = Equilibrage.INSPECTION_INTERVALLE_S
	evenement.emit("inspection", {"etat": "arrivee"})
	return "ok"


# ----- Temps -----

func avancer(delta: float) -> void:
	po_recharge = maxf(po_recharge - delta, 0.0)
	salon_recharge = maxf(salon_recharge - delta, 0.0)
	if po_restant > 0.0:
		po_restant -= delta
		if po_restant <= 0.0:
			_finir_portes_ouvertes()
	if salon_restant > 0.0:
		salon_restant -= delta
		if salon_restant <= 0.0:
			salon_restant = 0.0
			salon_recharge = Equilibrage.SALON_RECHARGE_S
			evenement.emit("salon", {"etat": "fin"})
	if inspection_restant > 0.0:
		inspection_restant -= delta
		if inspection_restant <= 0.0:
			_juger()
	elif modele.nb_eleves() >= Equilibrage.INSPECTION_ELEVES_MIN:
		inspection_attente -= delta
		if inspection_attente <= 0.0:
			lancer_inspection()


func _finir_portes_ouvertes() -> void:
	po_restant = 0.0
	po_recharge = Equilibrage.PO_RECHARGE_S
	var nb := po_guides.size() * Equilibrage.PO_PROSPECTS_PAR_GUIDE
	po_guides.clear()
	var ajoutes := 0
	for i in nb:
		if modele.file_prospects.size() >= modele.file_max():
			break
		modele.file_prospects.append(Equilibrage.PROSPECT_PATIENCE_S)
		ajoutes += 1
	modele.reputation += Equilibrage.PO_REPUTATION
	evenement.emit("portes_ouvertes", {"etat": "fin", "prospects": ajoutes})


func _juger() -> void:
	inspection_restant = 0.0
	var revenu := modele.revenu_par_seconde()
	if conforme():
		var prime := roundf(revenu * Equilibrage.INSPECTION_PRIME_S)
		modele.portefeuille.ajouter(prime)
		modele.reputation += Equilibrage.INSPECTION_REPUTATION
		evenement.emit("inspection", {"etat": "conforme", "montant": prime})
	else:
		var amende := minf(roundf(revenu * Equilibrage.INSPECTION_AMENDE_S), modele.portefeuille.argent)
		modele.portefeuille.depenser(amende)
		evenement.emit("inspection", {"etat": "amende", "montant": amende})


# ----- Sauvegarde -----

func vers_dictionnaire() -> Dictionary:
	return {"po_recharge": po_recharge, "salon_restant": salon_restant, "salon_recharge": salon_recharge,
		"inspection_attente": inspection_attente}


## Les événements en cours (portes ouvertes, inspection) ne survivent pas à un rechargement : seuls les minuteurs.
func depuis_dictionnaire(d: Dictionary) -> void:
	po_restant = 0.0
	po_guides.clear()
	inspection_restant = 0.0
	po_recharge = clampf(_n(d.get("po_recharge"), 0.0), 0.0, Equilibrage.PO_RECHARGE_S)
	salon_restant = clampf(_n(d.get("salon_restant"), 0.0), 0.0, Equilibrage.SALON_DUREE_S)
	salon_recharge = clampf(_n(d.get("salon_recharge"), 0.0), 0.0, Equilibrage.SALON_RECHARGE_S)
	inspection_attente = clampf(_n(d.get("inspection_attente"), Equilibrage.INSPECTION_INTERVALLE_S), 1.0, Equilibrage.INSPECTION_INTERVALLE_S)


static func _n(v: Variant, defaut: float) -> float:
	if v is int or v is float:
		var f := float(v)
		return f if is_finite(f) else defaut
	return defaut
