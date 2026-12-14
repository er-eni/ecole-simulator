class_name BlocusCollectif
extends Node3D
## Un « Collectif de blocage » (fictif) bloque la route devant mon école : poubelles en feu, palettes, drapeaux et banderoles.
## Tant qu'un bloqueur reste debout, les élèves arrivent moins vite. Deux façons d'en finir : appeler la brigade anti-émeute
## depuis le téléphone, ou tirer sur les bloqueurs (un tir chacun).

signal termine(par_brigade: bool)

const NB_BLOQUEURS := 9
const COULEURS_DRAPEAUX: Array[Color] = [Color(0.78, 0.1, 0.12), Color(0.1, 0.45, 0.2), Color(0.12, 0.2, 0.55), Color(0.9, 0.55, 0.1)]
const MOTIFS: Array[String] = ["etoile", "bande", "rond", "croix"]
const BLOQUEURS_MODELES: Array[String] = ["character-male-b", "character-female-c", "character-male-f", "character-female-d", "character-male-a"]

var bloqueurs: Array[Personnage] = []   # ceux encore là : un bloqueur touché en sort (sinon le web plante)
var brigade_en_route: bool = false
var fini: bool = false

var _entrees: Dictionary = {}     # Personnage -> entrée de ActeursTirables
var _base: Vector3
var _temps: float = 0.0
var _prochain_slogan: float = 2.0
var _forces: Array[Node3D] = []
var _agents: Array[Personnage] = []
var _phase_brigade: int = 0       # 0 : pas appelée, 1 : en route, 2 : les agents avancent, 3 : les bloqueurs fuient
var _temps_brigade: float = 0.0


## « parent » : la scène du jeu. Le blocus se pose sur la route circulaire, juste devant mon école.
static func creer(parent: Node3D) -> BlocusCollectif:
	var b := BlocusCollectif.new()
	parent.add_child(b)
	b._construire()
	return b


## Le point de la route circulaire devant mon école (dans ma scène, où ma parcelle est à l'origine).
static func point_devant_ecole() -> Vector3:
	return Vector3(0.0, 0.0, DonneesReseau.RAYON_PARCELLES - DonneesReseau.RAYON_ROUTE)


func _construire() -> void:
	_base = point_devant_ecole()
	position = _base
	var hasard := RandomNumberGenerator.new()
	hasard.randomize()
	# Barricade de palettes et de barrières, en arc le long de la route.
	for i in 7:
		var x := -9.0 + i * 3.0
		var palette := Construction.boite(self, Vector3(2.2, 0.55, 1.1), _sur_arc(x, 0.0), Color(0.62, 0.45, 0.26))
		palette.rotation.y = hasard.randf_range(-0.2, 0.2)
		Construction.boite(self, Vector3(2.2, 0.12, 1.1), _sur_arc(x, 0.0) + Vector3(0, 0.34, 0), Color(0.55, 0.38, 0.2)).rotation.y = palette.rotation.y
	# Poubelles en feu.
	for x: float in [-6.0, 0.5, 6.5]:
		var poubelle := _sur_arc(x, 1.6)
		Construction.cylindre(self, 0.42, 0.95, poubelle + Vector3(0, 0.48, 0), Color(0.18, 0.4, 0.22), 0.5)
		Construction.cylindre(self, 0.5, 0.08, poubelle + Vector3(0, 0.98, 0), Color(0.12, 0.3, 0.16))
		OutilsEvenements.feu(self, poubelle + Vector3(0, 1.0, 0))
	# Drapeaux (inventés : étoile, bande, rond, poing) et banderoles.
	for i in 6:
		var x := -9.5 + i * 3.8
		OutilsEvenements.drapeau(self, _sur_arc(x, -1.6), COULEURS_DRAPEAUX[i % COULEURS_DRAPEAUX.size()],
			MOTIFS[i % MOTIFS.size()], Textes.t("blocus.drapeau_%d" % (i % 4)), hasard.randf_range(-0.3, 0.3))
	OutilsEvenements.banderole(self, _sur_arc(-3.0, -3.2), 5.5, Textes.t("blocus.banderole_0"), Color(0.85, 0.12, 0.14))
	OutilsEvenements.banderole(self, _sur_arc(4.5, -3.2), 4.5, Textes.t("blocus.banderole_1"), Color(0.15, 0.4, 0.75))
	# Les bloqueurs.
	for i in NB_BLOQUEURS:
		var x := -8.8 + i * 2.2
		var p := Personnage.creer(self, _sur_arc(x, 0.9 + hasard.randf_range(-0.2, 0.2)) , BLOQUEURS_MODELES[i % BLOQUEURS_MODELES.size()])
		p.position = _sur_arc(x, 0.9 + hasard.randf_range(-0.2, 0.2))
		p.rotation.y = hasard.randf_range(-0.4, 0.4)
		p.animation_repos = "holding-both" if i % 3 == 0 else "idle"
		p.animation_automatique()
		bloqueurs.append(p)
		_entrees[p] = ActeursTirables.enregistrer(p, 0.5, 0.9, 1, _sur_mort.bind(p))
	# Les arrivées d'élèves ralentissent tant que ça dure.
	_regler_ecole(true)
	_prochain_slogan = 1.5


## Un point de l'arc de route : « x » le long de la route, « avant » vers le centre du monde (+z).
func _sur_arc(x: float, avant: float) -> Vector3:
	return Vector3(x, 0.0, x * x / (2.0 * DonneesReseau.RAYON_ROUTE) + avant)


func _regler_ecole(actif: bool) -> void:
	var modele := EtatJeu.ecole()
	if modele != null and modele.evenements != null:
		modele.evenements.blocus = actif


func restants() -> int:
	var n := 0
	for p in bloqueurs:
		if is_instance_valid(p) and _entrees.has(p):
			n += 1
	return n


func _sur_mort(p: Personnage) -> void:
	_entrees.erase(p)
	bloqueurs.erase(p)
	OutilsEvenements.faire_tomber(p, 4.0)
	Effets.nombre_flottant(self, p.global_position + Vector3(0, 2.0, 0), Textes.t("blocus.touche"), Palette.DANGER, 56)
	if restants() == 0:
		_terminer(false)


func _process(delta: float) -> void:
	if fini:
		for v in _forces:
			var sortie: Vector3 = v.get_meta("arrivee")
			if v.position.distance_to(sortie) > 0.5:
				v.rotation.y = OutilsEvenements.cap_vers(v.position, sortie)
				v.position += (sortie - v.position).normalized() * 15.0 * delta
		return
	_temps += delta
	if _phase_brigade == 0:
		_prochain_slogan -= delta
		if _prochain_slogan <= 0.0 and not bloqueurs.is_empty():
			_prochain_slogan = randf_range(4.0, 7.0)
			var p: Personnage = bloqueurs[randi() % bloqueurs.size()]
			if is_instance_valid(p) and _entrees.has(p):
				p.afficher_bulle(Textes.t("blocus.slogan_%d" % (randi() % 6)), Palette.ACCENT)
				get_tree().create_timer(2.6).timeout.connect(func() -> void:
					if is_instance_valid(p):
						p.masquer_bulle())
		if _temps >= Equilibrage.BLOCUS_DUREE_MAX_S:
			_dispersion()
		return
	_temps_brigade += delta
	_avancer_brigade(delta)


## Appelée depuis le téléphone (déjà payée) : la brigade arrive, les bloqueurs s'enfuient.
func appeler_brigade() -> void:
	if fini or _phase_brigade != 0:
		return
	_phase_brigade = 1
	brigade_en_route = true
	_temps_brigade = 0.0
	for i in 2:
		var cote := -1.0 if i == 0 else 1.0
		var vehicule := Node3D.new()
		add_child(vehicule)
		var visuel := Node3D.new()
		vehicule.add_child(visuel)
		Modeles.vehicule(visuel, "van" if i == 0 else "police", Vector3.ZERO)
		if i == 0:
			OutilsEvenements.peindre(visuel, Color(0.1, 0.16, 0.38))
		vehicule.position = _sur_arc(cote * 75.0, 0.0) + Vector3(0, 0, 4.5)
		vehicule.set_meta("cote", cote)
		vehicule.set_meta("arrivee", _sur_arc(cote * 13.0, 4.5))
		_forces.append(vehicule)


func _avancer_brigade(delta: float) -> void:
	match _phase_brigade:
		1:
			var arrives := 0
			for v in _forces:
				var cible: Vector3 = v.get_meta("arrivee")
				var vers := cible - v.position
				if vers.length() < 0.6:
					arrives += 1
					continue
				v.rotation.y = OutilsEvenements.cap_vers(v.position, cible)
				v.position += vers.normalized() * minf(15.0 * delta, vers.length())
			if arrives == _forces.size():
				_phase_brigade = 2
				_temps_brigade = 0.0
				_deployer_agents()
		2:
			if _temps_brigade > 3.5:
				_phase_brigade = 3
				_temps_brigade = 0.0
				_faire_fuir()
		3:
			if _temps_brigade > 5.0:
				_terminer(true)


func _deployer_agents() -> void:
	for v in _forces:
		var cote: float = v.get_meta("cote")
		for j in 3:
			var a := Personnage.creer(self, v.position + Vector3(-cote * 1.6, 0, -1.0 * j), "character-male-d" if j % 2 == 0 else "character-female-b")
			a.position = v.position + Vector3(-cote * 1.8, 0, -1.2 * j)
			Construction.sphere(a, 0.2, Vector3(0, 1.62, 0), Color(0.07, 0.1, 0.28))   # casque
			Construction.boite(a, Vector3(0.75, 1.15, 0.05), Vector3(0, 0.95, 0.42), Color(0.55, 0.75, 1.0, 1.0), 0.2)   # bouclier
			var cible := _sur_arc(cote * (2.0 + j * 2.2), 3.4)
			a.aller([to_global(cible)] as Array[Vector3], 3.2)
			_agents.append(a)


func _faire_fuir() -> void:
	for i in bloqueurs.size():
		var p := bloqueurs[i]
		if not is_instance_valid(p) or not _entrees.has(p):
			continue
		ActeursTirables.retirer(_entrees[p])
		_entrees.erase(p)
		var cote := -1.0 if p.position.x < 0.0 else 1.0
		p.animation_repos = "sprint"
		p.animation_automatique()
		p.afficher_bulle(Textes.t("blocus.fuite"), Palette.DANGER)
		p.aller([to_global(_sur_arc(cote * 70.0, 6.0 + i))] as Array[Vector3], 5.5)


## Le temps maximal est écoulé : les bloqueurs s'en vont d'eux-mêmes.
func _dispersion() -> void:
	_phase_brigade = 3
	_temps_brigade = 0.0
	_faire_fuir()


func _terminer(par_brigade: bool) -> void:
	if fini:
		return
	fini = true
	for p in bloqueurs:
		if _entrees.has(p):
			ActeursTirables.retirer(_entrees[p])
	_entrees.clear()
	_regler_ecole(false)
	Compte.envoyer_contrat_fin("blocus")
	termine.emit(par_brigade)
	# Les forces de l'ordre repartent, puis tout disparaît.
	for a in _agents:
		if is_instance_valid(a):
			a.aller([to_global(_sur_arc(75.0, 4.5))] as Array[Vector3], 3.5)
	for v in _forces:
		v.set_meta("arrivee", _sur_arc(v.get_meta("cote") * 90.0, 4.5))
	get_tree().create_timer(7.0).timeout.connect(queue_free)


func _exit_tree() -> void:
	for p in _entrees:
		ActeursTirables.retirer(_entrees[p])
	_regler_ecole(false)
