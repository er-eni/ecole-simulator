class_name Circuit
extends Node3D
## La piste d'essai : un petit circuit fermé, posé très haut au-dessus de la ville (comme le
## rond-point). Tours chronométrés à volonté ; descendre de voiture ramène en ville.

signal termine

const ALTITUDE := 600.0
const LARGEUR := 11.0
## Le tracé de chaque circuit est dans DonneesCircuits (points de passage).
const SUBDIVISIONS := 6
## Indice du tracé où se trouve la ligne de départ (au milieu de la ligne droite).
const INDICE_DEPART := SUBDIVISIONS

## Quel circuit : "piste" ou "grand" (voir DonneesCircuits).
var id_circuit: String = "piste"
var id_voiture: String = "kart"
var voiture: Voiture
var trace: Array[Vector3] = []
var chrono: Chrono

var _dernier: float = 0.0
var _temps: Label
var _fleche: Label3D

# --- Course à plusieurs (en ligne) ---
enum Phase { LIBRE, ATTENTE, FEUX, COURSE, ARRIVE, FINI }
## Vrai pour la course à plusieurs : on rejoint la salle du serveur et on voit les autres voitures.
var course: bool = false
var _phase: Phase = Phase.LIBRE
var _noms: Array[String] = []
var _tours: int = 3
var _tour: int = 0
var _depart_dans: float = -1.0
var _feux: float = 0.0
var _chrono_course: float = 0.0
var _flash: float = 0.0
var _depuis_envoi: float = 0.0
var _fantomes: Dictionary = {}   # nom -> {racine, cible, cap, id}
var _statut: Label
var _grand: Label
var _tableau: Label


func _ready() -> void:
	position = Vector3(0.0, ALTITUDE, 0.0)
	trace = tracer(id_circuit)
	chrono = Chrono.new(portes(id_circuit))
	_decor()
	var ligne := trace[INDICE_DEPART]
	voiture = Voiture.creer(self, id_voiture, global_position + ligne + Vector3(-11.0, 0.05, 0), PI * 0.5)
	voiture.camera_recul = 9.0
	voiture.camera_hauteur = 4.6
	voiture.descendu.connect(func() -> void: termine.emit())
	voiture.demarrer_conduite()
	_construire_hud()
	if course:
		_rejoindre_course()


## Courbe lisse (Catmull-Rom) fermée passant par les points de contrôle.
static func tracer(id: String = "piste") -> Array[Vector3]:
	var points: Array[Vector3] = []
	var controle := DonneesCircuits.controle(id)
	var n := controle.size()
	for i in n:
		for k in SUBDIVISIONS:
			var p := controle[i].cubic_interpolate(controle[(i + 1) % n], controle[(i + n - 1) % n],
				controle[(i + 2) % n], float(k) / SUBDIVISIONS)
			points.append(Vector3(p.x, 0.0, p.y))
	return points


## Quatre portes réparties sur le tour ; la première est la ligne de départ et d'arrivée.
static func portes(id: String = "piste") -> Array[Vector3]:
	var t := tracer(id)
	var resultat: Array[Vector3] = []
	for i in 4:
		resultat.append(t[(INDICE_DEPART + i * t.size() / 4) % t.size()])
	return resultat


func _cote(i: int) -> Vector3:
	var n := trace.size()
	var d := (trace[(i + 1) % n] - trace[(i + n - 1) % n]).normalized()
	return Vector3(-d.z, 0.0, d.x)


func _decor() -> void:
	Construction.boite_solide(self, DonneesCircuits.dalle(id_circuit), DonneesCircuits.centre_dalle(id_circuit), Color(0.45, 0.72, 0.38))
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
	nom.text = Textes.t("piste.enseigne" if id_circuit == "piste" else "piste.enseigne_" + id_circuit)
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
	_statut = StyleJeu.label("", 26, Palette.TEXTE, true)
	_statut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_statut.visible = course
	_statut.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_statut.custom_minimum_size = Vector2(900, 0)
	colonne.add_child(_statut)
	_grand = StyleJeu.label("", 140, Palette.ACCENT, true)
	_grand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grand.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_grand.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_grand.offset_top = 120.0
	_grand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grand.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12, 0.95))
	_grand.add_theme_constant_override("outline_size", 14)
	couche.add_child(_grand)
	_temps = StyleJeu.label("", 40, Palette.ACCENT, true)
	_temps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(_temps)
	var aide := StyleJeu.label(Textes.t("piste.aide", {"touche": Parametres.nom_touche("interagir")}), 22, Palette.TEXTE_DOUX)
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(aide)
	# Tableau des 4 meilleurs temps, en haut à droite (en ligne).
	var cadre_tableau := PanelContainer.new()
	cadre_tableau.theme = StyleJeu.theme
	cadre_tableau.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cadre_tableau.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	cadre_tableau.offset_top = 16.0
	cadre_tableau.offset_right = -16.0
	cadre_tableau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	couche.add_child(cadre_tableau)
	_tableau = StyleJeu.label("", 22, Palette.TEXTE)
	cadre_tableau.add_child(_tableau)
	Compte.records_changes.connect(_actualiser_tableau)
	_actualiser_tableau()
	_afficher()


func _exit_tree() -> void:
	if Compte.records_changes.is_connected(_actualiser_tableau):
		Compte.records_changes.disconnect(_actualiser_tableau)
	if course:
		if Compte.course_message.is_connected(_sur_course):
			Compte.course_message.disconnect(_sur_course)
		Compte.envoyer_course(Protocole.message_course_quitter())


func _physics_process(delta: float) -> void:
	if course:
		_avancer_course(delta)
	if voiture != null and voiture.en_conduite and _phase != Phase.FEUX:
		avancer(delta, voiture.global_position)


func avancer(delta: float, position_voiture: Vector3) -> void:
	if chrono.avancer(delta, position_voiture) == "arrivee":
		chrono.prochaine = 0
		if _phase == Phase.COURSE:
			_tour_termine()
		elif _phase == Phase.LIBRE or _phase == Phase.ATTENTE:
			_dernier = chrono.temps
			var record := _record_perso()
			if record <= 0.0 or _dernier < record:
				EtatJeu.statistiques[_cle_record()] = _dernier
			# En ligne, le serveur tient le tableau des meilleurs temps (il ne garde que le meilleur de chacun).
			Compte.envoyer_record(id_circuit, _dernier)
	_fleche.position = chrono.portes[chrono.prochaine] + Vector3(0, 3.4, 0)
	_afficher()


func _afficher() -> void:
	if _phase == Phase.COURSE:
		_temps.text = Textes.t("course.tour", {"tour": mini(_tour + 1, _tours), "tours": _tours, "temps": "%.1f" % _chrono_course})
		return
	if _phase == Phase.FEUX or _phase == Phase.ARRIVE or _phase == Phase.FINI:
		_temps.text = "%.1f s" % _chrono_course if _phase != Phase.FEUX else ""
		return
	var record := _record_perso()
	var texte := Textes.t("piste.tour", {"temps": "%.1f" % chrono.temps}) if chrono.en_cours else Textes.t("piste.depart")
	if _dernier > 0.0:
		texte += "   ·   " + Textes.t("piste.dernier", {"temps": "%.1f" % _dernier})
	if record > 0.0:
		texte += "   ·   " + Textes.t("piste.record", {"temps": "%.1f" % record})
	_temps.text = texte


## Mon meilleur tour sur ce circuit (la piste d'essai garde son ancienne clé de sauvegarde).
func _cle_record() -> String:
	return "record_" + id_circuit


func _record_perso() -> float:
	return float(EtatJeu.statistiques.get(_cle_record(), 0.0))


## Le tableau des 4 meilleurs temps du circuit (en ligne).
func _actualiser_tableau(circuit: String = "") -> void:
	if _tableau == null or (circuit != "" and circuit != id_circuit):
		return
	_tableau.text = TableauRecords.texte(id_circuit)
	_tableau.get_parent().visible = _tableau.text != ""


# ----- Course à plusieurs -----

func _rejoindre_course() -> void:
	_phase = Phase.ATTENTE
	Compte.course_message.connect(_sur_course)
	Compte.envoyer_course(Protocole.message_course_rejoindre(id_circuit))
	_statut.text = Textes.t("course.attente")


func _sur_course(m: Dictionary) -> void:
	match str(m.get("t", "")):
		"course_salle":
			if _phase == Phase.ATTENTE:
				_noms = Protocole.lire_noms(m.get("noms"))
				var ms: Variant = m.get("depart_dans")
				_depart_dans = float(ms) / 1000.0 if (ms is float or ms is int) and float(ms) >= 0.0 else -1.0
				_actualiser_statut()
		"course_depart":
			_demarrer_feux(m)
		"course_pos":
			_sur_positions(Protocole.lire_course_pos(m))
		"course_arrivee_ok":
			if str(m.get("nom", "")) == Compte.nom and _phase == Phase.COURSE:
				_phase = Phase.ARRIVE
				_statut.text = Textes.t("course.fini", {"rang": int(m.get("rang", 0))})
		"course_fin":
			_finir_course(Protocole.lire_classement(m.get("classement")))
		"course_erreur":
			_statut.text = Protocole.texte_erreur(str(m.get("code", "")))
			if str(m.get("code", "")) == "course_en_cours" and _phase == Phase.ATTENTE:
				termine.emit.call_deferred()


func _actualiser_statut() -> void:
	if _depart_dans >= 0.0:
		_statut.text = Textes.t("course.depart_dans", {"secondes": ceili(_depart_dans), "noms": ", ".join(_noms)})
	else:
		_statut.text = Textes.t("course.attente")


## Le serveur donne le départ : tout le monde est placé sur la grille et attend les feux.
func _demarrer_feux(m: Dictionary) -> void:
	if _phase != Phase.ATTENTE:
		return
	_noms = Protocole.lire_noms(m.get("noms"))
	var n: Variant = m.get("tours")
	_tours = clampi(int(n), 1, 20) if (n is float or n is int) else 3
	var dans: Variant = m.get("dans")
	_feux = float(dans) / 1000.0 if (dans is float or dans is int) else 4.0
	_tour = 0
	_chrono_course = 0.0
	chrono.abandonner()
	_phase = Phase.FEUX
	var i := maxi(_noms.find(Compte.nom), 0)
	var decalage := CourseEnLigne.place_grille(i)
	var ligne := trace[INDICE_DEPART]
	voiture.global_position = global_position + ligne + Vector3(decalage.x, 0.05, decalage.y)
	voiture.rotation.y = PI * 0.5
	voiture.velocity = Vector3.ZERO
	voiture.vitesse = 0.0
	voiture.gele = true
	_statut.text = Textes.t("course.grille")


func _avancer_course(delta: float) -> void:
	_deplacer_fantomes(delta)
	_flash = maxf(_flash - delta, 0.0)
	match _phase:
		Phase.ATTENTE:
			if _depart_dans > 0.0:
				_depart_dans = maxf(_depart_dans - delta, 0.0)
				_actualiser_statut()
		Phase.FEUX:
			_feux -= delta
			if _feux <= 0.0:
				_phase = Phase.COURSE
				voiture.gele = false
				_flash = 1.5
				_statut.text = ""
			else:
				_grand.text = str(ceili(_feux))
		Phase.COURSE, Phase.ARRIVE:
			_chrono_course += delta
	_grand.text = Textes.t("course.partez") if _flash > 0.0 and _phase == Phase.COURSE \
		else (str(ceili(_feux)) if _phase == Phase.FEUX else "")
	_afficher()
	_depuis_envoi += delta
	if _depuis_envoi >= DonneesReseau.ENVOI_POSITION_S and voiture != null and voiture.en_conduite:
		_depuis_envoi = 0.0
		var p := voiture.global_position - global_position
		Compte.envoyer_course(Protocole.message_course_pos(p.x, p.z, voiture.rotation.y, voiture.id))


func _tour_termine() -> void:
	_tour += 1
	if _tour >= _tours:
		_phase = Phase.ARRIVE
		_statut.text = Textes.t("course.arrivee_envoi")
		Compte.envoyer_course(Protocole.message_course_arrivee())


## Classement final : prime du podium (si assez de pilotes), puis tout le monde peut rentrer.
func _finir_course(classement: Array[Dictionary]) -> void:
	if _phase == Phase.LIBRE or _phase == Phase.FINI:
		return
	_phase = Phase.FINI
	voiture.gele = false
	var lignes: Array[String] = []
	for c: Dictionary in classement:
		if int(c["rang"]) > 0:
			lignes.append(Textes.t("course.ligne", {"rang": int(c["rang"]), "nom": str(c["nom"]), "temps": "%.1f" % float(c["temps"])}))
		else:
			lignes.append(Textes.t("course.pas_fini", {"nom": str(c["nom"])}))
	var texte := Textes.t("course.classement", {"lignes": "  ·  ".join(lignes)})
	var moi := CourseEnLigne.rang_de(classement, Compte.nom)
	var prime := CourseEnLigne.prime(int(moi["rang"]), int(moi["arrives"]), Economie.revenu_de_base())
	if prime > 0.0:
		EtatJeu.ajouter_argent(prime)
		EtatJeu.incrementer_stat("courses_podium")
		texte += "\n" + Textes.t("course.prime", {"montant": FormatNombres.argent(prime)})
	_statut.text = texte
	for nom: String in _fantomes.keys():
		(_fantomes[nom]["racine"] as Node3D).queue_free()
	_fantomes.clear()


# ----- Les autres voitures -----

func _sur_positions(liste: Array[Dictionary]) -> void:
	var presents: Dictionary = {}
	for e: Dictionary in liste:
		var nom := str(e["nom"])
		if nom == Compte.nom:
			continue
		presents[nom] = true
		var cible := Vector3(float(e["x"]), 0.05, float(e["z"]))
		if not _fantomes.has(nom):
			_fantomes[nom] = _creer_fantome(nom, cible, str(e["v"]))
		var f: Dictionary = _fantomes[nom]
		f["cible"] = cible
		f["cap"] = float(e["r"])
	for nom: String in _fantomes.keys():
		if not presents.has(nom):
			(_fantomes[nom]["racine"] as Node3D).queue_free()
			_fantomes.erase(nom)


func _creer_fantome(nom: String, position_depart: Vector3, id_voiture: String) -> Dictionary:
	var racine := Node3D.new()
	add_child(racine)
	racine.position = position_depart
	Voiture.apparence(racine, id_voiture if Equilibrage.VOITURES.has(id_voiture) else "kart")
	var etiquette := _label(72, Palette.ACCENT)
	etiquette.reparent(racine, false)
	etiquette.text = nom
	etiquette.pixel_size = 0.004
	etiquette.position = Vector3(0, 2.4, 0)
	return {"racine": racine, "cible": position_depart, "cap": 0.0}


func _deplacer_fantomes(delta: float) -> void:
	var poids := 1.0 - exp(-DonneesReseau.LISSAGE_DISTANT * delta)
	for nom: String in _fantomes:
		var f: Dictionary = _fantomes[nom]
		var racine := f["racine"] as Node3D
		var cible: Vector3 = f["cible"]
		if racine.position.distance_to(cible) > DonneesReseau.SAUT_DISTANT_M:
			racine.position = cible
		else:
			racine.position = racine.position.lerp(cible, poids)
		racine.rotation.y = lerp_angle(racine.rotation.y, float(f["cap"]), poids)