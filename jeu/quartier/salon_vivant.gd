class_name SalonVivant
extends Node3D
## Ce qui bouge au salon étudiant : les visiteurs, la flèche au-dessus de la borne, l'état du stand (prix, temps
## restant), les ballons quand il est ouvert, et l'explication à la première entrée du joueur.

const VISITEURS_CALME := 5
const VISITEURS_FOULE := 14

## Écran de la borne (couleur selon l'état).
var ecran: MeshInstance3D

var _quartier: Quartier
var _etat: Label3D
var _fleche: MeshInstance3D
var _ballons: Node3D
var _visiteurs: Array[Dictionary] = []
var _temps: float = 0.0
var _rafraichir: float = 0.0
var _fenetre: ExplicationSalon
var _actif_avant: bool = false


func installer(q: Quartier) -> void:
	_quartier = q
	var borne := SalonEtudiant.BORNE
	_etat = q.texte_3d(self, "", borne + Vector3(0, 2.55, 0), 64, Color.WHITE, PI)
	_etat.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var cone := CylinderMesh.new()
	cone.top_radius = 0.28
	cone.bottom_radius = 0.0
	cone.height = 0.55
	cone.radial_segments = 10
	_fleche = MeshInstance3D.new()
	_fleche.mesh = cone
	_fleche.material_override = Construction.materiau(SalonEtudiant.OR, 0.6, 0.8)
	_fleche.position = borne + Vector3(0, 1.95, 0)
	add_child(_fleche)
	_ballons = Node3D.new()
	add_child(_ballons)
	var teintes: Array[Color] = [SalonEtudiant.ROUGE, SalonEtudiant.OR, Color(0.2, 0.7, 0.45), Color(0.25, 0.55, 0.95)]
	for i in 12:
		var cote := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(cote * (3.2 + (i % 3) * 0.5), 3.0 + (i % 4) * 0.4, 15.5 + (i % 5) * 0.5)
		Construction.sphere(_ballons, 0.32, p, teintes[i % teintes.size()])
		Construction.boite(_ballons, Vector3(0.02, p.y - 0.4, 0.02), Vector3(p.x, (p.y - 0.4) * 0.5, p.z), Color.WHITE)
	_ballons.visible = false
	for i in VISITEURS_FOULE:
		var depart := Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(0.5, 12.0))
		var v := Personnage.creer(self, depart, "", self)
		v.top_level = true   # les trajets sont donnés dans le repère de la scène
		v.visible = i < VISITEURS_CALME
		_visiteurs.append({"p": v, "pause": randf_range(0.0, 3.0), "au_stand": false})
	_actualiser()


func _process(delta: float) -> void:
	_temps += delta
	var joueur := _quartier.ecole.get("joueur") as Joueur if _quartier.ecole != null else null
	if joueur == null:
		return
	var local := to_local(joueur.global_position)
	# Trop loin : rien à animer.
	if absf(local.x) > 70.0 or absf(local.z) > 70.0:
		return
	_fleche.position.y = SalonEtudiant.BORNE.y + 1.95 + sin(_temps * 4.0) * 0.18
	_fleche.rotation.y = _temps * 2.0
	_ballons.position.y = sin(_temps * 1.6) * 0.12
	_rafraichir -= delta
	if _rafraichir <= 0.0:
		_rafraichir = 0.25
		_actualiser()
	_animer_visiteurs(delta)
	if _fenetre == null and not EtatJeu.aides.vues.has("salon_etudiant") and _dedans(local) \
			and joueur.controles_actifs and Voiture.en_cours() == null and not get_tree().paused and not Tablette.ouverte:
		expliquer()


func _dedans(local: Vector3) -> bool:
	return absf(local.x) < SalonEtudiant.LARGEUR * 0.5 and local.z > -1.5 and local.z < SalonEtudiant.PROFONDEUR - 2.0 \
			and local.y < SalonEtudiant.HAUTEUR


## Ouvre l'explication animée (le jeu est mis en pause le temps de la lire).
func expliquer() -> void:
	if _fenetre != null or get_tree().paused:
		return
	_fenetre = ExplicationSalon.new()
	_fenetre.fermee.connect(func() -> void:
		_fenetre = null
		var joueur := _quartier.ecole.get("joueur") as Joueur
		if joueur != null:
			joueur.attendre_relachement = true)
	add_child(_fenetre)


func _actualiser() -> void:
	var ev := EtatJeu.ecole().evenements
	var actif := ev.salon_actif()
	var libre := not actif and ev.salon_recharge <= 0.0
	if actif:
		_etat.text = Textes.t("salon_etudiant.ouvert", {"facteur": roundi(Equilibrage.SALON_FACTEUR), "secondes": ceili(ev.salon_restant)})
		_etat.modulate = Color(0.35, 1.0, 0.55)
	elif libre:
		_etat.text = Textes.t("salon_etudiant.prix", {"prix": FormatNombres.argent(ev.prix_stand())})
		_etat.modulate = SalonEtudiant.OR
	else:
		_etat.text = Textes.t("salon_etudiant.recharge", {"secondes": ceili(ev.salon_recharge)})
		_etat.modulate = Color(0.75, 0.75, 0.8)
	_fleche.visible = libre
	_ballons.visible = actif
	if ecran != null:
		ecran.material_override = Construction.materiau(Color(0.2, 0.9, 0.6) if libre or actif else Color(0.35, 0.35, 0.4), 0.6,
			1.0 if libre or actif else 0.0)
	if actif != _actif_avant:
		_actif_avant = actif
		for i in _visiteurs.size():
			var d := _visiteurs[i]
			(d["p"] as Personnage).visible = actif or i < VISITEURS_CALME
			d["pause"] = randf_range(0.0, 2.0)


## Les visiteurs flânent d'un stand à l'autre ; quand le nôtre est ouvert, ils viennent tous le voir.
func _animer_visiteurs(delta: float) -> void:
	for d: Dictionary in _visiteurs:
		var v: Personnage = d["p"]
		if not v.visible or v.en_marche():
			continue
		d["pause"] = float(d["pause"]) - delta
		if float(d["pause"]) > 0.0:
			continue
		var cible: Vector3
		var regard: Vector3
		if _actif_avant and not bool(d["au_stand"]):
			cible = Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(11.0, 15.2))
			regard = Vector3(0.0, 0.0, 17.0)
			d["au_stand"] = true
		elif _actif_avant:
			cible = Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-0.5, 2.0))
			regard = cible + Vector3(0, 0, -3)
			d["au_stand"] = false
		else:
			var cote := -1.0 if randf() < 0.5 else 1.0
			var z := 2.5 + randi_range(0, 2) * 6.0
			cible = Vector3(cote * randf_range(7.6, 9.0), 0.0, z + randf_range(-1.2, 1.2))
			regard = Vector3(cote * 15.0, 0.0, cible.z)
		d["pause"] = randf_range(1.5, 4.5)
		# On passe par l'allée pour ne pas traverser les tables.
		var ici := to_local(v.global_position)
		var trajet: Array[Vector3] = [to_global(Vector3(clampf(ici.x, -3.0, 3.0), 0.0, ici.z)),
			to_global(Vector3(clampf(cible.x, -3.0, 3.0), 0.0, cible.z)), to_global(cible)]
		v.point_de_regard = to_global(regard)
		v.aller(trajet)
