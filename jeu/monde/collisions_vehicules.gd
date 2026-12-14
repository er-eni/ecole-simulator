class_name CollisionsVehicules
extends Node
## Les véhicules sont solides et les chocs comptent : ceux des autres ont des collisions, on monte dans leur avion de
## transport (et il nous emporte), un contact doux arrête mon aéronef, un vrai choc fait exploser les deux véhicules.
## Chaque jeu ne détruit que ses propres véhicules : l'autre joueur est prévenu par le serveur (message « choc »).

const CARGO := "air_" + Soute.ID

var monde: MondePartage
## Nom du joueur dans l'avion de transport duquel je me trouve, ou "".
var porteur: String = ""
var _repere_porteur := Transform3D.IDENTITY
## Le véhicule que je conduis, sa dernière position et sa vitesse à l'image précédente.
var _mien: Node3D
var _mien_pos := Vector3.ZERO
var _mien_vitesse := Vector3.ZERO
var _contacts: Dictionary = {}   # clé du véhicule -> vrai : déjà en contact à l'image précédente


func _ready() -> void:
	process_physics_priority = 20   # après la voiture et l'aéronef
	Compte.explosion_recue.connect(_sur_explosion)


func _exit_tree() -> void:
	if Compte.explosion_recue.is_connected(_sur_explosion):
		Compte.explosion_recue.disconnect(_sur_explosion)


## Donne des collisions au décor d'un véhicule d'un autre joueur (coupées tant que _regler_solidite ne les a pas mises).
static func solidifier(noeud: Node3D, v: String) -> Array[StaticBody3D]:
	if v == CARGO:
		Soute.collisions(noeud)   # soute creuse : on y entre par la rampe
	else:
		var c := ChocsVehicules.coque(v)
		Construction.collision_boite(noeud, c[0], c[1])
	var corps: Array[StaticBody3D] = []
	for n: Node in noeud.find_children("*", "StaticBody3D", true, false):
		var b := n as StaticBody3D
		b.collision_layer = 0
		corps.append(b)
	return corps


func _physics_process(delta: float) -> void:
	var mien := _mon_vehicule()
	var noeud: Node3D = mien.get("noeud")
	var vitesse := Vector3.ZERO
	if noeud != null and noeud == _mien:
		var ici := (noeud.global_position - _mien_pos) / maxf(delta, 0.001)
		if noeud.global_position.distance_to(_mien_pos) > DonneesReseau.SAUT_DISTANT_M:
			ici = Vector3.ZERO   # déplacé d'un coup : ce n'est pas une vitesse
		# La voiture est déjà freinée par ce qu'elle heurte : on garde aussi la vitesse de l'image d'avant.
		vitesse = ici if ici.length() > _mien_vitesse.length() else _mien_vitesse
		_mien_vitesse = ici
	else:
		_mien_vitesse = Vector3.ZERO
		_contacts.clear()
	var autres := monde.vehicules_distants()
	_regler_solidite(autres, mien)
	if noeud != null and noeud == _mien:
		_chercher_chocs(mien, autres + _mes_gares(noeud), vitesse, delta)
	_mien = noeud
	if noeud != null:
		_mien_pos = noeud.global_position


## {noeud, v} du véhicule que je conduis ou pilote, ou {}.
func _mon_vehicule() -> Dictionary:
	var avion := Aeronef.actif
	if avion != null:
		return {"noeud": avion, "v": "air_" + avion.id} if avion.pilote else {}
	var voiture := monde.voiture_conduite()
	return {"noeud": voiture, "v": voiture.id} if voiture != null else {}


## Mes propres véhicules à l'arrêt : on peut aussi leur rentrer dedans.
func _mes_gares(mien: Node3D) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var flotte := get_tree().get_first_node_in_group("flotte") as Flotte
	if flotte == null:
		return liste
	for e: Dictionary in flotte.garees():
		var noeud := flotte.noeud(str(e["v"]).trim_prefix("air_"))
		if noeud != null and noeud != mien:
			liste.append({"cle": "moi/" + str(e["v"]), "nom": "", "v": e["v"], "noeud": noeud, "protege": false, "vitesse": Vector3.ZERO})
	return liste


## Les véhicules des autres sont solides, sauf ceux d'un joueur protégé, et jamais s'ils apparaissent sur moi.
func _regler_solidite(autres: Array[Dictionary], mien: Dictionary) -> void:
	var moi: Array = []
	if not mien.is_empty():
		moi = ChocsVehicules.boites(str(mien["v"]), (mien["noeud"] as Node3D).global_transform)
	elif monde.joueur != null and is_instance_valid(monde.joueur):
		moi = [ChocsVehicules.boite(Transform3D(Basis.IDENTITY, monde.joueur.global_position), Vector3(0.7, 1.7, 0.7), Vector3(0, 0.95, 0))]
	for e: Dictionary in autres:
		var corps: Array = e["corps"]
		if corps.is_empty():
			continue
		var solide := not bool(e["protege"])
		if solide and (corps[0] as StaticBody3D).collision_layer == 0 and str(e["v"]) != CARGO and not moi.is_empty():
			solide = not ChocsVehicules.touche(moi, ChocsVehicules.boites(str(e["v"]), (e["noeud"] as Node3D).global_transform))
		for b: StaticBody3D in corps:
			b.collision_layer = Construction.COUCHE_MONDE if solide else 0


func _chercher_chocs(mien: Dictionary, autres: Array[Dictionary], vitesse: Vector3, delta: float) -> void:
	var noeud: Node3D = mien["noeud"]
	var boites := ChocsVehicules.boites(str(mien["v"]), noeud.global_transform)
	for e: Dictionary in autres:
		var cle: String = e["cle"]
		var lui: Node3D = e["noeud"]
		if bool(e["protege"]) or not ChocsVehicules.touche(boites, ChocsVehicules.boites(str(e["v"]), lui.global_transform), 0.3):
			_contacts.erase(cle)
			continue
		var nouveau := not _contacts.has(cle)
		_contacts[cle] = true
		if nouveau and Compte.protege_reste() <= 0.0 and ChocsVehicules.explose(vitesse, e["vitesse"] as Vector3):
			_percuter(mien, e, (noeud.global_position + lui.global_position) * 0.5 + Vector3(0, 1.5, 0))
			return
		if noeud is Aeronef:   # la voiture, elle, bute toute seule sur les collisions
			var recul := _mien_pos - noeud.global_position
			if not nouveau:   # déjà l'un dans l'autre : on s'écarte
				recul = (noeud.global_position - lui.global_position).normalized() * 4.0 * delta
			(noeud as Aeronef).repousser(recul)
			_mien_vitesse = Vector3.ZERO


## Choc violent : l'explosion, l'autre joueur est prévenu, et mes véhicules en cause sont détruits.
func _percuter(mien: Dictionary, autre: Dictionary, point: Vector3) -> void:
	_boum(point)
	var nom: String = autre["nom"]
	Compte.signaler_choc(nom, str(autre["v"]), point)   # avant de détruire : le serveur me voit encore au volant
	if nom == "":
		detruire(str(autre["v"]))
	detruire(str(mien["v"]))
	_mien = null
	_contacts.clear()


func _boum(point: Vector3) -> void:
	var effet := Explosion.creer(monde, point, 6.0)
	OutilsEvenements.feu(effet, Vector3.ZERO, 2.0)


## Détruit l'un de mes véhicules (conduit ou à l'arrêt). Il revient par le menu des véhicules.
func detruire(v: String) -> void:
	var flotte := get_tree().get_first_node_in_group("flotte") as Flotte
	if flotte == null:
		return
	if v.begins_with("air_"):
		var avion := flotte.noeud(v.substr(4)) as Aeronef
		if avion == null:
			return
		if avion.pilote:
			avion.ecraser()
		else:
			avion.detruit.emit()
		return
	var voiture := monde.voiture_conduite()
	var au_volant := voiture != null and voiture.id == v
	flotte.detruire_voiture(v)
	if au_volant:
		monde.chute_violente()


## Deux véhicules viennent d'exploser quelque part : je le vois, et si c'est le mien qui a été percuté, il disparaît.
func _sur_explosion(e: Dictionary) -> void:
	if str(e["de"]) != Compte.nom:
		_boum(MondeJeu.vers_local(Vector3(float(e["x"]), float(e["y"]), float(e["z"]))))
	if str(e["a"]) == Compte.nom:
		detruire(str(e["v"]))


# ----- Passager dans l'avion de transport d'un autre -----

func _process(_delta: float) -> void:
	_emporter()


## Dans sa soute, l'avion m'emporte ; si j'en sors en vol, je garde son élan (parachute conseillé).
func _emporter() -> void:
	var joueur := monde.joueur
	if joueur == null or not is_instance_valid(joueur) or Aeronef.actif != null or monde.voiture_conduite() != null:
		porteur = ""
		return
	if porteur == "":
		for e: Dictionary in monde.cargos():
			var repere := (e["noeud"] as Node3D).global_transform
			if Soute.dedans(repere.affine_inverse() * joueur.global_position):
				porteur = e["nom"]
				_repere_porteur = repere
				return
		return
	var cargo := monde.cargo_de(porteur)
	if cargo.is_empty():
		porteur = ""   # l'avion a disparu : me voilà en l'air
		return
	var repere := (cargo["noeud"] as Node3D).global_transform
	var rel := _repere_porteur.affine_inverse() * joueur.global_position
	if repere.origin.distance_to(_repere_porteur.origin) > DonneesReseau.SAUT_DISTANT_M:
		porteur = ""   # rappelé ailleurs par son propriétaire : je reste où je suis
		return
	if Soute.dedans(rel):
		var virage := repere.basis.get_euler(EULER_ORDER_YXZ).y - _repere_porteur.basis.get_euler(EULER_ORDER_YXZ).y
		joueur.global_position = repere * rel
		joueur.rotation.y += virage
		_repere_porteur = repere
		return
	var elan: Vector3 = cargo["vitesse"]
	if elan.length() > 2.0:
		joueur.velocity = elan * 0.6
	porteur = ""


## Ma place dans la soute, pour que les autres me voient dedans : [propriétaire, x, y, z] dans le repère de l'avion, ou [].
func place_a_bord() -> Array:
	if porteur == "" or monde.joueur == null:
		return []
	var rel := _repere_porteur.affine_inverse() * monde.joueur.global_position
	return [porteur, rel.x, rel.y, rel.z]
