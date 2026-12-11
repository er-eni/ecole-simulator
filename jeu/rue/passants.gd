class_name Passants
extends Node3D
## Des passants (étrangers à l'école) marchent sur les trottoirs et traversent la route.
## La voiture du joueur peut les renverser : le corps et la flaque disparaissent plus tard.

## Les deux trottoirs (en ligne, le second est le trottoir intérieur de la route circulaire).
static var TROTTOIRS_Z: Array[float] = [10.9, 23.2]
## Bout du trottoir de part et d'autre de l'école (en ligne, la route est un cercle : on reste près de l'école).
const BOUT_X_SOLO := 50.0
const BOUT_X_LIGNE := 24.0
static var BOUT_X: float = BOUT_X_SOLO

## En ligne, les passants sont les mêmes pour tous les joueurs : ils marchent autour de la route circulaire selon
## l'heure du serveur (voir ParcoursPnj), et le serveur retient ceux qui sont à terre. En solo (et dans les tests),
## ils se promènent au hasard devant l'école.
var _partage: bool = false
var _ids: Dictionary = {}          # Personnage -> numéro du passant partagé
var _par_numero: Array = []        # numéro -> Personnage (null s'il est à terre)

## Renseigné par l'école : donne la voiture conduite.
var route: RouteEcole
var vivants: Array[Personnage] = []
## {"corps": Personnage, "sang": Node3D, "reste": float}
var victimes: Array[Dictionary] = []


func _ready() -> void:
	BOUT_X = BOUT_X_LIGNE if MondeJeu.en_ligne else BOUT_X_SOLO
	TROTTOIRS_Z.assign([10.9, 18.4] if MondeJeu.en_ligne else [10.9, 23.2])
	_partage = MondeJeu.en_ligne
	if _partage:
		_par_numero.resize(DonneesReseau.PNJ_NOMBRE)
		for numero in DonneesReseau.PNJ_NOMBRE:
			_creer_partage(numero)
		Compte.pnj_mort.connect(_sur_mort_serveur)
		# Ceux qui étaient déjà à terre quand je suis arrivé.
		for numero: int in Compte.pnj_morts.keys():
			_sur_mort_serveur(numero, float(Compte.pnj_morts[numero]), "")
		return
	for i in Equilibrage.PASSANTS_NOMBRE:
		_nouveau(randf_range(-BOUT_X, BOUT_X))


func _exit_tree() -> void:
	if _partage and Compte.pnj_mort.is_connected(_sur_mort_serveur):
		Compte.pnj_mort.disconnect(_sur_mort_serveur)


## Un passant partagé : toujours le même modèle et le même parcours chez tous les joueurs.
func _creer_partage(numero: int) -> Personnage:
	var p := Personnage.creer(self, Vector3.ZERO, ParcoursPnj.modele(numero))
	p.animation_repos = "walk"
	vivants.append(p)
	_ids[p] = numero
	_par_numero[numero] = p
	_placer(p, numero, Compte.heure_serveur_s())
	return p


## Place le passant sur son parcours à l'heure « t » du serveur, tourné dans le sens de la marche.
func _placer(p: Personnage, numero: int, t: float) -> void:
	var ici := MondeJeu.vers_local(ParcoursPnj.position(numero, t))
	var plus_tard := MondeJeu.vers_local(ParcoursPnj.position(numero, t + 0.25))
	p.global_position = Vector3(ici.x, 0.0, ici.z)
	p.rotation.y = atan2(plus_tard.x - ici.x, plus_tard.z - ici.z)


func _process(_delta: float) -> void:
	if not _partage:
		return
	var t := Compte.heure_serveur_s()
	for numero in _par_numero.size():
		var p: Personnage = _par_numero[numero]
		if p != null:
			_placer(p, numero, t)


## Le serveur annonce un passant renversé (par un autre joueur, ou par moi : déjà fait, rien à refaire).
func _sur_mort_serveur(numero: int, ts: float, _par: String) -> void:
	if numero < 0 or numero >= _par_numero.size() or _par_numero[numero] == null:
		return
	var reste := Equilibrage.ECRASE_DUREE_S - (Compte.heure_serveur_s() - ts / 1000.0)
	if reste <= 0.0:
		return
	renverser(_par_numero[numero] as Personnage, false, minf(reste, Equilibrage.ECRASE_DUREE_S))


func _nouveau(x: float) -> Personnage:
	var z: float = TROTTOIRS_Z[randi() % 2]
	var p := Personnage.creer(self, Vector3(x, 0, z + randf_range(-0.4, 0.4)))
	vivants.append(p)
	p.arrive.connect(_nouveau_trajet.bind(p))
	_nouveau_trajet.call_deferred(p)
	return p


## Longe le trottoir, et traverse une fois sur deux.
func _nouveau_trajet(p: Personnage) -> void:
	if not is_instance_valid(p) or not vivants.has(p):
		return
	var depart := p.global_position
	var x := clampf(depart.x + randf_range(-18.0, 18.0), -BOUT_X, BOUT_X)
	var points: Array[Vector3] = []
	if randf() < 0.5:
		var autre: float = TROTTOIRS_Z[1] if depart.z < PlanNantes.ROUTE_Z else TROTTOIRS_Z[0]
		var traverse := clampf(depart.x + randf_range(-6.0, 6.0), -BOUT_X, BOUT_X)
		points = [Vector3(traverse, 0, depart.z), Vector3(traverse, 0, autre), Vector3(x, 0, autre)]
	else:
		points = [Vector3(x, 0, depart.z)]
	p.aller(points, Equilibrage.PNJ_VITESSE_MARCHE * randf_range(0.6, 1.0))


func _physics_process(delta: float) -> void:
	_avancer_victimes(delta)
	var voiture: Voiture = route.voiture if route != null else null
	if voiture == null or not voiture.en_conduite or absf(voiture.vitesse) < Equilibrage.ECRASE_VITESSE_MIN:
		return
	for p: Personnage in vivants.duplicate():
		if Choc.touche(voiture.global_position, voiture.global_transform.basis.z, p.global_position):
			renverser(p)


## « par_moi » : c'est moi qui l'ai renversé (voiture ou balle) ; en ligne, je le signale au serveur, qui le dit à tous.
## « reste » : combien de temps le corps reste (moins si le passant est tombé il y a un moment).
func renverser(p: Personnage, par_moi: bool = true, reste: float = Equilibrage.ECRASE_DUREE_S) -> void:
	if not vivants.has(p):
		return
	var numero: int = int(_ids.get(p, -1))
	if _partage and numero >= 0:
		_ids.erase(p)
		_par_numero[numero] = null
		if par_moi:
			Compte.envoyer_pnj_ecrase(numero)
	vivants.erase(p)
	p.arreter()
	p.masquer_bulle()
	p.global_position.y = 0.05
	p.animation_repos = "die"
	p.set_process(false)
	p.animation_automatique()
	if p.animations != null and p.animations.has_animation("die"):
		p.animations.play("die")
	else:
		p.rotation.x = -PI * 0.5
	victimes.append({"corps": p, "sang": _flaque(p.global_position), "reste": reste, "numero": numero})
	if par_moi:
		EtatJeu.incrementer_stat("passants_renverses")


func _flaque(point: Vector3) -> Node3D:
	var flaque := Node3D.new()
	flaque.position = Vector3(point.x, 0.0, point.z)
	add_child(flaque)
	var rouge := Color(0.55, 0.0, 0.02)
	for tache: Array in [[0.95, 0.0, 0.0], [0.5, 0.75, 0.35], [0.4, -0.65, -0.55], [0.24, 0.2, -1.1]]:
		var disque := Construction.cylindre(flaque, tache[0], 0.006, Vector3(tache[1], 0.026 + tache[0] * 0.004, tache[2]), rouge)
		disque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flaque.scale = Vector3(0.2, 1.0, 0.2)
	flaque.create_tween().tween_property(flaque, "scale", Vector3.ONE, 1.2)
	return flaque


func _avancer_victimes(delta: float) -> void:
	for v: Dictionary in victimes.duplicate():
		v["reste"] = float(v["reste"]) - delta
		if float(v["reste"]) > 0.0:
			continue
		victimes.erase(v)
		(v["corps"] as Node).queue_free()
		(v["sang"] as Node).queue_free()
		# Quelqu'un d'autre arrive : en ligne, le même passant reprend son parcours ; en solo, par le bout de la rue.
		if _partage and int(v["numero"]) >= 0:
			_creer_partage(int(v["numero"]))
		else:
			_nouveau(-BOUT_X if randf() < 0.5 else BOUT_X)
