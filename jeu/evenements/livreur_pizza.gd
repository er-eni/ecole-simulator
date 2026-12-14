class_name LivreurPizza
extends Node3D
## Un livreur dépose une montagne de pizzas devant la porte de mon école et réclame son dû. Tant que la pile bloque l'entrée,
## les élèves arrivent moins vite. Je paie (il part ravi), ou il finit par s'en aller en emportant les pizzas.

signal termine(paye: bool)

var _van: Node3D
var _livreur: Personnage
var _pile: Node3D
var _zone: Interactif
var _phase: int = 0     # 0 : le van arrive, 1 : il attend, 2 : il repart
var _temps: float = 0.0
var _arrivee: Vector3
var _depart: Vector3
var _fini: bool = false


static func creer(parent: Node3D) -> LivreurPizza:
	var l := LivreurPizza.new()
	parent.add_child(l)
	l._construire()
	return l


func _construire() -> void:
	var devant := BlocusCollectif.point_devant_ecole()
	_arrivee = devant + Vector3(7.0, 0.0, 6.5)
	_depart = _arrivee + Vector3(80.0, 0.0, 0.0)
	_van = Node3D.new()
	add_child(_van)
	var visuel := Node3D.new()
	_van.add_child(visuel)
	Modeles.vehicule(visuel, "delivery", Vector3.ZERO)
	_van.global_position = _depart
	_van.rotation.y = OutilsEvenements.cap_vers(_depart, _arrivee)
	# La pile : 6 colonnes de boîtes, plus ou moins penchées.
	_pile = Node3D.new()
	_pile.position = devant + Vector3(1.5, 0.0, 4.0)
	add_child(_pile)
	var hasard := RandomNumberGenerator.new()
	hasard.randomize()
	for colonne in 6:
		var base := Vector3((colonne % 3) * 0.55 - 0.55, 0.0, (colonne / 3) * 0.55 - 0.3)
		var hauteur := 6 + hasard.randi_range(0, 5)
		for k in hauteur:
			var boite := Construction.boite(_pile, Vector3(0.46, 0.06, 0.46), base + Vector3(hasard.randf_range(-0.04, 0.04), 0.05 + k * 0.065, hasard.randf_range(-0.04, 0.04)),
				Color(0.93, 0.85, 0.7) if k % 2 == 0 else Color(0.85, 0.3, 0.22))
			boite.rotation.y = hasard.randf_range(-0.3, 0.3)
	_pile.visible = false
	var etiquette := Label3D.new()
	etiquette.text = Textes.t("pizza.pile", {"prix": int(Equilibrage.PIZZA_A_PAYER)})
	etiquette.font = StyleJeu.police_noire
	etiquette.font_size = 64
	etiquette.pixel_size = 0.005
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.outline_size = 14
	etiquette.outline_modulate = Color(0.08, 0.06, 0.12)
	etiquette.position = Vector3(0, 3.2, 0)
	_pile.add_child(etiquette)
	_regler_ecole(true)


func _regler_ecole(actif: bool) -> void:
	var modele := EtatJeu.ecole()
	if modele != null and modele.evenements != null:
		modele.evenements.pizzas = actif


func _process(delta: float) -> void:
	_temps += delta
	match _phase:
		0:
			var vers := _arrivee - _van.global_position
			if vers.length() < 0.7:
				_phase = 1
				_temps = 0.0
				_descendre()
			else:
				_van.global_position += vers.normalized() * minf(13.0 * delta, vers.length())
		1:
			if _temps >= Equilibrage.PIZZA_ATTENTE_S:
				_repartir(false)
		2:
			var vers := _depart - _van.global_position
			_van.rotation.y = OutilsEvenements.cap_vers(_van.global_position, _depart)
			_van.global_position += vers.normalized() * 13.0 * delta
			if _temps > 9.0 and not _fini:
				_fini = true
				queue_free()


func _descendre() -> void:
	_pile.visible = true
	Effets.apparition(_pile, 0.5)
	_livreur = Personnage.creer(self, _van.global_position + _van.global_transform.basis.x * -1.8, "character-male-f")
	var poste := _pile.global_position + Vector3(1.6, 0, 0.4)
	_livreur.aller([poste] as Array[Vector3], 3.0)
	_livreur.afficher_bulle(Textes.t("pizza.bulle"), Palette.ACCENT)
	_zone = Construction.zone_interaction(_livreur, Vector3(1.6, 2.0, 1.6), Vector3(0, 1.0, 0),
		Textes.t("pizza.payer", {"prix": int(Equilibrage.PIZZA_A_PAYER)}), 0.0, _livreur)
	_zone.verificateur = func() -> String:
		return "" if EtatJeu.portefeuille.peut_payer(Equilibrage.PIZZA_A_PAYER) else Textes.t("tel.pas_assez")
	_zone.interaction_terminee.connect(func(_j: Node) -> void:
		if _phase == 1 and EtatJeu.portefeuille.depenser(Equilibrage.PIZZA_A_PAYER):
			_repartir(true))


func _repartir(paye: bool) -> void:
	if _phase == 2:
		return
	_phase = 2
	_temps = 0.0
	_regler_ecole(false)
	if is_instance_valid(_zone):
		_zone.actif = false
	if is_instance_valid(_livreur):
		_livreur.afficher_bulle(Textes.t("pizza.merci" if paye else "pizza.colere"), Palette.ARGENT if paye else Palette.DANGER)
		_livreur.aller([_van.global_position] as Array[Vector3], 3.5)
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if is_instance_valid(_livreur):
				_livreur.visible = false)
	if paye:
		Effets.nombre_flottant(self, _pile.global_position + Vector3(0, 2.0, 0), Textes.t("pizza.regale"), Palette.ARGENT, 70)
	_pile.visible = not paye
	termine.emit(paye)
	if not paye:
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			if is_instance_valid(_pile):
				_pile.visible = false)
	Compte.envoyer_contrat_fin("pizza")


func _exit_tree() -> void:
	_regler_ecole(false)
