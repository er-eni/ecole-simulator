class_name MondePartage
extends Node3D
## La carte partagée vue depuis ma parcelle : les parcelles des autres joueurs (façade et panneau), les
## autres joueurs qui se déplacent, et l'envoi de ma propre position. Les coordonnées de ma scène ne changent
## pas (voir MondeJeu) : seules les parcelles et les joueurs des autres sont décalés.

var joueur: Joueur
## Scène de mon école (pour savoir si je conduis et où est mon point d'apparition).
var ecole: Node3D

var _parcelles: Dictionary = {}      # numéro de parcelle -> {noeud: Node3D, entree: Dictionary}
var _visites: VisitesEcoles
var _panneau_moi: Node3D
var _entree_moi: Dictionary = {}
var _distants: Dictionary = {}       # nom -> {racine, perso, voiture, id_voiture, cible, cap, nom_affiche}
var _depuis_envoi: float = 0.0
var _derniere_position: Vector3 = Vector3.INF
var _dernier_cap: float = 0.0
var _derniere_voiture: String = ""
var _dernier_objet: String = ""
var _liste: Label
var _protection: Label
## Joueur contre joueur : temps d'assommage restant (0 : debout), écran affiché, date du dernier coup par joueur.
var _assomme_reste: float = 0.0
var _ecran_assomme: EcranAssomme
var _dernier_coup: Dictionary = {}   # nom -> instant (ms) du dernier coup de voiture signalé


func _ready() -> void:
	add_to_group("monde_partage")
	Compte.pvp_assomme.connect(_sur_assomme)
	Compte.parcelles_changees.connect(actualiser_parcelles)
	Compte.joueurs_recus.connect(_sur_joueurs)
	Reseau.etat_change.connect(_sur_etat_reseau)
	_construire_interface()
	actualiser_parcelles()
	_visites = VisitesEcoles.new()
	_visites.monde = self
	add_child(_visites)


func _exit_tree() -> void:
	if Compte.pvp_assomme.is_connected(_sur_assomme):
		Compte.pvp_assomme.disconnect(_sur_assomme)
	if Compte.parcelles_changees.is_connected(actualiser_parcelles):
		Compte.parcelles_changees.disconnect(actualiser_parcelles)
	if Compte.joueurs_recus.is_connected(_sur_joueurs):
		Compte.joueurs_recus.disconnect(_sur_joueurs)
	if Reseau.etat_change.is_connected(_sur_etat_reseau):
		Reseau.etat_change.disconnect(_sur_etat_reseau)


func _construire_interface() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 9
	add_child(couche)
	_liste = StyleJeu.label("", 22, Palette.TEXTE_DOUX)
	_liste.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_liste.anchor_left = 1.0
	_liste.anchor_right = 1.0
	_liste.anchor_top = 1.0
	_liste.anchor_bottom = 1.0
	_liste.offset_left = -520.0
	_liste.offset_right = -16.0
	_liste.offset_top = -84.0
	_liste.offset_bottom = -12.0
	_liste.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_liste.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_liste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_liste.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12, 0.95))
	_liste.add_theme_constant_override("outline_size", 5)
	_liste.add_theme_color_override("font_color", Color.WHITE)
	couche.add_child(_liste)
	_protection = StyleJeu.label("", 28, Color(0.55, 0.9, 1.0), true)
	_protection.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_protection.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_protection.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_protection.offset_top = 84.0
	_protection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_protection.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.2, 0.95))
	_protection.add_theme_constant_override("outline_size", 6)
	couche.add_child(_protection)


# ----- Parcelles -----

func _entree(parcelle: int) -> Dictionary:
	for e: Dictionary in Compte.parcelles:
		if int(e["p"]) == parcelle:
			return e
	return {}


## Reconstruit les parcelles dont le panneau a changé (propriétaire, école, présence) et le texte « En ligne ».
func actualiser_parcelles() -> void:
	for p in DonneesReseau.NB_PARCELLES:
		var entree := _entree(p)
		if p == MondeJeu.ma_parcelle:
			if _panneau_moi == null or entree != _entree_moi:
				if _panneau_moi != null:
					_panneau_moi.queue_free()
				_entree_moi = entree
				_panneau_moi = ParcelleDistante.panneau(self, entree)
			continue
		var existante: Dictionary = _parcelles.get(p, {})
		if not existante.is_empty():
			var avant: Dictionary = existante["entree"]
			if avant == entree:
				continue
			var meme_ecole: bool = avant.get("nom") == entree.get("nom") and avant.get("ecole") == entree.get("ecole") \
				and avant.get("lac", false) == entree.get("lac", false)
			# Même école, ou je suis en train de la visiter : on ne reconstruit pas les murs autour de moi.
			if meme_ecole or (_visites != null and _visites.parcelle_chargee() == p):
				ParcelleDistante.changer_panneau(existante["noeud"], entree)
				if meme_ecole:
					existante["entree"] = entree
				continue
			(existante["noeud"] as Node3D).queue_free()
		_parcelles[p] = {"noeud": ParcelleDistante.construire(self, p, entree), "entree": entree}
	_actualiser_liste()


## Le décor de la parcelle n° p (null pour la mienne).
func noeud_parcelle(p: int) -> Node3D:
	var d: Dictionary = _parcelles.get(p, {})
	return null if d.is_empty() else d["noeud"] as Node3D


## L'école d'un autre joueur la plus proche de ce point, à moins de portee mètres, ou -1.
func parcelle_occupee_proche(point: Vector3, portee: float) -> int:
	var meilleure := -1
	for p: int in _parcelles:
		var d: Dictionary = _parcelles[p]
		var nom := str((d["entree"] as Dictionary).get("nom", ""))
		if nom == "" or nom == Compte.nom:
			continue
		var distance := point.distance_to((d["noeud"] as Node3D).global_position)
		if distance < portee:
			portee = distance
			meilleure = p
	return meilleure


func _actualiser_liste() -> void:
	var noms: Array[String] = []
	for e: Dictionary in Compte.parcelles:
		if bool(e["en_ligne"]) and str(e["nom"]) != Compte.nom:
			noms.append(str(e["nom"]))
	var texte := Textes.t("monde.en_ligne", {"noms": ", ".join(noms)}) if not noms.is_empty() else Textes.t("monde.seul")
	_liste.text = texte + "\n" + Textes.t("monde.retour", {"touche": Parametres.nom_touche("parcelle")})


# ----- Joueur contre joueur -----

## Les autres joueurs, pour les tirs : [{nom, pieds}] (position des pieds, ou de la voiture).
## Positions (repère du monde) des autres joueurs, pour la mini-carte.
func positions_distantes() -> Array[Vector3]:
	var liste: Array[Vector3] = []
	for nom: String in _distants:
		liste.append(MondeJeu.vers_monde(((_distants[nom] as Dictionary)["racine"] as Node3D).global_position))
	return liste


func cibles_tir() -> Array[Dictionary]:
	var cibles: Array[Dictionary] = []
	for nom: String in _distants:
		cibles.append({"nom": nom, "pieds": ((_distants[nom] as Dictionary)["racine"] as Node3D).global_position})
	return cibles


func est_assomme() -> bool:
	return _assomme_reste > 0.0


func _physics_process(_delta: float) -> void:
	_chercher_ecrases()


## Au volant, un joueur à pied touché par ma voiture est assommé : je le signale, le serveur vérifie et le prévient.
func _chercher_ecrases() -> void:
	var voiture := _voiture()
	if voiture == null or est_assomme() or absf(voiture.vitesse) < Equilibrage.ECRASE_VITESSE_MIN:
		return
	if MondeJeu.distance_centre(voiture.global_position) > Balistique.rayon_libre():
		return   # les écoles sont à l'abri
	var maintenant := Time.get_ticks_msec()
	for nom: String in _distants:
		var d: Dictionary = _distants[nom]
		if str(d["id_voiture"]) != "":
			continue
		var pieds := (d["racine"] as Node3D).global_position
		if Choc.touche(voiture.global_position, voiture.global_transform.basis.z, pieds) \
				and maintenant - int(_dernier_coup.get(nom, -100000)) > 1200:
			_dernier_coup[nom] = maintenant
			Compte.envoyer_pvp(nom, "voiture")


## Un autre joueur m'a écrasé ou tiré dessus : je descends de voiture, je ne bouge plus pendant quelques secondes.
func _sur_assomme(par: String, mode: String, duree_s: float) -> void:
	if joueur == null or est_assomme():
		return
	var route: Variant = ecole.get("route")
	if route is RouteEcole:
		var r := route as RouteEcole
		if r.circuit != null or r.rond_point != null:
			return   # sur la piste ou à l'examen : on ne dérange pas
		if r.conduit():
			r.voiture.arreter_conduite()
	_assomme_reste = duree_s
	joueur.liberer_cible()
	joueur.controles_actifs = false
	if _ecran_assomme != null:
		_ecran_assomme.queue_free()
	_ecran_assomme = EcranAssomme.new()
	add_child(_ecran_assomme)
	_ecran_assomme.montrer(par, mode, duree_s)


## Je me suis écrasé au sol (chute sans parachute, aéronef écrasé) : même écran et même durée qu'une voiture, mais personne à nommer.
func chute_violente() -> void:
	_sur_assomme("", "chute", DonneesReseau.PVP_ASSOMME_S)


## Un événement du téléphone (tueur à gages) m'a touché : même écran et même durée qu'une voiture, mais personne à nommer.
func assomme_par_contrat() -> void:
	_sur_assomme("", "tueur", DonneesReseau.PVP_ASSOMME_S)


func _avancer_assommage(delta: float) -> void:
	var reste := Compte.protege_reste()
	_protection.visible = reste > 0.0
	if reste > 0.0:
		_protection.text = Textes.t("pvp.protege", {"secondes": ceili(reste)})
	if _assomme_reste <= 0.0:
		return
	_assomme_reste -= delta
	if joueur != null:
		joueur.controles_actifs = false   # une fenêtre qui se ferme ne doit pas me réveiller
		joueur.velocity = Vector3(0.0, joueur.velocity.y, 0.0)
	if _assomme_reste <= 0.0 and joueur != null:
		_assomme_reste = 0.0
		joueur.controles_actifs = true


# ----- Moi : retour à la parcelle, envoi de ma position -----

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("parcelle"):
		_retour_parcelle()


## Téléporte à l'entrée de mon école (à pied seulement : on ne quitte pas une voiture en marche).
func _retour_parcelle() -> void:
	if joueur == null or not joueur.controles_actifs or _conduit():
		return
	var apparition := ecole.get_node_or_null("PointApparition") as Node3D
	if apparition != null:
		joueur.global_transform = apparition.global_transform
		joueur.velocity = Vector3.ZERO


func _voiture() -> Voiture:
	var route: Variant = ecole.get("route")
	if route is RouteEcole and (route as RouteEcole).conduit():
		return (route as RouteEcole).voiture
	return null


func _conduit() -> bool:
	return _voiture() != null


func _sur_etat_reseau(_etat: int) -> void:
	# Après une reconnexion le serveur ne me connaît plus : on renvoie la position même si elle n'a pas changé.
	_derniere_position = Vector3.INF


func _process(delta: float) -> void:
	_avancer_assommage(delta)
	_depuis_envoi += delta
	if _depuis_envoi >= DonneesReseau.ENVOI_POSITION_S:
		_depuis_envoi = 0.0
		_envoyer_position()
	_deplacer_distants(delta)


func _envoyer_position() -> void:
	if joueur == null or Reseau.etat != Reseau.Etat.CONNECTE or Compte.etat != Compte.Etat.CONNECTE:
		return
	var voiture := _voiture()
	var avion := Aeronef.actif
	var position_locale: Vector3 = avion.global_position if avion != null else (voiture.global_position if voiture != null else joueur.global_position)
	var cap: float = avion.rotation.y if avion != null else (voiture.rotation.y if voiture != null else joueur.rotation.y)
	var id_voiture: String = ("air_" + avion.id) if avion != null else (voiture.id if voiture != null else "")
	var objets := get_tree().get_first_node_in_group("objets_en_main") as ObjetsEnMain
	var objet: String = objets.en_main() if objets != null and voiture == null and avion == null else ""
	if position_locale.distance_to(_derniere_position) < 0.02 and absf(angle_difference(cap, _dernier_cap)) < 0.01 \
			and id_voiture == _derniere_voiture and objet == _dernier_objet:
		return
	_dernier_objet = objet
	_derniere_position = position_locale
	_dernier_cap = cap
	_derniere_voiture = id_voiture
	var monde := MondeJeu.vers_monde(position_locale)
	Reseau.envoyer(Protocole.message_position(monde.x, monde.y, monde.z, MondeJeu.cap_vers_monde(cap), id_voiture, objet))


# ----- Les autres joueurs -----

func _sur_joueurs(liste: Array) -> void:
	var presents: Dictionary = {}
	for e: Dictionary in liste:
		var nom := str(e["nom"])
		if nom == Compte.nom:
			continue
		presents[nom] = true
		var cible := MondeJeu.vers_local(Vector3(float(e["x"]), float(e["y"]), float(e["z"])))
		if not _distants.has(nom):
			_distants[nom] = _creer_distant(nom, cible)
		var d: Dictionary = _distants[nom]
		d["cible"] = cible
		d["cap"] = MondeJeu.cap_vers_local(float(e["r"]))
		_regler_voiture(d, str(e["v"]))
		_regler_objet(d, str(e.get("o", "")))
		VisuelJoueur.regler(d, int(e.get("e", 0)))
	for nom: String in _distants.keys():
		if not presents.has(nom):
			(_distants[nom]["racine"] as Node3D).queue_free()
			_distants.erase(nom)


func _creer_distant(nom: String, position_depart: Vector3) -> Dictionary:
	var racine := Node3D.new()
	add_child(racine)
	racine.global_position = position_depart
	var modeles := Modeles.PERSONNAGES
	var perso := Personnage.creer(racine, position_depart, modeles[absi(nom.hash()) % modeles.size()])
	perso.rotation.y = PI   # le modèle regarde vers +Z, le cap envoyé est celui d'un joueur (vers -Z à 0)
	perso.position = Vector3.ZERO
	var etiquette := Label3D.new()
	etiquette.text = nom
	etiquette.font = StyleJeu.police_noire
	etiquette.font_size = 72
	etiquette.outline_size = 20
	etiquette.outline_modulate = Color(0.08, 0.06, 0.12, 0.95)
	etiquette.modulate = Palette.ACCENT
	etiquette.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiquette.pixel_size = 0.004
	etiquette.position = Vector3(0.0, Personnage.HAUTEUR + 0.45, 0.0)
	racine.add_child(etiquette)
	return {"racine": racine, "perso": perso, "voiture": null, "id_voiture": "", "cible": position_depart, "cap": 0.0,
		"etiquette": etiquette}


## À pied : le personnage ; en voiture : sa voiture, avec le nom au-dessus.
func _regler_voiture(d: Dictionary, id_voiture: String) -> void:
	var aerien := id_voiture.begins_with("air_") and Equilibrage.AERONEFS.has(id_voiture.substr(4))
	if not aerien and not Equilibrage.VOITURES.has(id_voiture):
		id_voiture = ""
	if d["id_voiture"] == id_voiture:
		return
	d["id_voiture"] = id_voiture
	if d["voiture"] != null:
		(d["voiture"] as Node3D).queue_free()
		d["voiture"] = null
	var perso := d["perso"] as Personnage
	perso.visible = id_voiture == ""
	if id_voiture != "":
		var visuel := Node3D.new()
		(d["racine"] as Node3D).add_child(visuel)
		if aerien:
			ModelesAeronefs.construire(visuel, id_voiture.substr(4))
		else:
			Voiture.apparence(visuel, id_voiture)
		d["voiture"] = visuel
		(d["etiquette"] as Label3D).position.y = 2.4 if not aerien else 6.0 + float(DonneesAeroport.ENVERGURES[id_voiture.substr(4)]) * 0.15
	else:
		(d["etiquette"] as Label3D).position.y = Personnage.HAUTEUR + 0.45


## Ce que l'autre joueur tient (arme, canne à pêche) ou chevauche (trottinette, chariot).
func _regler_objet(d: Dictionary, objet: String) -> void:
	if str(d.get("objet", "")) == objet:
		return
	d["objet"] = objet
	var ancien: Variant = d.get("objet_visuel")
	if ancien is Node3D and is_instance_valid(ancien):
		(ancien as Node3D).queue_free()
	d["objet_visuel"] = VisuelJoueur.objet(d["racine"] as Node3D, objet)


## Rapproche chaque joueur distant de sa dernière position connue (les positions arrivent 10 fois par seconde).
func _deplacer_distants(delta: float) -> void:
	var poids := 1.0 - exp(-DonneesReseau.LISSAGE_DISTANT * delta)
	for nom: String in _distants:
		var d: Dictionary = _distants[nom]
		var racine := d["racine"] as Node3D
		var cible: Vector3 = d["cible"]
		var avant := racine.global_position
		if avant.distance_to(cible) > DonneesReseau.SAUT_DISTANT_M:
			racine.global_position = cible
		else:
			racine.global_position = avant.lerp(cible, poids)
		racine.rotation.y = lerp_angle(racine.rotation.y, float(d["cap"]), poids)
		var vitesse := (racine.global_position - avant).length() / maxf(delta, 0.0001)
		var perso := d["perso"] as Personnage
		if not bool(d.get("assomme", false)):
			perso.animation_repos = "sprint" if vitesse > Equilibrage.PNJ_VITESSE_MARCHE * 2.2 \
				else ("walk" if vitesse > 0.4 else "idle")
		VisuelJoueur.animer(d, Time.get_ticks_msec() / 1000.0)
