class_name RondPoint
extends Node3D
## Épreuve « passer le rond-point d'Armor » : partir du sud, sortir au nord sans toucher une
## voiture ni quitter la route. La scène est posée très haut au-dessus de l'école.

signal termine(reussi: bool)

const ALTITUDE := 300.0
const DEPART := Vector3(0.0, 0.05, 44.0)
## Ligne d'arrivée sur la route nord.
const ARRIVEE_Z := -40.0
const MODELES_TRAFIC: Array[String] = ["sedan", "van", "hatchback-sports", "suv-luxury", "sedan-sports", "delivery"]

## Faux quand on vient s'entraîner : pas de permis à la clé.
var examen: bool = true
var id_voiture: String = "berline"
var voiture: Voiture
## {"noeud": Node3D, "rayon": float, "angle": float, "vitesse": float, "phase": float}
var trafic: Array[Dictionary] = []

var _fini: bool = false
var _lbl: Label


func _ready() -> void:
	position = Vector3(0.0, ALTITUDE, 0.0)
	_decor()
	_creer_trafic()
	voiture = Voiture.creer(self, id_voiture, global_position + DEPART, PI)
	voiture.vitesse_perso = Equilibrage.RONDPOINT_VITESSE_JOUEUR
	voiture.acceleration = Equilibrage.RONDPOINT_ACCELERATION
	voiture.camera_recul = 11.0
	voiture.camera_hauteur = 8.0
	voiture.descendu.connect(_finir.bind(false, "rondpoint.abandon"))
	voiture.demarrer_conduite()
	var couche := CanvasLayer.new()
	couche.layer = 30
	add_child(couche)
	var cadre := PanelContainer.new()
	cadre.theme = StyleJeu.theme
	cadre.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cadre.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cadre.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cadre.offset_bottom = -30.0
	couche.add_child(cadre)
	_lbl = StyleJeu.label(Textes.t("rondpoint.consigne", {"touche": Parametres.nom_touche("interagir")}), 30,
		Palette.ACCENT, true)
	_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cadre.add_child(_lbl)


func _physics_process(delta: float) -> void:
	for t in trafic:
		var angle := float(t["angle"]) + float(t["vitesse"]) / float(t["rayon"]) * delta
		t["angle"] = angle
		t["phase"] = float(t["phase"]) + Equilibrage.RONDPOINT_ZIGZAG_RYTHME * delta
		_placer(t)
	if _fini or voiture == null:
		return
	var p := voiture.global_position - global_position
	var avant := voiture.global_transform.basis.z
	for t in trafic:
		var autre: Node3D = t["noeud"]
		if Trafic.se_touchent(p, avant, autre.position, Trafic.direction(float(t["angle"]))):
			Effets.eclats(self, voiture.global_position + Vector3(0, 1, 0), Palette.DANGER, 60)
			_finir(false, "rondpoint.choc")
			return
	if not Trafic.sur_la_route(p):
		_finir(false, "rondpoint.hors_route")
	elif p.z < ARRIVEE_Z:
		_finir(true, "rondpoint.reussi")


func _finir(reussi: bool, cle: String) -> void:
	if _fini:
		return
	_fini = true
	_lbl.text = Textes.t(cle + "_libre" if not examen and (cle == "rondpoint.choc" or cle == "rondpoint.reussi") else cle)
	_lbl.add_theme_color_override("font_color", Palette.ARGENT if reussi else Palette.DANGER)
	voiture.en_conduite = false
	voiture.vitesse = 0.0
	voiture.set_physics_process(false)
	get_tree().create_timer(2.2, false).timeout.connect(func() -> void: termine.emit(reussi))


func _placer(t: Dictionary) -> void:
	var noeud: Node3D = t["noeud"]
	var angle := float(t["angle"])
	noeud.position = Trafic.position(Trafic.rayon_zigzag(float(t["rayon"]), float(t["phase"])), angle)
	var d := Trafic.direction(angle)
	noeud.rotation.y = atan2(d.x, d.z)


func _creer_trafic() -> void:
	var i := 0
	for voie: Array in Equilibrage.RONDPOINT_VOIES:
		var nb := int(voie[2])
		var depart := randf() * TAU
		for k in nb:
			var noeud := Node3D.new()
			add_child(noeud)
			Modeles.vehicule(noeud, MODELES_TRAFIC[i % MODELES_TRAFIC.size()], Vector3.ZERO)
			var t := {"noeud": noeud, "rayon": float(voie[0]), "angle": depart + TAU * k / nb, "vitesse": float(voie[1]), "phase": randf() * TAU}
			trafic.append(t)
			_placer(t)
			i += 1


func _decor() -> void:
	var bord := Equilibrage.RONDPOINT_RAYON_BORD
	var ilot := Equilibrage.RONDPOINT_RAYON_ILOT
	var asphalte := Color(0.3, 0.31, 0.35)
	Construction.boite_solide(self, Vector3(120, 0.4, 120), Vector3(0, -0.22, 0), Color(0.45, 0.72, 0.38))
	_disque(bord + 0.8, 0.02, -0.005, asphalte)
	_disque(ilot, 0.06, 0.02, Color(0.52, 0.78, 0.42))
	for sens: float in [-1.0, 1.0]:
		Construction.boite(self, Vector3(Trafic.DEMI_ROUTE * 2.0, 0.03, 30.0), Vector3(0, 0.0, sens * (bord + 14.0)), asphalte)
	# Marquage entre les voies et bordure de l'îlot
	for i in 56:
		var a := TAU * i / 56
		for rayon: float in [21.25, 26.65]:
			var marque := Construction.boite(self, Vector3(1.3, 0.02, 0.18), Trafic.position(rayon, a) + Vector3(0, 0.015, 0), Color.WHITE)
			marque.rotation.y = a
		var bordure := Construction.boite(self, Vector3(1.8, 0.22, 0.4), Trafic.position(ilot - 0.2, a) + Vector3(0, 0.11, 0),
			Color.WHITE if i % 2 == 0 else Palette.DANGER)
		bordure.rotation.y = a
	# Ligne d'arrivée à damier
	for i in 10:
		Construction.boite(self, Vector3(1.0, 0.03, 1.0), Vector3(-4.5 + i, 0.02, ARRIVEE_Z + (0.5 if i % 2 == 0 else -0.5)), Color.WHITE)
	for x: float in [-6.0, 6.0]:
		Construction.cylindre(self, 0.18, 4.4, Vector3(x, 2.2, ARRIVEE_Z), Palette.METAL)
	Construction.boite(self, Vector3(12.4, 1.1, 0.15), Vector3(0, 4.6, ARRIVEE_Z), Palette.FOND_SOMBRE)
	_texte(Textes.t("rondpoint.sortie"), Vector3(0, 4.6, ARRIVEE_Z + 0.1), 130, Palette.ARGENT)
	# Monument au centre
	Construction.cylindre(self, 2.4, 1.0, Vector3(0, 0.5, 0), Color(0.75, 0.74, 0.72))
	Construction.cylindre(self, 0.5, 6.0, Vector3(0, 4.0, 0), Color(0.75, 0.74, 0.72))
	Construction.sphere(self, 1.2, Vector3(0, 7.4, 0), Palette.ACCENT)
	var nom := _texte(Textes.t("rondpoint.nom"), Vector3(0, 9.6, 0), 220, Color.WHITE)
	nom.billboard = BaseMaterial3D.BILLBOARD_ENABLED


## Disque bien rond (les cylindres du décor ont peu de facettes).
func _disque(rayon: float, hauteur: float, y: float, couleur: Color) -> void:
	var maillage := CylinderMesh.new()
	maillage.top_radius = rayon
	maillage.bottom_radius = rayon
	maillage.height = hauteur
	maillage.radial_segments = 96
	maillage.material = Construction.materiau(couleur)
	var mi := MeshInstance3D.new()
	mi.mesh = maillage
	mi.position.y = y
	add_child(mi)


func _texte(texte: String, pos: Vector3, taille: int, couleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texte
	l.font = StyleJeu.police_noire
	l.font_size = taille
	l.outline_size = 24
	l.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
	l.modulate = couleur
	l.pixel_size = 0.008
	l.position = pos
	add_child(l)
	return l
