class_name Circuit
extends Node3D
## La piste d'essai : un petit circuit fermé, posé très haut au-dessus de la ville (comme le
## rond-point). Tours chronométrés à volonté ; descendre de voiture ramène en ville.

signal termine

const ALTITUDE := 600.0
const LARGEUR := 11.0
## Points de passage du tracé (x, z), dans le sens de la course. Garder |x| < 55 : au-delà,
## la voiture croit être au bout de la route.
const CONTROLE: Array[Vector2] = [Vector2(-22, 30), Vector2(2, 30), Vector2(26, 30), Vector2(42, 18),
	Vector2(42, -2), Vector2(31, -12), Vector2(13, -9), Vector2(1, -19), Vector2(-5, -33), Vector2(-24, -36),
	Vector2(-42, -23), Vector2(-45, 0), Vector2(-39, 22)]
const SUBDIVISIONS := 6
## Indice du tracé où se trouve la ligne de départ (au milieu de la ligne droite).
const INDICE_DEPART := SUBDIVISIONS

var id_voiture: String = "kart"
var voiture: Voiture
var trace: Array[Vector3] = []
var chrono: Chrono

var _dernier: float = 0.0
var _temps: Label
var _fleche: Label3D


func _ready() -> void:
	position = Vector3(0.0, ALTITUDE, 0.0)
	trace = tracer()
	chrono = Chrono.new(portes())
	_decor()
	var ligne := trace[INDICE_DEPART]
	voiture = Voiture.creer(self, id_voiture, global_position + ligne + Vector3(-11.0, 0.05, 0), PI * 0.5)
	voiture.camera_recul = 9.0
	voiture.camera_hauteur = 4.6
	voiture.descendu.connect(func() -> void: termine.emit())
	voiture.demarrer_conduite()
	_construire_hud()


## Courbe lisse (Catmull-Rom) fermée passant par les points de contrôle.
static func tracer() -> Array[Vector3]:
	var points: Array[Vector3] = []
	var n := CONTROLE.size()
	for i in n:
		for k in SUBDIVISIONS:
			var p := CONTROLE[i].cubic_interpolate(CONTROLE[(i + 1) % n], CONTROLE[(i + n - 1) % n],
				CONTROLE[(i + 2) % n], float(k) / SUBDIVISIONS)
			points.append(Vector3(p.x, 0.0, p.y))
	return points


## Quatre portes réparties sur le tour ; la première est la ligne de départ et d'arrivée.
static func portes() -> Array[Vector3]:
	var t := tracer()
	var resultat: Array[Vector3] = []
	for i in 4:
		resultat.append(t[(INDICE_DEPART + i * t.size() / 4) % t.size()])
	return resultat


func _cote(i: int) -> Vector3:
	var n := trace.size()
	var d := (trace[(i + 1) % n] - trace[(i + n - 1) % n]).normalized()
	return Vector3(-d.z, 0.0, d.x)


func _decor() -> void:
	Construction.boite_solide(self, Vector3(124, 0.4, 110), Vector3(0, -0.22, -2), Color(0.45, 0.72, 0.38))
	_chaussee()
	var n := trace.size()
	for sens: float in [-1.0, 1.0]:
		for i in n:
			var a := trace[i] + _cote(i) * sens * (LARGEUR * 0.5 + 0.25)
			var b := trace[(i + 1) % n] + _cote((i + 1) % n) * sens * (LARGEUR * 0.5 + 0.25)
			var muret := Node3D.new()
			muret.position = (a + b) * 0.5
			muret.rotation.y = atan2(b.x - a.x, b.z - a.z)
			add_child(muret)
			var longueur := a.distance_to(b) + 0.15
			Construction.boite(muret, Vector3(0.45, 0.8, longueur), Vector3(0, 0.4, 0), Color.WHITE if i % 2 == 0 else Palette.DANGER)
			Construction.collision_boite(muret, Vector3(0.45, 2.0, longueur), Vector3(0, 1.0, 0))
	# Ligne de départ à damier et portique
	var ligne := trace[INDICE_DEPART]
	for i in 11:
		for k in 2:
			Construction.boite(self, Vector3(0.8, 0.04, 1.0), ligne + Vector3(-0.4 + k * 0.8, 0.03, -5.0 + i),
				Color.WHITE if (i + k) % 2 == 0 else Color(0.1, 0.1, 0.12))
	for z: float in [-LARGEUR * 0.5 - 0.7, LARGEUR * 0.5 + 0.7]:
		Construction.cylindre(self, 0.22, 5.0, ligne + Vector3(0, 2.5, z), Palette.METAL)
	Construction.boite(self, Vector3(0.3, 1.2, LARGEUR + 2.0), ligne + Vector3(0, 5.2, 0), Palette.FOND_SOMBRE)
	var nom := _label(150, Palette.ACCENT)
	nom.text = Textes.t("piste.enseigne")
	nom.position = ligne + Vector3(0, 6.8, 0)
	_fleche = _label(220, Palette.ACCENT)
	_fleche.text = "▼"
	_fleche.position = chrono.portes[0] + Vector3(0, 3.4, 0)


## La route : un ruban continu le long du tracé.
func _chaussee() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := trace.size()
	var haut := Vector3(0, 0.02, 0)
	for i in n:
		var j := (i + 1) % n
		var g0 := trace[i] - _cote(i) * LARGEUR * 0.5 + haut
		var d0 := trace[i] + _cote(i) * LARGEUR * 0.5 + haut
		var g1 := trace[j] - _cote(j) * LARGEUR * 0.5 + haut
		var d1 := trace[j] + _cote(j) * LARGEUR * 0.5 + haut
		for sommet: Vector3 in [g0, d0, g1, d0, d1, g1]:
			st.set_normal(Vector3.UP)
			st.add_vertex(sommet)
	var matiere := Construction.materiau(Color(0.27, 0.28, 0.32)).duplicate() as StandardMaterial3D
	matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
	var route := MeshInstance3D.new()
	route.mesh = st.commit()
	route.material_override = matiere
	add_child(route)


func _label(taille: int, couleur: Color) -> Label3D:
	var l := Label3D.new()
	l.font = StyleJeu.police_noire
	l.font_size = taille
	l.outline_size = 22
	l.modulate = couleur
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.008
	add_child(l)
	return l


func _construire_hud() -> void:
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
	var colonne := VBoxContainer.new()
	cadre.add_child(colonne)
	_temps = StyleJeu.label("", 40, Palette.ACCENT, true)
	_temps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(_temps)
	var aide := StyleJeu.label(Textes.t("piste.aide", {"touche": Parametres.nom_touche("interagir")}), 22, Palette.TEXTE_DOUX)
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(aide)
	_afficher()


func _physics_process(delta: float) -> void:
	if voiture != null and voiture.en_conduite:
		avancer(delta, voiture.global_position)


func avancer(delta: float, position_voiture: Vector3) -> void:
	if chrono.avancer(delta, position_voiture) == "arrivee":
		_dernier = chrono.temps
		var record := float(EtatJeu.statistiques.get("record_piste", 0.0))
		if record <= 0.0 or _dernier < record:
			EtatJeu.statistiques["record_piste"] = _dernier
		chrono.prochaine = 0
	_fleche.position = chrono.portes[chrono.prochaine] + Vector3(0, 3.4, 0)
	_afficher()


func _afficher() -> void:
	var record := float(EtatJeu.statistiques.get("record_piste", 0.0))
	var texte := Textes.t("piste.tour", {"temps": "%.1f" % chrono.temps}) if chrono.en_cours else Textes.t("piste.depart")
	if _dernier > 0.0:
		texte += "   ·   " + Textes.t("piste.dernier", {"temps": "%.1f" % _dernier})
	if record > 0.0:
		texte += "   ·   " + Textes.t("piste.record", {"temps": "%.1f" % record})
	_temps.text = texte
