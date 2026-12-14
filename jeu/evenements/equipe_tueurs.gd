class_name EquipeTueurs
extends Node3D
## Un tueur à gages commandé par un autre joueur : deux voitures noires s'arrêtent près de moi, deux hommes en sortent
## de chacune et me tirent dessus. Je peux me défendre (deux tirs chacun) et je ne meurs pas : une balle qui touche
## m'assomme comme une voiture, puis je suis protégé quelques secondes. Ils ne tirent jamais dans l'école.

signal termine(neutralisee: bool)

const MODELES: Array[String] = ["character-male-b", "character-male-d", "character-male-f", "character-male-a"]

## Date (ms) avant laquelle aucun tir ne me touche : réveil laissé tranquille.
static var grace_jusqu_a: int = 0

var joueur: Joueur

var _voitures: Array[Dictionary] = []     # {noeud, arrivee, garee}
# Les tueurs encore debout, et eux seuls : {perso, entree, prochain, voiture}. Un personnage supprimé ne doit jamais
# rester dans une liste : dans la version web, s'en resservir plante le moteur (le jeu reste figé).
var _tireurs: Array[Dictionary] = []
var _temps: float = 0.0
var _depart: bool = false
var _fini: bool = false


static func creer(parent: Node3D, p_joueur: Joueur) -> EquipeTueurs:
	var e := EquipeTueurs.new()
	e.joueur = p_joueur
	parent.add_child(e)
	e._construire()
	return e


func _construire() -> void:
	var centre := joueur.global_position
	var angle := randf() * TAU
	for i in Equilibrage.TUEURS_VOITURES:
		var a := angle + i * 2.3
		var dir := Vector3(sin(a), 0.0, cos(a))
		var noeud := Node3D.new()
		add_child(noeud)
		var visuel := Node3D.new()
		noeud.add_child(visuel)
		Modeles.vehicule(visuel, "suv-luxury" if i == 0 else "sedan-sports", Vector3.ZERO)
		OutilsEvenements.peindre(visuel, Color(0.04, 0.04, 0.06))
		noeud.global_position = Vector3(centre.x, 0.0, centre.z) + dir * 90.0
		var arrivee := Vector3(centre.x, 0.0, centre.z) + dir * 17.0
		noeud.rotation.y = OutilsEvenements.cap_vers(noeud.global_position, arrivee)
		_voitures.append({"noeud": noeud, "arrivee": arrivee, "garee": false})


func _process(delta: float) -> void:
	_temps += delta
	for v in _voitures:
		var noeud := v["noeud"] as Node3D
		if _depart:
			noeud.global_position += Vector3(sin(noeud.rotation.y), 0, cos(noeud.rotation.y)) * 14.0 * delta
			continue
		if v["garee"]:
			continue
		var vers: Vector3 = (v["arrivee"] as Vector3) - noeud.global_position
		if vers.length() < 0.8:
			v["garee"] = true
			_sortir(v)
		else:
			noeud.global_position += vers.normalized() * minf(17.0 * delta, vers.length())
	if _fini:
		return
	if _temps >= Equilibrage.TUEUR_DUREE_S and not _depart:
		_partir()
	if _temps >= Equilibrage.TUEUR_DUREE_S + 6.0:
		_clore(false)
		return
	_tirer(delta)


func _sortir(v: Dictionary) -> void:
	var noeud := v["noeud"] as Node3D
	for j in Equilibrage.TUEURS_PAR_VOITURE:
		var cote := -1.0 if j == 0 else 1.0
		var depart := noeud.global_position + noeud.global_transform.basis.x * cote * 1.6
		var p := Personnage.creer(self, depart, MODELES[(_tireurs.size()) % MODELES.size()])
		Construction.boite(p, Vector3(0.3, 0.07, 0.08), Vector3(0, 1.5, 0.17), Color(0.02, 0.02, 0.03))   # lunettes noires
		Construction.boite(p, Vector3(0.12, 0.12, 0.45), Vector3(0.3, 1.0, 0.3), Color(0.1, 0.1, 0.12))     # arme
		var devant := joueur.global_position + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0))
		var direction := (devant - p.global_position).normalized()
		var position_tir := devant - direction * randf_range(9.0, 14.0)
		position_tir.y = 0.0
		p.aller([position_tir] as Array[Vector3], 3.4)
		p.animation_repos = "holding-both"
		var entree := ActeursTirables.enregistrer(p, 0.5, 0.9, Equilibrage.TUEUR_VIE, _sur_mort.bind(p))
		_tireurs.append({"perso": p, "entree": entree, "prochain": randf_range(0.8, 2.0), "voiture": v})


func _eligible() -> bool:
	if joueur == null or not is_instance_valid(joueur):
		return false
	var pos := joueur.global_position
	if Balistique.dans_l_ecole(pos):
		return false
	return Time.get_ticks_msec() >= grace_jusqu_a


func _tirer(delta: float) -> void:
	for t in _tireurs:
		if not is_instance_valid(t["perso"]):
			continue
		var p := t["perso"] as Personnage
		t["prochain"] = float(t["prochain"]) - delta
		if not p.en_marche():
			p.orienter_vers(joueur.global_position)
		if float(t["prochain"]) > 0.0 or p.en_marche() or _depart:
			continue
		if not _eligible():
			t["prochain"] = 0.5
			continue
		t["prochain"] = Equilibrage.TUEUR_CADENCE_S * randf_range(0.8, 1.3)
		var origine := p.global_position + Vector3(0, 1.1, 0) + p.global_transform.basis.z * 0.5
		var cible := joueur.global_position + Vector3(0, 1.0, 0)
		var touche := randf() < Equilibrage.TUEUR_PRECISION
		if not touche:
			cible += Vector3(randf_range(-1.6, 1.6), randf_range(-0.6, 0.8), randf_range(-1.6, 1.6))
		OutilsEvenements.trait_de_balle(self, origine, cible)
		if touche:
			_toucher()


func _toucher() -> void:
	grace_jusqu_a = Time.get_ticks_msec() + int((DonneesReseau.PVP_ASSOMME_S + Equilibrage.TUEUR_GRACE_S) * 1000.0)
	var monde := get_tree().get_first_node_in_group("monde_partage") as MondePartage
	if monde != null:
		monde.assomme_par_contrat()


func _sur_mort(p: Personnage) -> void:
	for i in range(_tireurs.size() - 1, -1, -1):
		if _tireurs[i]["perso"] == p:
			_tireurs.remove_at(i)
	OutilsEvenements.faire_tomber(p, 4.0)
	if not _tireurs.is_empty():
		return
	# Toute l'équipe est à terre : prime, et les voitures s'en vont.
	EtatJeu.portefeuille.ajouter(Equilibrage.TUEUR_PRIME)
	Effets.nombre_flottant(self, joueur.global_position + Vector3(0, 2.2, 0), "+%d €" % int(Equilibrage.TUEUR_PRIME), Palette.ARGENT, 80)
	_partir()
	_clore(true)


func _partir() -> void:
	_depart = true
	for t in _tireurs:
		ActeursTirables.retirer(t["entree"])
		if is_instance_valid(t["perso"]):
			(t["perso"] as Personnage).queue_free()
	_tireurs.clear()


func _clore(neutralisee: bool) -> void:
	if _fini:
		return
	_fini = true
	termine.emit(neutralisee)
	Compte.envoyer_contrat_fin("tueur")
	get_tree().create_timer(7.0).timeout.connect(queue_free)


func _exit_tree() -> void:
	for t in _tireurs:
		ActeursTirables.retirer(t["entree"])
