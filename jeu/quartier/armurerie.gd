class_name Armurerie
extends RefCounted
## « Au Mille » : l'armurerie (trois armes au comptoir) et son stand de tir fermé, derrière,
## présents dans toutes les villes.

const POSITION := Vector3(-24.0, 0.0, 28.0)
## Plan des cibles, compté depuis POSITION.
const Z_CIBLE := 11.0
const HAUTEUR_CIBLE := 1.5
const CIBLES_X: Array[float] = [-2.6, 0.0, 2.6]


static func construire(q: Quartier, pos: Vector3 = POSITION, lacet: float = 0.0) -> void:
	var b := q._poser_lieu("armurerie", pos, lacet)
	var kaki := Color(0.36, 0.4, 0.27)
	var sombre := Color(0.14, 0.15, 0.17)
	# La boutique, ouverte côté route ; au fond à droite, la porte du stand
	Construction.boite(b, Vector3(9.0, 0.04, 5.0), Vector3(0, 0.02, 0.2), sombre.lightened(0.2))
	Construction.boite_solide(b, Vector3(7.2, 3.4, 0.2), Vector3(-0.9, 1.7, 2.6), kaki)
	Construction.boite_solide(b, Vector3(1.8, 1.0, 0.2), Vector3(3.6, 2.9, 2.6), kaki)
	for x: float in [-4.4, 4.4]:
		Construction.boite_solide(b, Vector3(0.2, 3.4, 4.8), Vector3(x, 1.7, 0.2), kaki)
	Construction.boite(b, Vector3(9.4, 0.3, 5.4), Vector3(0, 3.55, 0.2), sombre)
	Construction.boite(b, Vector3(7.0, 0.9, 0.12), Vector3(0, 3.35, -2.65), Color(0.7, 0.1, 0.08))
	q.texte_3d(b, Textes.t("tir.enseigne"), Vector3(0, 3.35, -2.73), 100, Color.WHITE, PI)
	q.texte_3d(b, Textes.t("tir.porte"), Vector3(3.5, 2.75, 2.47), 52, Palette.ACCENT, PI)
	var comptoir := Node3D.new()
	comptoir.position = Vector3(0, 0, -1.4)
	b.add_child(comptoir)
	Construction.boite(comptoir, Vector3(5.0, 1.0, 0.8), Vector3(0, 0.5, 0), sombre)
	Construction.boite(comptoir, Vector3(5.1, 0.08, 0.9), Vector3(0, 1.04, 0), Palette.METAL)
	Construction.collision_boite(comptoir, Vector3(5.1, 1.2, 0.9), Vector3(0, 0.6, 0))
	var armurier := Personnage.creer(b, Vector3(0.8, 0, -0.4), "character-male-f", b)
	armurier.rotation.y = PI
	var x := -1.65
	for id: String in Equilibrage.ARMES:
		_presentoir(q, comptoir, id, x)
		x += 1.65
	_stand(b, sombre)


## Une arme sur le comptoir : maintenir [E] pour l'acheter ou la reprendre.
static func _presentoir(q: Quartier, comptoir: Node3D, id: String, x: float) -> void:
	var visuel := Node3D.new()
	visuel.position = Vector3(x, 1.28, 0)
	comptoir.add_child(visuel)
	var arme := modele_arme(visuel, id)
	arme.rotation.y = PI * 0.5
	var etiquette := q.texte_3d(comptoir, "%s\n%s" % [Textes.t("armes." + id), FormatNombres.argent(float(Equilibrage.ARMES[id]["prix"]))],
		Vector3(x, 1.85, 0), 30, Palette.ACCENT, PI)
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var zone := Construction.zone_interaction(comptoir, Vector3(1.45, 0.7, 0.9), Vector3(x, 1.4, 0),
		Textes.t("action.arme", {"arme": Textes.t("armes." + id)}), 1.0, visuel)
	zone.verificateur = func() -> String:
		if EtatJeu.arsenal.armes.has(id):
			return Textes.t("armes.deja") if EtatJeu.arsenal.choisie == id else ""
		var manque := float(Equilibrage.ARMES[id]["prix"]) - EtatJeu.argent
		return Textes.t("bloque.argent", {"montant": FormatNombres.argent(manque)}) if manque > 0.0 else ""
	zone.interaction_terminee.connect(func(_j: Node) -> void: EtatJeu.arsenal.choisir(id))
	q.zones["arme_" + id] = zone


## Forme simple de l'arme, canon vers -z.
static func modele_arme(parent: Node3D, id: String) -> Node3D:
	var a := Node3D.new()
	parent.add_child(a)
	var noir := Color(0.08, 0.08, 0.09)
	match id:
		"pistolet":
			Construction.boite(a, Vector3(0.06, 0.08, 0.28), Vector3(0, 0, -0.04), noir)
			Construction.boite(a, Vector3(0.05, 0.16, 0.08), Vector3(0, -0.1, 0.06), noir)
		"assaut":
			Construction.boite(a, Vector3(0.07, 0.1, 0.42), Vector3(0, 0, 0), noir)
			Construction.boite(a, Vector3(0.03, 0.03, 0.32), Vector3(0, 0.02, -0.36), noir)
			Construction.boite(a, Vector3(0.06, 0.1, 0.22), Vector3(0, -0.03, 0.3), Palette.BOIS)
			Construction.boite(a, Vector3(0.05, 0.2, 0.09), Vector3(0, -0.13, -0.08), noir).rotation.x = 0.35
		_:
			Construction.boite(a, Vector3(0.06, 0.08, 0.5), Vector3(0, 0, 0.04), Color(0.2, 0.27, 0.18))
			Construction.boite(a, Vector3(0.025, 0.025, 0.55), Vector3(0, 0.01, -0.47), noir)
			Construction.boite(a, Vector3(0.05, 0.06, 0.26), Vector3(0, 0.09, 0), noir)
			Construction.boite(a, Vector3(0.05, 0.11, 0.18), Vector3(0, -0.05, 0.34), Color(0.2, 0.27, 0.18))
	return a


## Le couloir de tir, clos sur les côtés et au fond, avec ses cibles.
static func _stand(b: Node3D, couleur: Color) -> void:
	var longueur := Z_CIBLE + 1.0 - 2.7
	var milieu := 2.7 + longueur * 0.5
	Construction.boite(b, Vector3(9.0, 0.04, longueur), Vector3(0, 0.02, milieu), Color(0.45, 0.42, 0.36))
	for x: float in [-4.4, 4.4]:
		Construction.boite_solide(b, Vector3(0.2, 3.4, longueur), Vector3(x, 1.7, milieu), couleur.lightened(0.25))
	Construction.boite_solide(b, Vector3(9.0, 3.4, 0.4), Vector3(0, 1.7, Z_CIBLE + 1.0), Color(0.5, 0.38, 0.25))
	for x: float in CIBLES_X:
		cible(b, Vector3(x, HAUTEUR_CIBLE, Z_CIBLE))


## Cible ronde à cinq anneaux, face à la route (-z), qui arrête les balles.
static func cible(parent: Node3D, position_locale: Vector3) -> void:
	var rayon := Equilibrage.TIR_RAYON_CIBLE_M
	var corps := Construction.collision_boite(parent, Vector3(rayon * 2.0, rayon * 2.0, 0.06), position_locale)
	corps.set_meta("cible", true)
	for i in 5:
		var disque := Construction.cylindre(corps, rayon * (5 - i) / 5.0, 0.02, Vector3(0, 0, -0.035 - 0.004 * i),
			Color(0.8, 0.08, 0.08) if i % 2 == 0 else Color(0.95, 0.93, 0.86))
		disque.rotation_degrees.x = 90.0
