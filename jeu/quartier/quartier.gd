class_name Quartier
extends Node3D
## Le quartier de l'autre côté de la route : Maison Beurre-Salé, le stand de Kévin, le boulodrome de
## Marius, et les monuments de la honte devant l'école. Les règles sont dans core/.

const BOULANGERIE := Vector3(-10.0, 0.0, 28.0)
const KEVIN := Vector3(0.5, 0.0, 25.0)
## Rond de lancer ; le terrain s'étend vers +z.
const BOULODROME := Vector3(11.0, 0.0, 24.8)
const PLACES_MONUMENTS: Array[Vector3] = [Vector3(-14.0, 0, 10.3), Vector3(13.5, 0, 10.3), Vector3(-20.5, 0, 10.3),
	Vector3(21.0, 0, 10.3), Vector3(-25.0, 0, 10.3)]

## École qui ouvre les fenêtres (une seule à la fois) et joueur.
var ecole: Node3D
var joueur: Joueur
var marius: Personnage
var kevin: Personnage
var zones: Dictionary = {}      # lieu -> Interactif
## Lieu -> nœud posé à sa place (avec son lacet) : le terrain de pétanque, le panier de basket…
var ancres: Dictionary = {}

var _monuments: Dictionary = {}
var _racine_monuments: Node3D

## En ligne, le quartier est au centre de la carte ronde, identique pour tous (voir MondeJeu) : il est posé,
## tourné, pour que son centre tombe au centre du monde. Hors ligne, il reste en face de l'école.
static func poser(q: Node3D) -> void:
	if not MondeJeu.en_ligne:
		return
	var centre_q := Vector3(DonneesReseau.CENTRE_QUARTIER.x, 0.0, DonneesReseau.CENTRE_QUARTIER.y)
	q.rotation.y = MondeJeu.lacet_monde()
	q.position = MondeJeu.centre() - Basis(Vector3.UP, MondeJeu.lacet_monde()) * centre_q


## Position d'un point du terrain dans la scène (le quartier peut être tourné) et sa rotation.
func place_de(p: Vector3) -> Vector3:
	return to_global(p)


## Place d'un lieu : en ligne celle du centre (deux routes qui se croisent, voir DonneesCentre), sinon sa place
## historique en face de l'école. Renvoie {pos, lacet}.
func emplacement(lieu: String, solo: Vector3) -> Dictionary:
	if MondeJeu.en_ligne and DonneesCentre.LIEUX.has(lieu):
		return DonneesCentre.emplacement(lieu)
	return {"pos": solo, "lacet": 0.0}


func _ready() -> void:
	if MondeJeu.en_ligne:
		DecorCentre.construire(self)
		# Tout le monde a la concession et le casino au centre de la carte (en solo, la concession est devant l'école).
		var e := emplacement("concession", RouteEcole.CONCESSION)
		(ecole.get("route") as RouteEcole).construire_concession(self, e["pos"], e["lacet"])
		var c := emplacement("casino", Vector3.ZERO)
		CasinoVille.construire(self, c["pos"], c["lacet"])
		# Le constructeur de maisons et les dix parcelles à vendre (en ligne seulement)
		var k := emplacement("constructeur", Vector3.ZERO)
		ConstructeurMaisons.construire(self, k["pos"], k["lacet"])
		MaisonsVille.construire(self)
		AeroportVille.construire(self)
		var hangar := emplacement("salon_etudiant", Vector3.ZERO)
		SalonEtudiant.construire(self, hangar["pos"], hangar["lacet"])
	else:
		_trottoir()
	var ville := EtatJeu.ecole_actuelle
	if DonneesQuartier.present("armurerie", ville):
		var e := emplacement("armurerie", Armurerie.POSITION)
		Armurerie.construire(self, e["pos"], e["lacet"])
	if DonneesQuartier.present("boutique", ville):
		var e := emplacement("boutique", BoutiqueMobilite.POSITION)
		BoutiqueMobilite.construire(self, e["pos"], e["lacet"])
	if DonneesQuartier.present("boulangerie", ville):
		var e := emplacement("boulangerie", BOULANGERIE)
		_boulangerie(e["pos"], e["lacet"])
	if DonneesQuartier.present("kevin", ville):
		var e := emplacement("kevin", KEVIN)
		_stand_kevin(e["pos"], e["lacet"])
	if DonneesQuartier.present("petanque", ville):
		var e := emplacement("petanque", BOULODROME)
		_boulodrome(e["pos"], e["lacet"])
	if DonneesQuartier.present("fastfood", ville):
		var e := emplacement("fastfood", LieuxSuivants.BURGER_BAZAR)
		LieuxSuivants.burger_bazar(self, e["pos"], e["lacet"])
	if DonneesQuartier.present("basket", ville):
		var e := emplacement("basket", LieuxSuivants.PANIER)
		LieuxSuivants.basket(self, e["pos"], e["lacet"])
	if DonneesQuartier.present("salon", ville):
		var e := emplacement("salon", LieuxSuivants.SALON)
		LieuxSuivants.salon(self, e["pos"], e["lacet"])
		var borne := emplacement("essais", LieuxSuivants.BORNE_ESSAIS)
		LieuxSuivants.borne_essais(self, borne["pos"], borne["lacet"])
	# Les monuments restent là où se trouve Kévin.
	if DonneesQuartier.present("kevin", ville):
		actualiser_monuments(false)
	# Les petits décors lointains ne sont plus dessinés (un appel de rendu chacun).
	DistanceDecor.limiter(self)


func _trottoir() -> void:
	Construction.boite(self, Vector3(100.0, 0.02, 4.0), Vector3(0, 0.01, 23.8), Color(0.78, 0.76, 0.72))
	for i in 5:   # passage piéton
		Construction.boite(self, Vector3(2.6, 0.03, 0.5), Vector3(0, 0.01, PlanNantes.ROUTE_Z - 1.6 + i * 0.8), Color.WHITE)


## Un lieu : un nœud posé à sa place et tourné de son lacet ; tout ce qu'on y met est en coordonnées du lieu.
func _poser_lieu(id: String, pos: Vector3, lacet: float) -> Node3D:
	var n := Node3D.new()
	n.name = id
	n.position = pos
	n.rotation.y = lacet
	add_child(n)
	ancres[id] = n
	return n


## Position dans la scène et lacet d'un lieu posé avec _poser_lieu.
func terrain_de(id: String) -> Dictionary:
	var n: Node3D = ancres[id]
	return {"pos": n.global_position, "lacet": rotation.y + n.rotation.y}


# ----- Maison Beurre-Salé -----

func _boulangerie(pos: Vector3, lacet: float) -> void:
	var b := _poser_lieu("boulangerie", pos, lacet)
	var creme := Color(0.97, 0.91, 0.78)
	var bordeaux := Color(0.45, 0.13, 0.17)
	Construction.boite(b, Vector3(9.0, 0.04, 5.0), Vector3(0, 0.02, 0.2), Color(0.72, 0.55, 0.4))
	Construction.boite_solide(b, Vector3(9.0, 3.4, 0.2), Vector3(0, 1.7, 2.6), creme)
	for x: float in [-4.4, 4.4]:
		Construction.boite_solide(b, Vector3(0.2, 3.4, 4.8), Vector3(x, 1.7, 0.2), creme)
	Construction.boite(b, Vector3(9.4, 0.3, 5.4), Vector3(0, 3.55, 0.2), bordeaux)
	for i in 9:   # store rayé
		Construction.boite(b, Vector3(1.0, 0.1, 1.1), Vector3(-4.0 + i, 2.75, -2.6), bordeaux if i % 2 == 0 else creme)
	Construction.boite(b, Vector3(6.4, 0.9, 0.12), Vector3(0, 3.35, -2.65), bordeaux)
	texte_3d(b, Textes.t("boulangerie.enseigne"), Vector3(0, 3.35, -2.73), 110, Color(1.0, 0.85, 0.45), PI)
	# Étagères à pain
	for y: float in [1.2, 1.9]:
		Construction.boite(b, Vector3(7.0, 0.08, 0.5), Vector3(0, y, 2.3), Palette.BOIS)
		for i in 9:
			var pain := Construction.cylindre(b, 0.13, 0.55, Vector3(-3.0 + i * 0.75, y + 0.17, 2.3), Color(0.83, 0.58, 0.28))
			pain.rotation_degrees.z = 90.0
	# Comptoir et vitrine
	var vitrine := Node3D.new()
	vitrine.position = Vector3(0, 0, -1.4)
	b.add_child(vitrine)
	Construction.boite(vitrine, Vector3(5.0, 0.9, 0.8), Vector3(0, 0.45, 0), Palette.BOIS)
	Construction.boite(vitrine, Vector3(5.1, 0.06, 0.9), Vector3(0, 0.93, 0), Palette.BOIS_CLAIR)
	_patisseries(vitrine)
	Construction.collision_boite(vitrine, Vector3(5.1, 1.2, 0.9), Vector3(0, 0.6, 0))
	var vendeuse := Personnage.creer(b, Vector3(0.8, 0, -0.4), "character-female-c", b)
	vendeuse.rotation.y = PI
	var zone := Construction.zone_interaction(vitrine, Vector3(5.1, 1.5, 1.0), Vector3(0, 0.75, 0),
		Textes.t("action.boulangerie"), 0.0, vitrine)
	zone.interaction_terminee.connect(func(_j: Node) -> void: ouvrir_vitrine())
	zones["boulangerie"] = zone


func _patisseries(v: Node3D) -> void:
	var y := 0.96
	# Flan
	Construction.cylindre(v, 0.2, 0.1, Vector3(-2.0, y + 0.05, 0), Color(1.0, 0.82, 0.3))
	Construction.cylindre(v, 0.19, 0.012, Vector3(-2.0, y + 0.105, 0), Color(0.55, 0.28, 0.08))
	# Éclairs pécan-vanille
	for i in 3:
		var x := -1.3 + i * 0.18
		Construction.boite(v, Vector3(0.11, 0.07, 0.4), Vector3(x, y + 0.04, 0), Color(0.85, 0.62, 0.32))
		Construction.boite(v, Vector3(0.09, 0.025, 0.36), Vector3(x, y + 0.085, 0), Color(0.98, 0.93, 0.75))
		for k in 3:
			Construction.sphere(v, 0.028, Vector3(x, y + 0.11, -0.12 + k * 0.12), Color(0.45, 0.22, 0.08))
	# Kouign-amann
	Construction.cylindre(v, 0.23, 0.09, Vector3(0.0, y + 0.045, 0), Color(0.78, 0.45, 0.12), 0.2)
	# Cookies
	for i in 3:
		var centre := Vector3(0.7 + i * 0.3, y + 0.03 + i * 0.004, 0.0)
		Construction.cylindre(v, 0.13, 0.05, centre, Color(0.7, 0.47, 0.24))
		for k in 4:
			Construction.sphere(v, 0.022, centre + Vector3(cos(k * 1.7) * 0.07, 0.03, sin(k * 1.7) * 0.07), Color(0.25, 0.12, 0.05))
	# Boîte à gâteaux
	Construction.boite(v, Vector3(0.5, 0.16, 0.4), Vector3(2.0, y + 0.08, 0), Color(0.98, 0.75, 0.8))
	Construction.boite(v, Vector3(0.52, 0.04, 0.07), Vector3(2.0, y + 0.17, 0), Color(0.45, 0.13, 0.17))


func ouvrir_vitrine() -> void:
	var f := VitrineBoulangerie.new()
	f.modele = ecole.get("modele")
	ecole.call("ouvrir_mini_jeu", f)


# ----- Kévin -----

func _stand_kevin(pos: Vector3, lacet: float) -> void:
	var s := _poser_lieu("kevin", pos, lacet)
	var visuel := Node3D.new()
	s.add_child(visuel)
	Construction.boite(visuel, Vector3(1.8, 0.07, 0.8), Vector3(0, 0.8, 0), Color.WHITE)
	for x: float in [-0.8, 0.8]:
		Construction.cylindre(visuel, 0.04, 0.8, Vector3(x, 0.4, 0), Palette.METAL)
	Modeles.meuble(visuel, "laptop", Vector3(-0.4, 0.84, 0), 0.0)
	Construction.cylindre(visuel, 0.07, 0.18, Vector3(0.5, 0.93, 0), Color(0.2, 0.8, 0.6))
	for x: float in [-1.2, 1.2]:
		Construction.cylindre(s, 0.04, 2.7, Vector3(x, 1.35, 0.9), Palette.METAL)
	Construction.boite(s, Vector3(2.6, 0.7, 0.05), Vector3(0, 2.5, 0.9), Color(0.35, 0.2, 0.85))
	texte_3d(s, Textes.t("kevin.enseigne"), Vector3(0, 2.5, 0.86), 70, Color(0.5, 1.0, 0.8), PI)
	Construction.collision_boite(s, Vector3(1.8, 1.0, 0.8), Vector3(0, 0.5, 0))
	kevin = Personnage.creer(s, Vector3(0, 0, 0.65), "character-male-a", s)
	kevin.rotation.y = PI
	kevin.afficher_bulle(Textes.t("kevin.bulle"), Color(0.5, 1.0, 0.8))
	var zone := Construction.zone_interaction(s, Vector3(2.0, 1.6, 1.0), Vector3(0, 0.9, -0.1),
		Textes.t("action.kevin"), 0.0, visuel)
	zone.interaction_terminee.connect(func(_j: Node) -> void: ouvrir_kevin())
	zones["kevin"] = zone


func ouvrir_kevin() -> void:
	var f := FenetreKevin.new()
	f.tree_exited.connect(func() -> void:
		if is_inside_tree():
			actualiser_monuments(true))
	ecole.call("ouvrir_mini_jeu", f)


# ----- Boulodrome -----

func _boulodrome(pos: Vector3, lacet: float) -> void:
	var t := _poser_lieu("petanque", pos, lacet)
	var demi := Equilibrage.PETANQUE_DEMI_LARGEUR + 0.15
	var long := Equilibrage.PETANQUE_LONGUEUR + 0.4
	Construction.boite(t, Vector3(demi * 2.0, 0.03, long), Vector3(0, 0.015, long * 0.5 - 0.4), Color(0.84, 0.72, 0.52))
	for x: float in [-demi - 0.08, demi + 0.08]:
		Construction.boite(t, Vector3(0.16, 0.18, long), Vector3(x, 0.09, long * 0.5 - 0.4), Palette.BOIS)
	Construction.boite(t, Vector3(demi * 2.0 + 0.32, 0.18, 0.16), Vector3(0, 0.09, long - 0.4), Palette.BOIS)
	for i in 24:   # rond de lancer
		var a := TAU * i / 24.0
		Construction.boite(t, Vector3(0.08, 0.012, 0.03), Vector3(cos(a) * 0.35, 0.036, sin(a) * 0.35), Color.WHITE).rotation.y = -a + PI * 0.5
	for x: float in [-demi - 0.5, demi + 0.5]:
		Construction.cylindre(t, 0.08, 2.9, Vector3(x, 1.45, -0.9), Palette.BOIS)
	Construction.boite(t, Vector3(demi * 2.0 + 1.1, 0.7, 0.08), Vector3(0, 3.1, -0.9), Color(0.1, 0.35, 0.65))
	texte_3d(t, Textes.t("petanque.enseigne"), Vector3(0, 3.1, -0.96), 80, Color(1.0, 0.9, 0.4), PI)
	marius = Personnage.creer(t, Vector3(-2.2, 0, -0.1), "character-male-f", t)
	marius.rotation.y = PI
	marius.afficher_bulle(Textes.t("petanque.bulle"), Palette.ACCENT)
	var zone := Construction.zone_interaction(marius, Vector3(1.1, 1.7, 1.1), Vector3(0, 0.8, 0),
		Textes.t("action.petanque"), 0.0, marius.modele)
	zone.interaction_terminee.connect(func(_j: Node) -> void: ouvrir_petanque())
	zones["petanque"] = zone


func ouvrir_petanque() -> void:
	var partie := PartiePetanque.new()
	var terrain := terrain_de("petanque")
	partie.terrain = terrain["pos"]
	partie.lacet = terrain["lacet"]
	partie.marius = marius
	partie.modele = ecole.get("modele")
	ecole.call("ouvrir_mini_jeu", partie)


## Partie à deux contre un autre joueur (voir DefisPetanque). Renvoie false si une fenêtre est déjà ouverte.
func ouvrir_petanque_duo(adversaire: String, equipe: int, graine: int, mise: float) -> bool:
	var partie := PartiePetanque.new()
	var terrain := terrain_de("petanque")
	partie.terrain = terrain["pos"]
	partie.lacet = terrain["lacet"]
	partie.modele = ecole.get("modele")
	partie.duo = true
	partie.adversaire = adversaire
	partie.mon_equipe = equipe
	partie.graine = graine
	partie.mise_duo = mise
	return bool(ecole.call("ouvrir_mini_jeu", partie))


# ----- Burger Bazar, basket -----

func ouvrir_burger() -> void:
	if not EtatJeu.fast_food.pret():
		return
	var partie := PartieBurger.new()
	partie.modele = ecole.get("modele")
	ecole.call("ouvrir_mini_jeu", partie)


func ouvrir_basket() -> void:
	var partie := PartieBasket.new()
	var terrain := terrain_de("basket")
	partie.terrain = terrain["pos"]
	partie.lacet = terrain["lacet"]
	partie.modele = ecole.get("modele")
	ecole.call("ouvrir_mini_jeu", partie)


## Une table du casino (crash, mines, plinko, sous, roulette).
func ouvrir_casino(jeu: String) -> void:
	var f := FenetreCasino.new()
	f.jeu = jeu
	ecole.call("ouvrir_mini_jeu", f)


## Le comptoir du constructeur de maisons.
func ouvrir_constructeur() -> void:
	ecole.call("ouvrir_mini_jeu", FenetreConstructeur.new())


## Les appartements de la tour derrière le casino.
func ouvrir_etages(tour: TourHotel) -> void:
	var f := FenetreEtages.new()
	f.tour = tour
	ecole.call("ouvrir_mini_jeu", f)


## La borne devant le salon de l'auto.
func ouvrir_circuits() -> void:
	var f := ChoixCircuit.new()
	# Différé : la fenêtre doit avoir disparu avant de monter en voiture.
	f.tree_exited.connect(func() -> void:
		var route: RouteEcole = ecole.get("route")
		if f.destination == "rondpoint":
			route.lancer_rond_point.call_deferred(false)
		elif f.destination != "":
			route.aller_au_circuit.call_deferred(f.destination.begins_with("course"), ChoixCircuit.circuit_de(f.destination)))
	ecole.call("ouvrir_mini_jeu", f)


# ----- Monuments de la honte -----

## Plante devant l'école les monuments payés (malgré lui) par le joueur.
func actualiser_monuments(animer: bool) -> void:
	var possedes := EtatJeu.startup.monuments
	for i in possedes.size():
		var id := possedes[i]
		if _monuments.has(id):
			continue
		var m := _monument(id)
		m.position = PLACES_MONUMENTS[DonneesQuartier.MONUMENTS.find(id)]
		_monuments[id] = m
		if animer:
			Effets.apparition(m, 0.6)
			Effets.eclats(_racine_monuments, m.position + Vector3(0, 2.0, 0), Palette.ACCENT, 40)


## Les monuments restent devant MON école, même quand le quartier est au centre de la carte ronde :
## leur racine ignore la position du quartier (top_level), ses coordonnées sont celles de la scène.
func _monument(id: String) -> Node3D:
	if _racine_monuments == null:
		_racine_monuments = Node3D.new()
		_racine_monuments.top_level = true
		add_child(_racine_monuments)
	var m := Node3D.new()
	_racine_monuments.add_child(m)
	var or_ := Color(1.0, 0.78, 0.18)
	Construction.boite_solide(m, Vector3(1.8, 0.4, 1.2), Vector3(0, 0.2, 0), Color(0.55, 0.55, 0.6))
	match id:
		"babyfoot":
			Construction.boite(m, Vector3(1.4, 0.35, 0.8), Vector3(0, 1.15, 0), or_, 0.4)
			for x: float in [-0.6, 0.6]:
				for z: float in [-0.3, 0.3]:
					Construction.boite(m, Vector3(0.12, 0.6, 0.12), Vector3(x, 0.7, z), or_)
			for i in 4:
				var barre := Construction.cylindre(m, 0.03, 1.2, Vector3(-0.45 + i * 0.3, 1.4, 0), Palette.METAL)
				barre.rotation_degrees.x = 90.0
		"licorne":
			var rose := Color(1.0, 0.65, 0.85)
			Construction.sphere(m, 0.6, Vector3(0, 1.4, 0), rose)
			Construction.sphere(m, 0.35, Vector3(0.55, 2.05, 0), rose)
			Construction.cylindre(m, 0.09, 0.6, Vector3(0.7, 2.55, 0), or_, 0.0)
			for x: float in [-0.35, 0.35]:
				for z: float in [-0.3, 0.3]:
					Construction.cylindre(m, 0.13, 0.8, Vector3(x, 0.8, z), rose)
		"statue":
			Construction.cylindre(m, 0.28, 1.3, Vector3(0, 1.05, 0), or_, 0.38)
			Construction.sphere(m, 0.4, Vector3(0, 2.1, 0), or_)
			var bras := Construction.boite(m, Vector3(0.16, 0.9, 0.16), Vector3(0.5, 1.9, 0), or_)
			bras.rotation_degrees.z = -35.0
			Construction.boite(m, Vector3(0.3, 0.22, 0.05), Vector3(0.8, 2.35, 0), Color(0.2, 0.2, 0.25))
		"trottinettes":
			for i in 9:
				var t := Node3D.new()
				t.position = Vector3(randf_range(-0.6, 0.6), 0.5 + i * 0.17, randf_range(-0.3, 0.3))
				t.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))
				m.add_child(t)
				Construction.boite(t, Vector3(0.7, 0.05, 0.16), Vector3.ZERO, Color(0.2, 0.85, 0.55))
				Construction.boite(t, Vector3(0.05, 0.7, 0.05), Vector3(0.33, 0.35, 0), Palette.METAL)
				Construction.boite(t, Vector3(0.05, 0.05, 0.35), Vector3(0.33, 0.7, 0), Palette.METAL)
		_:   # mouette géante « drone de livraison »
			Construction.sphere(m, 0.55, Vector3(0, 2.0, 0), Color.WHITE)
			Construction.sphere(m, 0.3, Vector3(0, 2.6, 0.35), Color.WHITE)
			Construction.boite(m, Vector3(0.14, 0.1, 0.4), Vector3(0, 2.55, 0.75), Color(1.0, 0.6, 0.1))
			for x: float in [-1.0, 1.0]:
				var aile := Construction.boite(m, Vector3(1.1, 0.08, 0.45), Vector3(x, 2.2, 0), Color(0.75, 0.78, 0.82))
				aile.rotation_degrees.z = 22.0 * x
			Construction.cylindre(m, 0.06, 1.2, Vector3(0, 0.95, 0), Palette.METAL)
	var plaque := texte_3d(m, Textes.t("monument." + id), Vector3(0, 3.3, 0), 72, Palette.ACCENT, 0.0)
	plaque.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return m


func texte_3d(parent: Node3D, texte: String, position_locale: Vector3, taille: int, couleur: Color, rotation_y: float) -> Label3D:
	var l := Label3D.new()
	l.text = texte
	l.font = StyleJeu.police_noire
	l.font_size = taille
	l.outline_size = 14
	l.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
	l.modulate = couleur
	l.pixel_size = 0.005
	l.position = position_locale
	l.rotation.y = rotation_y
	parent.add_child(l)
	return l
