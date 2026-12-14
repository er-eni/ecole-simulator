class_name VisiteEcole
extends RefCounted
## Visiter l'école d'un autre joueur : à sa porte, [E]. Le serveur (demandé dès qu'on approche) donne l'école, les salles ouvertes,
## de places et d'élèves (lus dans sa dernière sauvegarde) ; on est transporté dans une visite (comme pour les maisons,
## loin de la carte, donc ni tir ni coups) : ses salles côte à côte le long d'un couloir vitré, avec ses élèves assis.

const ORIGINE := Vector3(6000.0, 0.0, 6000.0)
const LARGEUR_SALLE := 12.0
const PROFONDEUR := 9.0
const COULOIR := 4.0
const HAUTEUR := 3.4
const HAUTEUR_ASSIS := 0.48

static var dedans: bool = false
static var _racine: Node3D = null
static var _retour: Transform3D = Transform3D.IDENTITY


## Visites déjà reçues : parcelle -> {"v": données, "t": instant (s)}. On les demande en avance (quand on approche d'une
## école) pour que l'entrée soit immédiate ; on les rafraîchit au-delà de VALIDITE_S.
const VALIDITE_S := 90.0
static var _cache: Dictionary = {}
static var _en_cours: Dictionary = {}
static var _ecoute: bool = false
static var _parcelle_visitee: int = -1
static var _parent: Node = null


static func _maintenant() -> float:
	return Time.get_ticks_msec() / 1000.0


## Nouvelle scène de jeu : la visite d'avant n'existe plus.
static func oublier() -> void:
	dedans = false
	_parcelle_visitee = -1
	_racine = null
	_parent = null
	_cache.clear()
	_en_cours.clear()


## Demande au serveur (une seule fois à la fois par parcelle) si la donnée manque ou est périmée.
static func precharger(parcelle: int) -> void:
	if not _ecoute:
		_ecoute = true
		Compte.visite_recue.connect(_sur_recu)
	var c: Variant = _cache.get(parcelle)
	if c != null and _maintenant() - float((c as Dictionary)["t"]) < VALIDITE_S:
		return
	if _en_cours.has(parcelle) and _maintenant() - float(_en_cours[parcelle]) < 5.0:
		return
	_en_cours[parcelle] = _maintenant()
	Compte.demander_visite(parcelle)


static func _sur_recu(v: Dictionary) -> void:
	var p := int(v.get("p", -1))
	_en_cours.erase(p)
	_cache[p] = {"v": v, "t": _maintenant()}
	# Visite en cours : on met la pièce à jour sur place (le joueur est près de l'entrée, il ne bouge pas de place).
	if dedans and p == _parcelle_visitee and is_instance_valid(_racine) and _parent != null:
		_racine.queue_free()
		_racine = _monter(_parent, v)


## Zone « Visiter » posée devant la porte de l'école d'un autre joueur (racine : la parcelle). S'approcher charge la visite.
static func poser_porte(racine: Node3D, parcelle: int, ville: String) -> void:
	var definition := DonneesEcoles.definition(ville)
	var facade := PlanNantes.recul((definition["salles"] as Array).size()) + PlanNantes.PROFONDEUR_ACCUEIL
	var zone := Construction.zone_interaction(racine, Vector3(3.0, 2.4, 1.6), Vector3(0, 1.2, facade + 1.0),
		Textes.t("visite.action"), 0.0, null)
	zone.verificateur = func() -> String:
		return Textes.t("visite.deja") if dedans or EntreeMaison.dedans else ""
	zone.interaction_terminee.connect(func(j: Node) -> void: entrer_depuis_porte(j as Joueur, parcelle, ville))
	var approche := Area3D.new()
	approche.collision_layer = 0
	approche.collision_mask = 1
	var cs := CollisionShape3D.new()
	var forme := BoxShape3D.new()
	forme.size = Vector3(60.0, 6.0, 60.0)
	cs.shape = forme
	approche.add_child(cs)
	approche.position = Vector3(0, 2.0, facade + 10.0)
	racine.add_child(approche)
	approche.body_entered.connect(func(corps: Node3D) -> void:
		if corps is Joueur:
			precharger(parcelle))


## Entrée immédiate : avec la visite en cache, sinon avec une école provisoire que la réponse du serveur remplace.
static func entrer_depuis_porte(joueur: Joueur, parcelle: int, ville: String) -> void:
	if joueur == null or dedans or EntreeMaison.dedans:
		return
	precharger(parcelle)
	var c: Variant = _cache.get(parcelle)
	var v: Dictionary = (c as Dictionary)["v"] if c != null else {"p": parcelle, "nom": "", "ecole": ville, "eleves": 0, "salles": 2, "postes": 4}
	_parcelle_visitee = parcelle
	entrer(joueur, v)


## Construit la visite et y transporte le joueur. v : {nom, ecole, eleves, salles, postes}.
static func entrer(joueur: Joueur, v: Dictionary) -> void:
	dedans = true
	_retour = joueur.global_transform
	_parent = joueur.get_parent()
	_racine = _monter(_parent, v)
	joueur.global_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), ORIGINE + Vector3(-2.0, 0.2, -COULOIR + 1.6))
	joueur.velocity = Vector3.ZERO
	joueur.liberer_cible()
	Effets.nombre_flottant(_parent, joueur.global_position + Vector3(0, 2.2, 0),
		Textes.t("visite.titre", {"nom": str(v.get("nom", "")), "eleves": int(v.get("eleves", 0))}), Palette.ACCENT, 48)


## Pièces + porte de sortie, placées à l'origine de la visite.
static func _monter(parent: Node, v: Dictionary) -> Node3D:
	var r: Dictionary = construire(parent as Node3D, v)
	var racine: Node3D = r["racine"]
	racine.global_position = ORIGINE
	var sortie := Construction.zone_interaction(racine, Vector3(2.4, 2.4, 1.4), r["sortie"], Textes.t("visite.sortir"), 0.0, null)
	sortie.interaction_terminee.connect(func(j: Node) -> void: sortir(j as Joueur))
	return racine


static func sortir(joueur: Joueur) -> void:
	if joueur == null or not dedans:
		return
	dedans = false
	_parcelle_visitee = -1
	joueur.global_transform = _retour
	joueur.velocity = Vector3.ZERO
	joueur.liberer_cible()
	if is_instance_valid(_racine):
		_racine.queue_free()
	_racine = null


## Les salles ouvertes en enfilade, le couloir devant, la réception à gauche.
static func construire(parent: Node3D, v: Dictionary) -> Dictionary:
	var ville := str(v.get("ecole", "nantes"))
	if not DonneesEcoles.ECOLES.has(ville):
		ville = "nantes"
	var definition := DonneesEcoles.definition(ville)
	var salles: Array = definition["salles"]
	var ouvertes := clampi(int(v.get("salles", 1)), 1, salles.size())
	var places_installees := maxi(int(v.get("postes", 0)), 0)
	var eleves_restants := mini(int(v.get("eleves", 0)), places_installees)
	var mur := DonneesEcoles.couleur(ville, "mur")
	var bas := DonneesEcoles.couleur(ville, "bas")
	var sol := DonneesEcoles.couleur(ville, "sol")
	var racine := Node3D.new()
	racine.name = "VisiteEcole"
	parent.add_child(racine)
	var x0 := -8.0                                  # début du hall
	var x1 := LARGEUR_SALLE * ouvertes               # fin des salles
	var longueur := x1 - x0
	var cx := (x0 + x1) * 0.5
	var zc := (PROFONDEUR - COULOIR) * 0.5           # milieu de l'ensemble (couloir z -4..0, salles 0..9)
	Construction.boite_solide(racine, Vector3(longueur, 0.25, PROFONDEUR + COULOIR), Vector3(cx, -0.125, zc), sol)
	Construction.boite_solide(racine, Vector3(longueur, 0.25, PROFONDEUR + COULOIR), Vector3(cx, HAUTEUR + 0.125, zc), FacadeEcole.CADRE)
	Construction.boite_solide(racine, Vector3(longueur, HAUTEUR, 0.2), Vector3(cx, HAUTEUR * 0.5, PROFONDEUR), mur)
	for x: float in [x0, x1]:
		Construction.boite_solide(racine, Vector3(0.2, HAUTEUR, PROFONDEUR + COULOIR), Vector3(x, HAUTEUR * 0.5, zc), mur)
	# Mur côté route, avec la porte de sortie dans le hall (x de -3 à -1)
	Construction.boite_solide(racine, Vector3(-1.0 - x0 + 0.0 - 2.0, HAUTEUR, 0.2), Vector3((x0 - 3.0) * 0.5 + 0.0, HAUTEUR * 0.5, -COULOIR), mur)
	_mur_couloir(racine, x1, mur)
	Construction.boite_solide(racine, Vector3(2.0, HAUTEUR - 2.3, 0.2), Vector3(-2.0, 2.3 + (HAUTEUR - 2.3) * 0.5, -COULOIR), mur)
	Construction.boite(racine, Vector3(2.0, 2.3, 0.08), Vector3(-2.0, 1.15, -COULOIR + 0.02), Palette.FOND_SOMBRE)
	Construction.boite(racine, Vector3(longueur, 0.9, 0.04), Vector3(cx, 0.45, PROFONDEUR - 0.12), bas)
	# Réception : comptoir, secrétaire
	Construction.boite_solide(racine, Vector3(3.0, 1.0, 0.8), Vector3(-5.0, 0.5, 1.5 - COULOIR), Palette.BOIS)
	var accueil := Personnage.creer(racine, Vector3(-5.0, 0, 2.6 - COULOIR))
	accueil.rotation.y = PI
	# Les salles
	var poste := 0
	for i in ouvertes:
		var bx := LARGEUR_SALLE * i + LARGEUR_SALLE * 0.5
		var places: int = int((salles[i] as Dictionary)["postes"])
		var lampe := OmniLight3D.new()
		lampe.position = Vector3(bx, HAUTEUR - 0.4, 4.0)
		lampe.omni_range = 11.0
		lampe.light_energy = 1.0 * Ambiance.facteur_rendu()
		lampe.light_color = Ambiance.LAMPE
		racine.add_child(lampe)
		Construction.boite(racine, Vector3(5.0, 1.5, 0.05), Vector3(bx, 1.9, PROFONDEUR - 0.14), Color(0.97, 0.97, 0.95))   # tableau
		racine.add_child(_etiquette("%s %d" % [Textes.t("visite.salle"), i + 1], Vector3(bx, 3.0, 0.3)))
		if i > 0:   # cloison vitrée entre deux salles
			_cloison(racine, LARGEUR_SALLE * i)
		var colonnes: Array = [-3.9, -1.3, 1.3, 3.9] if places > 9 else [-3.5, 0.0, 3.5]
		for k in places:
			var col := k % colonnes.size()
			var rang := k / colonnes.size()
			var p := Vector3(bx + float(colonnes[col]), 0, 2.0 + rang * 2.2)
			Construction.boite_solide(racine, Vector3(1.3, 0.75, 0.7), p + Vector3(0, 0.375, 0), Palette.BOIS_CLAIR)
			if poste < places_installees:
				Modeles.meuble(racine, "computerScreen", p + Vector3(0, 0.75, 0.1), 180.0, 2.2)
				Modeles.meuble(racine, "chairModernCushion", p + Vector3(0, 0, -0.9), 0.0, 2.2)
				if eleves_restants > 0:
					eleves_restants -= 1
					var e := Personnage.creer(racine, p + Vector3(0, HAUTEUR_ASSIS, -0.9))
					e.rotation.y = 0.0
					e.animation_repos = "sit"
					e.jouer("sit")
			poste += 1
	return {"racine": racine, "depart": Vector3(-2.0, 0.2, -COULOIR + 1.6), "sortie": Vector3(-2.0, 1.1, -COULOIR + 0.7)}


## Le mur du couloir côté route (à droite de la porte), avec une fenêtre tous les 4 m et un jardin derrière.
static func _mur_couloir(racine: Node3D, x1: float, mur: Color) -> void:
	var noeud := Node3D.new()
	noeud.position.z = -COULOIR
	racine.add_child(noeud)
	Construction.collision_boite(noeud, Vector3(x1 + 1.0, HAUTEUR, 0.2), Vector3((x1 - 1.0) * 0.5, HAUTEUR * 0.5, 0))
	var trous: Array[Rect2] = []
	var x := 0.5
	while x + 2.2 < x1:
		trous.append(Rect2(x, 0.9, 2.2, 1.7))
		x += 4.0
	Construction.mur_perce(noeud, -1.0, x1, 0.0, HAUTEUR, 0.2, trous, mur)
	for t: Rect2 in trous:
		Construction.fenetre(noeud, t, 0.2, FacadeEcole.CADRE)
	FusionDecor.fusionner(noeud)
	Construction.boite(racine, Vector3(x1 + 40.0, 0.1, 24.0), Vector3(x1 * 0.5, -0.4, -COULOIR - 12.0), Color(0.45, 0.72, 0.38))
	var ax := 1.0
	while ax < x1 + 4.0:
		BatimentNantes._arbre(racine, Vector3(ax, 0, -COULOIR - 5.0 - fmod(ax, 3.0)))
		ax += 7.0


## Cloison entre deux salles : vitrée de haut en bas, avec ses montants.
static func _cloison(racine: Node3D, x: float) -> void:
	Construction.collision_boite(racine, Vector3(0.1, HAUTEUR, PROFONDEUR), Vector3(x, HAUTEUR * 0.5, PROFONDEUR * 0.5))
	Construction.vitre(racine, Vector3(0.04, HAUTEUR, PROFONDEUR), Vector3(x, HAUTEUR * 0.5, PROFONDEUR * 0.5))
	for k in 5:
		Construction.boite(racine, Vector3(0.1, HAUTEUR, 0.1), Vector3(x, HAUTEUR * 0.5, k * PROFONDEUR / 4.0), FacadeEcole.CADRE)
	for y: float in [0.05, 1.0, HAUTEUR - 0.05]:
		Construction.boite(racine, Vector3(0.1, 0.08, PROFONDEUR), Vector3(x, y, PROFONDEUR * 0.5), FacadeEcole.CADRE)


static func _etiquette(texte: String, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = texte
	l.font = StyleJeu.police_noire
	l.font_size = 48
	l.pixel_size = 0.005
	l.outline_size = 12
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return l
