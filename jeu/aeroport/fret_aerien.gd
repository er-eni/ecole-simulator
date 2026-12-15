class_name FretAerien
extends Node3D
## Le fret aérien de l'aéroport : un bureau au terminal donne une balise de livraison (quatre balises, loin des écoles) ; on
## y apporte une livraison avec n'importe quel appareil qui a une soute et on s'y pose : la prime vient aussitôt (voir Fret).
## L'état d'une livraison n'est pas sauvegardé (une session).

var aeroport: AeroportVille

var mission: int = -1            # balise en cours, ou -1
var _depart: Vector2 = Vector2.ZERO   # d'où est partie la livraison (monde)
var _derniere: int = -1
var _zone: Interactif
var _faisceaux: Array[Node3D] = []
var _prevenu_sans_soute: bool = false


static func construire(a: AeroportVille, position_bureau: Vector3) -> FretAerien:
	var f := FretAerien.new()
	f.name = "FretAerien"
	f.aeroport = a
	a.add_child(f)
	f._bureau(position_bureau)
	f._balises()
	return f


## Le bureau : un comptoir avec des caisses, dans le terminal.
func _bureau(pos: Vector3) -> void:
	var b := Node3D.new()
	b.position = pos
	aeroport.add_child(b)
	Construction.boite_solide(b, Vector3(5.0, 1.1, 1.3), Vector3(0, 0.55, 0), Palette.BOIS)
	Construction.boite(b, Vector3(5.2, 0.1, 1.5), Vector3(0, 1.15, 0), Palette.BOIS_CLAIR)
	for i in 3:   # des caisses derrière le comptoir
		Construction.boite(b, Vector3(0.9, 0.9, 0.9), Vector3(-1.6 + i * 1.5, 0.45, -1.6), Color(0.72, 0.52, 0.3))
		Construction.boite(b, Vector3(0.95, 0.08, 0.95), Vector3(-1.6 + i * 1.5, 0.92, -1.6), Color(0.55, 0.38, 0.2))
	var t := aeroport.quartier.texte_3d(b, Textes.t("fret.bureau"), Vector3(0, 3.0, -0.9), 90, Palette.ACCENT, 0.0)
	t.outline_size = 8
	_zone = Construction.zone_interaction(b, Vector3(4.6, 1.6, 2.4), Vector3(0, 0.9, 0.9), Textes.t("fret.prendre"), 0.0)
	_zone.interaction_terminee.connect(func(_j: Node) -> void: basculer())
	aeroport.quartier.zones["fret"] = _zone


## Quatre cercles peints, chacun avec son nom, et un faisceau de lumière que seule la balise en cours allume.
func _balises() -> void:
	for i in Fret.BALISES.size():
		var b := Node3D.new()
		b.name = "Balise_" + Fret.NOMS[i]
		b.top_level = true
		add_child(b)
		b.global_position = MondeJeu.vers_local(Vector3(Fret.BALISES[i].x, 0.06, Fret.BALISES[i].y))
		Construction.cylindre(b, Equilibrage.FRET_RAYON_M, 0.05, Vector3.ZERO, Color(0.97, 0.78, 0.15))
		Construction.cylindre(b, Equilibrage.FRET_RAYON_M - 1.6, 0.06, Vector3(0, 0.01, 0), Color(0.22, 0.24, 0.3))
		Construction.boite(b, Vector3(1.8, 0.07, 12.0), Vector3(0, 0.02, 0), Color(0.97, 0.78, 0.15))
		Construction.boite(b, Vector3(12.0, 0.07, 1.8), Vector3(0, 0.02, 0), Color(0.97, 0.78, 0.15))
		var nom := Label3D.new()
		nom.text = Textes.t("fret.balise", {"nom": Textes.t("fret.nom_" + Fret.NOMS[i]).to_upper()})
		nom.font = StyleJeu.police_noire
		nom.font_size = 64
		nom.pixel_size = 0.03
		nom.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		nom.modulate = Palette.ACCENT
		nom.outline_size = 14
		nom.position = Vector3(0, 9.0, 0)
		nom.visibility_range_end = 700.0
		b.add_child(nom)
		var faisceau := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.2
		cyl.bottom_radius = 1.6
		cyl.height = 120.0
		cyl.radial_segments = 12
		cyl.rings = 1
		faisceau.mesh = cyl
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.85, 0.2, 0.35)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		faisceau.material_override = m
		faisceau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		faisceau.position = Vector3(0, 60.0, 0)
		faisceau.visible = false
		b.add_child(faisceau)
		_faisceaux.append(faisceau)


## Le bureau : prend une livraison, ou annule celle en cours.
func basculer() -> void:
	if mission >= 0:
		mission = -1
		Aeronef.indices.erase("fret")
		_regler_faisceaux()
		_dire(Textes.t("fret.annulee"))
		return
	mission = Fret.tirer(_derniere, randf())
	_derniere = mission
	var origine := MondeJeu.vers_monde(_zone.global_position)
	_depart = Vector2(origine.x, origine.z)
	_regler_faisceaux()
	_dire(Textes.t("fret.prise", {"nom": Textes.t("fret.nom_" + Fret.NOMS[mission]), "distance": roundi(_depart.distance_to(Fret.BALISES[mission]))}))
	_prevenu_sans_soute = false


func _regler_faisceaux() -> void:
	for i in _faisceaux.size():
		_faisceaux[i].visible = i == mission
	_zone.texte_action = Textes.t("fret.annuler" if mission >= 0 else "fret.prendre")


func _dire(texte: String) -> void:
	Effets.nombre_flottant(aeroport, _zone.global_position + Vector3(0, 2.6, 0), texte, Palette.ACCENT, 56)


func _physics_process(_delta: float) -> void:
	if mission < 0:
		return
	var a := Aeronef.actif
	if a == null:
		Aeronef.indices.erase("fret")
		return
	var monde := MondeJeu.vers_monde(a.global_position)
	var xz := Vector2(monde.x, monde.z)
	var reste := xz.distance_to(Fret.BALISES[mission])
	Aeronef.indices["fret"] = Textes.t("fret.indice", {"nom": Textes.t("fret.nom_" + Fret.NOMS[mission]), "distance": roundi(reste)})
	if not Fret.livre(xz, mission, a.au_sol, a.vitesse):
		return
	var prime := Fret.prime(a.id, _depart.distance_to(Fret.BALISES[mission]))
	if prime <= 0.0:
		if not _prevenu_sans_soute:
			_prevenu_sans_soute = true
			Effets.nombre_flottant(a.get_parent(), a.global_position + Vector3(0, 5.0, 0), Textes.t("fret.sans_soute"), Palette.DANGER, 56)
		return
	EtatJeu.portefeuille.ajouter(prime)
	Effets.nombre_flottant(a.get_parent(), a.global_position + Vector3(0, 5.0, 0), Textes.t("fret.livre", {"prime": FormatNombres.argent(prime)}), Palette.ARGENT, 72)
	mission = -1
	Aeronef.indices.erase("fret")
	_regler_faisceaux()
