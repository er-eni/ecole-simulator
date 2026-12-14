class_name RouteEcole
extends Node3D
## Tout ce qui concerne la voiture autour d'une école : concessionnaire (1re ville), voiture
## garée, conduite à la 3e personne, panneaux et changement de ville au bout de la route.

const PLACE_GAREE := Vector3(-10.5, 0.0, 11.2)
## Concessionnaire, de l'autre côté de la route.
const CONCESSION := Vector3(24.0, 0.0, 19.8)
const ECART_VOITURES := 3.4

var joueur: Joueur
var ville: String = "nantes"
var voiture: Voiture
## Épreuve en cours (null hors examen).
var rond_point: RondPoint
## Piste d'essai en cours (null sinon).
var circuit: Circuit

var _fin_signalee: bool = false


func _ready() -> void:
	_panneaux()
	# En solo, la concession est devant l'école ; en ligne, c'est le quartier (au centre de la carte) qui la construit.
	if not MondeJeu.en_ligne:
		construire_concession(self)
	EtatJeu.garage.change.connect(_actualiser_voiture)
	_actualiser_voiture()
	if EtatJeu.arrivee_en_voiture != 0 and voiture != null:
		var sens := EtatJeu.arrivee_en_voiture
		EtatJeu.arrivee_en_voiture = 0
		voiture.global_position = Vector3(-sens * (Equilibrage.ROUTE_LIMITE_X - 6.0), 0.05, PlanNantes.ROUTE_Z)
		voiture.rotation.y = sens * PI * 0.5
		_monter.call_deferred(null)


func conduit() -> bool:
	return voiture != null and voiture.en_conduite


func _actualiser_voiture() -> void:
	var active := EtatJeu.garage.active
	if active == "" or (voiture != null and (voiture.id == active or voiture.en_conduite)):
		return
	if voiture != null:
		voiture.queue_free()
	voiture = Voiture.creer(self, active, PLACE_GAREE, PI * 0.5)
	voiture.zone.interaction_terminee.connect(_monter)
	voiture.descendu.connect(_descendre)
	voiture.bout_de_route.connect(_sur_bout_de_route)


func _monter(_j: Node) -> void:
	monter_dans(voiture)


## Prend le volant de n'importe laquelle de mes voitures (celle de l'école ou une de la flotte).
func monter_dans(v: Voiture) -> void:
	if joueur == null or v == null or v.en_conduite or not joueur.controles_actifs:
		return
	_suspendre_joueur()
	v.demarrer_conduite()


func _suspendre_joueur() -> void:
	joueur.liberer_cible()
	joueur.controles_actifs = false
	joueur.process_mode = Node.PROCESS_MODE_DISABLED
	joueur.collision_layer = 0


func _rendre_joueur() -> void:
	joueur.process_mode = Node.PROCESS_MODE_INHERIT
	joueur.collision_layer = 2
	joueur.controles_actifs = true
	joueur.attendre_relachement = true
	joueur.camera.make_current()


func _descendre() -> void:
	descendre_de(voiture)


func descendre_de(v: Voiture) -> void:
	var cote := v.global_transform.basis.x * 1.7
	joueur.global_position = v.global_position + cote + Vector3(0, 0.1, 0)
	joueur.rotation.y = v.rotation.y + PI * 0.5
	_rendre_joueur()


## Examen du permis : le code (une fois réussi, il reste acquis), puis le rond-point.
func demander_examen() -> void:
	if rond_point != null or joueur == null or not joueur.controles_actifs:
		return
	if EtatJeu.garage.code_ok:
		lancer_rond_point()
		return
	var code := MiniJeuCode.new()
	code.joueur = joueur
	code.termine.connect(_sur_code)
	get_parent().add_child(code)


func _sur_code(reussi: bool) -> void:
	if reussi:
		EtatJeu.garage.code_ok = true
		lancer_rond_point.call_deferred()


## « examen » : réussir donne le permis. Depuis la borne des essais, c'est juste pour le sport.
func lancer_rond_point(examen: bool = true) -> void:
	if rond_point != null or circuit != null or joueur == null:
		return
	_suspendre_joueur()
	rond_point = RondPoint.new()
	rond_point.examen = examen
	if not examen and EtatJeu.garage.active != "":
		rond_point.id_voiture = EtatJeu.garage.active
	rond_point.termine.connect(_fin_examen.bind(examen))
	add_child(rond_point)


## La piste d'essai, avec sa voiture ou un kart prêté ; « course » : la course à plusieurs en ligne.
func aller_au_circuit(course: bool = false, id_circuit: String = "piste") -> void:
	if rond_point != null or circuit != null or joueur == null:
		return
	_suspendre_joueur()
	circuit = Circuit.new()
	circuit.id_circuit = id_circuit if DonneesCircuits.disponibles().has(id_circuit) else "piste"
	circuit.course = course
	if EtatJeu.garage.active != "":
		circuit.id_voiture = EtatJeu.garage.active
	circuit.termine.connect(quitter_circuit)
	add_child(circuit)


func quitter_circuit() -> void:
	if circuit == null:
		return
	circuit.queue_free()
	circuit = null
	_rendre_joueur()


func _fin_examen(reussi: bool, examen: bool) -> void:
	rond_point.queue_free()
	rond_point = null
	_rendre_joueur()
	if examen and reussi and EtatJeu.garage.acheter_permis():
		Effets.nombre_flottant(get_parent() as Node3D, joueur.global_position + Vector3(0, 2.2, 0) - joueur.global_transform.basis.z * 2.0,
			Textes.t("concession.permis_obtenu"), Palette.ARGENT, 72)


## Enregistre le départ vers la ville voisine. Faux s'il n'y a pas de ville dans cette direction
## (et toujours faux en ligne : la route est celle de la carte partagée, les villes sont des niveaux d'école).
func preparer_voyage(sens: int) -> bool:
	if MondeJeu.en_ligne:
		return false
	var suivante := DonneesEcoles.voisine(ville, sens)
	if suivante == "":
		return false
	EtatJeu.ecole_actuelle = suivante
	EtatJeu.arrivee_en_voiture = sens
	EtatJeu.incrementer_stat("villes_visitees")
	return true


func _sur_bout_de_route(sens: int) -> void:
	if preparer_voyage(sens):
		voiture.set_physics_process(false)
		Sauvegarde.sauvegarder()
		EcranChargement.changer_scene(get_tree(), "res://jeu/jeu.tscn", "chargement.ecole")
	elif not _fin_signalee:
		_fin_signalee = true
		Effets.nombre_flottant(get_parent() as Node3D, voiture.global_position + Vector3(0, 2.5, 0), Textes.t("route.fin"),
			Palette.DANGER, 64)
		get_tree().create_timer(3.0).timeout.connect(func() -> void: _fin_signalee = false)


func _panneaux() -> void:
	if MondeJeu.en_ligne:
		return
	for sens: int in [1, -1]:
		var suivante := DonneesEcoles.voisine(ville, sens)
		if suivante == "":
			continue
		var p := Node3D.new()
		p.position = Vector3(sens * 32.0, 0, PlanNantes.ROUTE_Z - 3.2)
		p.rotation.y = -sens * PI * 0.5   # face aux voitures qui arrivent
		add_child(p)
		for x: float in [-1.4, 1.4]:
			Construction.cylindre(p, 0.08, 2.4, Vector3(x, 1.2, 0), Palette.METAL)
		Construction.boite(p, Vector3(3.6, 1.2, 0.1), Vector3(0, 2.8, 0), Color(0.1, 0.3, 0.75))
		_texte(p, Textes.t("route.panneau", {"ville": str(DonneesEcoles.ECOLES[suivante]["nom"])}), Vector3(0, 2.8, 0.07), 80, Color.WHITE)


## La concession et l'auto-école, construites dans hote (l'école en solo, le quartier en ligne).
func construire_concession(hote: Node3D, pos: Vector3 = CONCESSION, lacet: float = 0.0) -> void:
	# Tout est en coordonnées de la concession (posée en « pos », tournée de « lacet »).
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = lacet
	hote.add_child(h)
	Construction.boite(h, Vector3(18.0, 0.03, 6.4), Vector3(1.0, 0.0, 0), Color(0.36, 0.37, 0.41))
	var enseigne := Vector3(1.0, 0, 3.4)
	for x: float in [-4.5, 4.5]:
		Construction.cylindre(h, 0.1, 3.4, enseigne + Vector3(x, 1.7, 0), Palette.METAL)
	Construction.boite(h, Vector3(10.0, 1.1, 0.12), enseigne + Vector3(0, 3.4, 0), Palette.FOND_SOMBRE)
	var titre := _texte(h, Textes.t("concession.enseigne"), enseigne + Vector3(0, 3.4, -0.09), 96, Palette.ACCENT)
	titre.rotation.y = PI

	# Guichet de l'auto-école
	var guichet := Node3D.new()
	guichet.position = Vector3(-6.6, 0, 0)
	h.add_child(guichet)
	var visuel := Node3D.new()
	guichet.add_child(visuel)
	Construction.boite(visuel, Vector3(1.6, 1.1, 0.8), Vector3(0, 0.55, 0), Palette.ACCENT_2)
	Construction.boite(visuel, Vector3(1.8, 0.08, 1.0), Vector3(0, 1.14, 0), Palette.BOIS_CLAIR)
	Construction.collision_boite(guichet, Vector3(1.8, 1.2, 1.0), Vector3(0, 0.6, 0))
	var etiquette := _texte(guichet, Textes.t("concession.permis", {"prix": FormatNombres.argent(Equilibrage.PERMIS_PRIX)}),
		Vector3(0, 1.8, 0), 52, Color.WHITE)
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var zone := Construction.zone_interaction(guichet, Vector3(1.8, 1.4, 1.0), Vector3(0, 0.7, 0),
		Textes.t("concession.passer_permis"), 2.0, visuel)
	zone.verificateur = _verifier_permis
	zone.interaction_terminee.connect(func(_j: Node) -> void: demander_examen())

	var i := 0
	for id: String in Equilibrage.VOITURES:
		if Equilibrage.VOITURES[id].has("salon"):
			continue
		modele_expose(id, Vector3(-3.2 + i * ECART_VOITURES, 0.02, 0), h)
		i += 1


## Voiture en vente (concession de Nantes, salon de Lyon). Renvoie le visuel et sa zone.
func modele_expose(id: String, position_expo: Vector3, hote: Node3D = null) -> Dictionary:
	var stand := Node3D.new()
	stand.position = position_expo
	stand.rotation.y = PI   # face à la route
	(hote if hote != null else self).add_child(stand)
	var visuel := Node3D.new()
	stand.add_child(visuel)
	Voiture.apparence(visuel, id)
	Construction.collision_boite(stand, Vector3(2.0, 1.2, 3.7), Vector3(0, 0.7, 0))
	var prix := float(Equilibrage.VOITURES[id]["prix"])
	var etiquette := _texte(stand, "%s\n%s" % [Textes.t("voiture." + id), FormatNombres.argent(prix)], Vector3(0, 2.5, 0), 52,
		Palette.ACCENT)
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var zone := Construction.zone_interaction(stand, Vector3(2.2, 1.6, 3.9), Vector3(0, 0.8, 0),
		Textes.t("concession.choisir", {"voiture": Textes.t("voiture." + id)}), 1.5, visuel)
	zone.verificateur = _verifier_voiture.bind(id)
	zone.interaction_terminee.connect(func(_j: Node) -> void:
		if EtatJeu.garage.choisir(id):
			Effets.nombre_flottant(get_parent() as Node3D, stand.global_position + Vector3(0, 2.0, 0),
				Textes.t("concession.livree"), Palette.ARGENT, 64))
	return {"visuel": visuel, "zone": zone}


func _verifier_permis() -> String:
	if EtatJeu.garage.permis:
		return Textes.t("concession.deja_permis")
	if not Deblocages.voiture(EtatJeu.statistiques):
		return Textes.t("concession.trop_tot")
	var manque := Equilibrage.PERMIS_PRIX - EtatJeu.argent
	return Textes.t("bloque.argent", {"montant": FormatNombres.argent(manque)}) if manque > 0.0 else ""


func _verifier_voiture(id: String) -> String:
	if not EtatJeu.garage.permis:
		return Textes.t("concession.sans_permis")
	if EtatJeu.garage.active == id:
		return Textes.t("concession.deja_la")
	if EtatJeu.garage.voitures.has(id):
		return ""
	var manque := float(Equilibrage.VOITURES[id]["prix"]) - EtatJeu.argent
	return Textes.t("bloque.argent", {"montant": FormatNombres.argent(manque)}) if manque > 0.0 else ""


func _texte(parent: Node3D, texte: String, position_locale: Vector3, taille: int, couleur: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texte
	l.font = StyleJeu.police_noire
	l.font_size = taille
	l.outline_size = 14
	l.outline_modulate = Color(0.08, 0.06, 0.12, 0.9)
	l.modulate = couleur
	l.pixel_size = 0.005
	l.position = position_locale
	parent.add_child(l)
	return l
