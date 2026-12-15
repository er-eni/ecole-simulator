class_name CourseCiel
extends Node3D
## La course aérienne de l'aéroport : sept portes lumineuses autour de la piste (voir CourseAerienne). Elles ne sont
## visibles que quand on est aux commandes d'un aéronef. Le meilleur tour part au serveur (circuit « ciel »), qui tient le
## classement de tous les joueurs ; hors ligne, on a seulement son chrono.

const REPOS_S := 4.0

var course := CourseAerienne.new()
var meilleur: float = 0.0

var _tableau: Label3D
var _anneaux: Array[MeshInstance3D] = []
var _prec: Vector3 = Vector3.ZERO
var _avait: bool = false
var _repos: float = 0.0
var _mat_prochaine: StandardMaterial3D
var _mat_autres: StandardMaterial3D


static func construire(a: AeroportVille) -> CourseCiel:
	var c := CourseCiel.new()
	c.name = "CourseCiel"
	a.add_child(c)
	return c


func _ready() -> void:
	_mat_prochaine = _materiau(Color(0.2, 1.0, 0.45, 0.85))
	_mat_autres = _materiau(Color(0.3, 0.6, 1.0, 0.45))
	for i in CourseAerienne.PORTES.size():
		var r := Equilibrage.COURSE_CIEL_RAYON_M
		var tore := TorusMesh.new()
		tore.inner_radius = r - 1.4
		tore.outer_radius = r
		tore.rings = 24
		tore.ring_segments = 6
		var anneau := MeshInstance3D.new()
		anneau.mesh = tore
		anneau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anneau.position = CourseAerienne.PORTES[i]
		# L'axe du tore (y) suit la normale de la porte : on la traverse par le milieu.
		var n := CourseAerienne.normale(i)
		anneau.basis = Basis(Quaternion(Vector3.UP, n))
		anneau.visible = false
		add_child(anneau)
		var numero := Label3D.new()
		numero.text = Textes.t("ciel.porte_depart") if i == 0 else str(i + 1)
		numero.font = StyleJeu.police_noire
		numero.font_size = 64
		numero.pixel_size = 0.03
		numero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		numero.modulate = Color.WHITE
		numero.outline_size = 14
		numero.position = Vector3(0, r + 4.0, 0)
		anneau.add_child(numero)
		_anneaux.append(anneau)
	# Le panneau à côté de la piste
	var p := Node3D.new()
	p.position = Vector3(DonneesAeroport.PISTE_X + DonneesAeroport.PISTE_LARGEUR * 0.5 + 12.0, 0.0, 150.0)
	add_child(p)
	Construction.cylindre(p, 0.1, 5.0, Vector3(0, 2.5, -4.0), Palette.METAL)
	Construction.cylindre(p, 0.1, 5.0, Vector3(0, 2.5, 4.0), Palette.METAL)
	Construction.boite(p, Vector3(0.2, 2.4, 9.0), Vector3(0, 5.0, 0), Color(0.1, 0.25, 0.5))
	var t := Label3D.new()
	t.text = Textes.t("ciel.panneau").replace(" · ", "\n")
	t.font = StyleJeu.police_noire
	t.font_size = 52
	t.pixel_size = 0.014
	t.modulate = Palette.ACCENT
	t.outline_size = 0
	t.position = Vector3(-0.14, 5.0, 0)
	t.rotation.y = -PI * 0.5
	p.add_child(t)
	# Le classement de tous les joueurs (le serveur tient les quatre meilleurs temps)
	_tableau = Label3D.new()
	_tableau.font = StyleJeu.police_noire
	_tableau.font_size = 40
	_tableau.pixel_size = 0.011
	_tableau.modulate = Color.WHITE
	_tableau.outline_size = 0
	_tableau.position = Vector3(-0.14, 2.9, 0)
	_tableau.rotation.y = -PI * 0.5
	p.add_child(_tableau)
	Compte.records_changes.connect(func(_c: String) -> void: _actualiser_tableau())
	_actualiser_tableau()
	_regler_materiaux()


func _actualiser_tableau() -> void:
	_tableau.text = TableauRecords.texte("ciel")


func _materiau(couleur: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _regler_materiaux() -> void:
	for i in _anneaux.size():
		_anneaux[i].material_override = _mat_prochaine if i == course.suivante else _mat_autres


func _physics_process(delta: float) -> void:
	var a := Aeronef.actif
	var voir := a != null
	if _anneaux[0].visible != voir:
		for anneau in _anneaux:
			anneau.visible = voir
	if a == null:
		_avait = false
		if course.etat == CourseAerienne.Etat.EN_COURS:
			course.abandonner()
		if course.etat != CourseAerienne.Etat.ATTENTE:
			course.demarrer()
			_regler_materiaux()
		Aeronef.indices.erase("course")
		return
	var ici := a.global_position
	if course.etat == CourseAerienne.Etat.TERMINEE or course.etat == CourseAerienne.Etat.ABANDON:
		_repos -= delta
		if _repos <= 0.0:
			course.demarrer()
			_regler_materiaux()
	var traversee := false
	if _avait:
		var centre := to_global(CourseAerienne.PORTES[course.suivante])
		var normale := (global_basis * CourseAerienne.normale(course.suivante)).normalized()
		traversee = CourseAerienne.traverse(_prec, ici, centre, normale)
	_prec = ici
	_avait = true
	var avant := course.etat
	var changement := course.avancer(delta, traversee)
	# Se poser abandonne le tour.
	if course.etat == CourseAerienne.Etat.EN_COURS and a.au_sol and absf(a.vitesse) < 3.0:
		course.abandonner()
		changement = course.etat
	if changement >= 0 or traversee:
		_regler_materiaux()
	if changement == CourseAerienne.Etat.EN_COURS and avant != CourseAerienne.Etat.EN_COURS:
		_dire(a, Textes.t("ciel.depart"), Palette.ACCENT)
	elif changement == CourseAerienne.Etat.TERMINEE:
		_terminer(a)
	elif changement == CourseAerienne.Etat.ABANDON:
		_repos = REPOS_S
		_dire(a, Textes.t("ciel.abandon"), Palette.DANGER)
	match course.etat:
		CourseAerienne.Etat.EN_COURS:
			Aeronef.indices["course"] = Textes.t("ciel.indice", {"n": mini(course.franchies + 1, CourseAerienne.PORTES.size()),
				"total": CourseAerienne.PORTES.size(), "temps": "%.1f" % course.temps})
		CourseAerienne.Etat.ATTENTE:
			Aeronef.indices["course"] = Textes.t("ciel.attente")
		_:
			Aeronef.indices.erase("course")


func _terminer(a: Aeronef) -> void:
	_repos = REPOS_S
	var t := course.temps
	_dire(a, Textes.t("ciel.fin", {"temps": "%.1f" % t}), Palette.ARGENT)
	if meilleur <= 0.0 or t < meilleur:
		meilleur = t
	if Compte.etat == Compte.Etat.CONNECTE and Reseau.etat == Reseau.Etat.CONNECTE:
		Reseau.envoyer(Protocole.message_record("ciel", t))


func _dire(a: Aeronef, texte: String, couleur: Color) -> void:
	Effets.nombre_flottant(a.get_parent(), a.global_position + Vector3(0, 6.0, 0), texte, couleur, 64)
