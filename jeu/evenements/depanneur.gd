class_name Depanneur
extends Node3D
## Une dépanneuse vient chercher ma voiture, qu'elle soit garée ou que je conduise. Elle me coursait : si je la sème pendant tout
## le délai, elle abandonne. Sinon la voiture part en fourrière : je la récupère contre un peu d'argent, ou elle revient seule.

signal termine(saisie: bool)

var joueur: Joueur

var _camion: Node3D
var _cible: Voiture
var _origine: Transform3D
var _temps: float = 0.0
var _phase: int = 0     # 0 : elle arrive, 1 : fourrière, 2 : elle repart (à vide), 3 : finie
var _zone: Interactif
var _attache: Node3D


static func creer(parent: Node3D, p_joueur: Joueur) -> Depanneur:
	var d := Depanneur.new()
	d.joueur = p_joueur
	parent.add_child(d)
	d._construire()
	return d


func _construire() -> void:
	_cible = Voiture.en_cours()
	if _cible == null:
		var voitures := get_tree().get_nodes_in_group("voitures_joueur")
		for v in voitures:
			if is_instance_valid(v) and v is Voiture and (v as Node3D).visible:
				_cible = v as Voiture
				break
	if _cible == null:
		Bandeau.afficher(self, Textes.t("depanneur.titre"), Textes.t("depanneur.pas_de_voiture"), Palette.ACCENT_2)
		_phase = 3
		termine.emit(false)
		Compte.envoyer_contrat_fin("depanneur")
		queue_free()
		return
	_camion = Node3D.new()
	add_child(_camion)
	var visuel := Node3D.new()
	_camion.add_child(visuel)
	Modeles.vehicule(visuel, "truck", Vector3.ZERO)
	OutilsEvenements.peindre(visuel, Color(0.95, 0.75, 0.1))
	var gyro := Construction.boite(visuel, Vector3(0.5, 0.18, 0.3), Vector3(0, 2.15, 0.6), Color(1.0, 0.5, 0.05), 2.5)
	gyro.name = "gyrophare"
	var a := randf() * TAU
	_camion.global_position = Vector3(_cible.global_position.x, 0, _cible.global_position.z) + Vector3(sin(a), 0, cos(a)) * 85.0
	Bandeau.afficher(self, Textes.t("depanneur.titre"), Textes.t("depanneur.en_route"), Palette.ACCENT)


func _process(delta: float) -> void:
	if _phase == 3 or _camion == null:
		return
	_temps += delta
	match _phase:
		0:
			if not is_instance_valid(_cible):
				_phase = 3
				queue_free()
				return
			var vers := _cible.global_position - _camion.global_position
			vers.y = 0.0
			if vers.length() < 5.0 and (not _cible.en_conduite or absf(_cible.vitesse) < 8.0):
				_saisir()
			elif _temps > Equilibrage.DEPANNEUR_ARRIVEE_S + 30.0:
				_abandonner()
			else:
				_camion.rotation.y = lerp_angle(_camion.rotation.y, OutilsEvenements.cap_vers(_camion.global_position, _cible.global_position), 1.0 - exp(-5.0 * delta))
				var vitesse := 6.0 + 14.0 * clampf(vers.length() / 40.0, 0.0, 1.0)
				_camion.global_position += vers.normalized() * minf(vitesse * delta, vers.length())
		1:
			if _temps >= Equilibrage.DEPANNEUR_FOURRIERE_S:
				_rendre(false)
		2:
			var sortie := _camion.global_position + Vector3(sin(_camion.rotation.y), 0, cos(_camion.rotation.y)) * 15.0 * delta
			_camion.global_position = sortie
			if _temps > 8.0:
				_phase = 3
				queue_free()


func _saisir() -> void:
	_phase = 1
	_temps = 0.0
	_origine = _cible.global_transform
	if _cible.en_conduite:
		_cible.arreter_conduite()
	_cible.visible = false
	_cible.process_mode = Node.PROCESS_MODE_DISABLED
	_cible.collision_layer = 0
	_cible.collision_mask = 0
	_cible.zone.actif = false
	# La voiture monte sur le plateau.
	_attache = Node3D.new()
	_camion.add_child(_attache)
	_attache.position = Vector3(0, 1.35, -0.6)
	Voiture.apparence(_attache, _cible.id)
	_attache.scale = Vector3.ONE * 0.8
	_zone = Construction.zone_interaction(_camion, Vector3(3.4, 2.4, 5.0), Vector3(0, 1.2, 0),
		Textes.t("depanneur.recuperer", {"prix": int(Equilibrage.DEPANNEUR_RACHAT)}), 0.0, _camion)
	_zone.verificateur = func() -> String:
		return "" if EtatJeu.portefeuille.peut_payer(Equilibrage.DEPANNEUR_RACHAT) else Textes.t("tel.pas_assez")
	_zone.interaction_terminee.connect(func(_j: Node) -> void:
		if _phase == 1 and EtatJeu.portefeuille.depenser(Equilibrage.DEPANNEUR_RACHAT):
			_rendre(true))
	Bandeau.afficher(self, Textes.t("depanneur.titre"), Textes.t("depanneur.saisie", {"secondes": int(Equilibrage.DEPANNEUR_FOURRIERE_S)}), Palette.DANGER)
	termine.emit(true)


func _rendre(achat: bool) -> void:
	if _phase != 1:
		return
	if is_instance_valid(_cible):
		_cible.global_transform = _origine
		_cible.visible = true
		_cible.process_mode = Node.PROCESS_MODE_INHERIT
		_cible.collision_layer = Construction.COUCHE_MONDE
		_cible.collision_mask = Construction.COUCHE_MONDE
		_cible.zone.actif = true
	if is_instance_valid(_attache):
		_attache.queue_free()
	if is_instance_valid(_zone):
		_zone.actif = false
	Bandeau.afficher(self, Textes.t("depanneur.titre"), Textes.t("depanneur.rendue" if achat else "depanneur.revenue"), Palette.ACCENT_2)
	Compte.envoyer_contrat_fin("depanneur")
	_phase = 2
	_temps = 0.0


func _abandonner() -> void:
	Bandeau.afficher(self, Textes.t("depanneur.titre"), Textes.t("depanneur.abandon"), Palette.ACCENT_2)
	termine.emit(false)
	Compte.envoyer_contrat_fin("depanneur")
	_phase = 2
	_temps = 0.0


func _exit_tree() -> void:
	# Si le dépanneur disparaît (changement de scène) avec la voiture, on la rend.
	if _phase == 1 and is_instance_valid(_cible):
		_cible.visible = true
		_cible.process_mode = Node.PROCESS_MODE_INHERIT
		_cible.collision_layer = Construction.COUCHE_MONDE
		_cible.collision_mask = Construction.COUCHE_MONDE
		_cible.zone.actif = true
