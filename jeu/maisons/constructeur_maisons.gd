class_name ConstructeurMaisons
extends RefCounted
## Le magasin « Constructeur de maisons » (en ligne), au bord de la route est-ouest : un bureau vitré avec son comptoir et
## son vendeur, des maquettes des maisons sur une table, une grue et une pelleteuse dans la cour. Parler au vendeur ouvre
## FenetreConstructeur. Tout est en coordonnées du lieu (façade vers -z, voir Quartier._poser_lieu).

const MAQUETTES: Array[String] = ["petite", "moderne", "chateau", "palace"]
const ECHELLE_MAQUETTE := 0.06


static func construire(q: Quartier, pos: Vector3, lacet: float) -> void:
	var s := q._poser_lieu("constructeur", pos, lacet)
	var beton := Color(0.62, 0.62, 0.64)
	var mur := Color(0.93, 0.9, 0.82)
	var bleu := Color(0.16, 0.3, 0.6)
	# Dalle de la cour
	Construction.boite(s, Vector3(19.0, 0.04, 13.0), Vector3(0, 0.02, 6.5), beton)
	# Bureau : murs, ouverture vitrée de 3,6 m, toit, enseigne
	Construction.boite_solide(s, Vector3(8.0, 3.4, 0.2), Vector3(-5.0, 1.7, 10.0), mur)
	for x: float in [-9.0, -1.0]:
		Construction.boite_solide(s, Vector3(0.2, 3.4, 5.0), Vector3(x, 1.7, 7.5), mur)
	for x: float in [-7.9, -2.1]:
		Construction.collision_boite(s, Vector3(2.2, 3.4, 0.2), Vector3(x, 1.7, 5.0))
		var trou := Rect2(x - 0.8, 1.1, 1.6, 1.6)
		var facade := Node3D.new()
		facade.position.z = 5.0
		s.add_child(facade)
		var trous: Array[Rect2] = [trou]
		Construction.mur_perce(facade, x - 1.1, x + 1.1, 0.0, 3.4, 0.2, trous, mur)
		Construction.fenetre(facade, trou, 0.2, Color.WHITE)
	Construction.boite(s, Vector3(3.6, 0.8, 0.2), Vector3(-5.0, 3.0, 5.0), bleu)
	Construction.boite(s, Vector3(8.8, 0.25, 5.8), Vector3(-5.0, 3.52, 7.5), Color(0.3, 0.31, 0.35))
	for x: float in [-9.0, -1.0]:
		Construction.cylindre(s, 0.1, 1.6, Vector3(x, 4.3, 5.2), Palette.METAL)
	Construction.boite(s, Vector3(9.4, 1.6, 0.2), Vector3(-5.0, 5.1, 5.2), bleu)
	Construction.boite(s, Vector3(9.6, 0.12, 0.3), Vector3(-5.0, 5.95, 5.2), Palette.ACCENT)
	var titre := q.texte_3d(s, Textes.t("maison.enseigne"), Vector3(-5.0, 5.4, 5.07), 62, Palette.ACCENT, PI)
	titre.outline_size = 8
	var sous := q.texte_3d(s, Textes.t("maison.sous_enseigne"), Vector3(-5.0, 4.8, 5.07), 38, Color.WHITE, PI)
	sous.outline_size = 6
	# Plans de la maison au mur du fond, casques sur le comptoir
	for i in 2:
		Construction.boite(s, Vector3(1.8, 1.3, 0.05), Vector3(-7.0 + i * 3.8, 2.0, 9.85), Color(0.2, 0.45, 0.8))
		for k in 3:
			Construction.boite(s, Vector3(1.4, 0.03, 0.02), Vector3(-7.0 + i * 3.8, 1.6 + k * 0.35, 9.82), Color(0.9, 0.95, 1.0))
	# Comptoir, vendeur
	var guichet := Node3D.new()
	guichet.position = Vector3(-5.0, 0.0, 7.0)
	s.add_child(guichet)
	var visuel := Node3D.new()
	guichet.add_child(visuel)
	Construction.boite(visuel, Vector3(3.0, 1.1, 0.9), Vector3(0, 0.55, 0), Palette.BOIS)
	Construction.boite(visuel, Vector3(3.2, 0.08, 1.05), Vector3(0, 1.14, 0), Palette.BOIS_CLAIR)
	for x: float in [-0.9, 0.0, 0.9]:
		Construction.sphere(visuel, 0.17, Vector3(x, 1.28, 0.0), Palette.ACCENT)
	Construction.collision_boite(guichet, Vector3(3.2, 1.2, 1.0), Vector3(0, 0.6, 0))
	var vendeur := Personnage.creer(s, Vector3(-5.0, 0.0, 8.2), "character-male-c", s)
	vendeur.rotation.y = PI
	vendeur.afficher_bulle(Textes.t("maison.sous_enseigne"), Palette.ACCENT)
	var zone := Construction.zone_interaction(guichet, Vector3(3.4, 1.6, 1.8), Vector3(0, 0.8, -0.3),
		Textes.t("action.constructeur"), 0.0, visuel)
	zone.interaction_terminee.connect(func(_j: Node) -> void: q.ouvrir_constructeur())
	q.zones["constructeur"] = zone
	# Table de maquettes
	Construction.boite_solide(s, Vector3(7.0, 0.8, 2.6), Vector3(4.5, 0.4, 2.4), Palette.BOIS)
	Construction.boite(s, Vector3(7.3, 0.06, 2.9), Vector3(4.5, 0.83, 2.4), Palette.BOIS_CLAIR)
	var i := 0
	for id in MAQUETTES:
		var g: Array = ModelesMaisons.GABARITS[id]
		var m := Node3D.new()
		m.scale = Vector3.ONE * ECHELLE_MAQUETTE
		m.position = Vector3(2.1 + i * 1.5, 0.86, 2.4 - float(g[3]) * ECHELLE_MAQUETTE - float(g[1]) * ECHELLE_MAQUETTE * 0.5)
		s.add_child(m)
		ModelesMaisons.construire(m, id, false)
		i += 1
	# Cour : grue (qui tourne) et pelleteuse
	ChantierMaison.grue(s, Vector3(3.5, 0.0, 9.0), 12.0)
	ChantierMaison.pelleteuse(s, Vector3(8.2, 0.0, 8.0), -0.5, true)
	for k in 3:
		Construction.boite(s, Vector3(1.2, 0.3, 0.9), Vector3(-9.0 + k * 0.0, 0.15 + k * 0.3, 2.0), ModelesMaisons.BRIQUE)
	Construction.cylindre(s, 0.2, 0.2, Vector3(-3.4, 1.22, 7.0), Palette.ACCENT, 0.15)   # un casque de chantier
