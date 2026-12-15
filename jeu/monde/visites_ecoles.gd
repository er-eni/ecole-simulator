class_name VisitesEcoles
extends Node
## Les écoles des autres, en vrai : à l'approche (à pied), on demande au serveur l'état de l'école et on la construit
## à sa place, à la place de la façade fermée. Une seule à la fois ; elle redevient une façade quand on s'éloigne.

const DEMANDE_M := 100.0
const CONSTRUCTION_M := 72.0
const LIBERATION_M := 88.0
## Au-delà, on redemande l'état (le propriétaire a pu avancer).
const VALIDITE_S := 90.0

var monde: MondePartage
## parcelle -> {"v": visite, "t": instant (s)}
var _cache: Dictionary = {}
var _demandes: Dictionary = {}
var _parcelle: int = -1
var _ecole: EcoleVisitee
var _minuteur: float = 0.0


func _ready() -> void:
	Compte.visite_recue.connect(recevoir)


func _exit_tree() -> void:
	if Compte.visite_recue.is_connected(recevoir):
		Compte.visite_recue.disconnect(recevoir)


## La parcelle dont l'école est construite en entier, ou -1.
func parcelle_chargee() -> int:
	return _parcelle if is_instance_valid(_ecole) else -1


func recevoir(v: Dictionary) -> void:
	var p := int(v.get("p", -1))
	_demandes.erase(p)
	_cache[p] = {"v": v, "t": _maintenant()}


func _process(delta: float) -> void:
	_minuteur -= delta
	if _minuteur > 0.0:
		return
	_minuteur = 0.4
	verifier()


func verifier() -> void:
	if monde == null or monde.joueur == null:
		return
	var ici := monde.joueur.global_position
	if parcelle_chargee() >= 0 and ici.distance_to(monde.noeud_parcelle(_parcelle).global_position) > LIBERATION_M:
		liberer()
	# En voiture ou en avion, on ne construit rien : on ne ferait que passer, et un à-coup gâcherait le vol.
	if Voiture.en_cours() != null or Aeronef.actif != null or monde.joueur.velocity.length() > Equilibrage.VISITE_VITESSE_MAX:
		return
	var proche := monde.parcelle_occupee_proche(ici, DEMANDE_M)
	if proche < 0:
		return
	_demander(proche)
	# Tant que je suis dans une école, on ne la remplace pas.
	if proche != parcelle_chargee() and _cache.has(proche) \
			and ici.distance_to(monde.noeud_parcelle(proche).global_position) < CONSTRUCTION_M:
		construire(proche, (_cache[proche] as Dictionary)["v"])


func construire(parcelle: int, visite: Dictionary) -> EcoleVisitee:
	liberer()
	var racine := monde.noeud_parcelle(parcelle)
	if racine == null:
		return null
	_parcelle = parcelle
	_ecole = EcoleVisitee.new()
	_ecole.preparer(visite)
	# La façade fermée reste affichée jusqu'à ce que l'école soit entièrement construite (voir EcoleVisitee).
	_ecole.prete.connect(func() -> void: ParcelleDistante.montrer_silhouette(racine, false))
	racine.add_child(_ecole)
	var definition := DonneesEcoles.definition(_ecole.modele.id)
	var facade := PlanNantes.recul((definition["salles"] as Array).size()) + PlanNantes.PROFONDEUR_ACCUEIL
	Effets.nombre_flottant(monde, racine.to_global(Vector3(0, 4.0, facade + 1.0)), Textes.t("visite.titre",
		{"nom": str(visite.get("nom", "")), "eleves": _ecole.modele.nb_eleves()}), Palette.ACCENT, 56)
	return _ecole


## Retour à la façade fermée.
func liberer() -> void:
	if _parcelle < 0:
		return
	var racine := monde.noeud_parcelle(_parcelle)
	if is_instance_valid(_ecole):
		_ecole.queue_free()
	_ecole = null
	_parcelle = -1
	if racine != null:
		ParcelleDistante.montrer_silhouette(racine, true)
	# Le propriétaire a pu changer d'école pendant ma visite.
	monde.actualiser_parcelles()


func _demander(parcelle: int) -> void:
	var c: Variant = _cache.get(parcelle)
	if c != null and _maintenant() - float((c as Dictionary)["t"]) < VALIDITE_S:
		return
	if _demandes.has(parcelle) and _maintenant() - float(_demandes[parcelle]) < 5.0:
		return
	_demandes[parcelle] = _maintenant()
	Compte.demander_visite(parcelle)


static func _maintenant() -> float:
	return Time.get_ticks_msec() / 1000.0
