extends Node3D
## Scène de jeu : instancie l'école active, le joueur et les couches d'interface.

const SCENE_JOUEUR := preload("res://jeu/joueur/joueur.tscn")
const SCENES_ECOLES := {
	"nantes": preload("res://jeu/ecoles/nantes/ecole_nantes.tscn"),
}

var joueur: Joueur
var ecole: Node3D
var hud: Hud
var guide: Guide


func _ready() -> void:
	# Lancement direct de la scène (F6 dans l'éditeur) : partie temporaire non sauvegardée.
	if not EtatJeu.partie_en_cours:
		EtatJeu.demarrer_partie_temporaire()

	# En ligne : ma parcelle au centre de la carte partagée ; en solo : l'ancienne carte, une seule parcelle.
	if Compte.en_ligne_actif():
		MondeJeu.regler_en_ligne(Compte.parcelle)
	else:
		MondeJeu.regler_solo()
	joueur = SCENE_JOUEUR.instantiate()
	var scene_ecole: PackedScene = SCENES_ECOLES.get(EtatJeu.ecole_actuelle, SCENES_ECOLES["nantes"])
	if MondeJeu.en_ligne:
		add_child(MondeRond.new())
	ecole = scene_ecole.instantiate()
	ecole.set("joueur", joueur)
	add_child(ecole)
	add_child(joueur)
	var chute := Chute.new()
	chute.joueur = joueur
	joueur.add_child(chute)
	var apparition := ecole.get_node_or_null("PointApparition") as Node3D
	if apparition != null:
		joueur.global_transform = apparition.global_transform
	joueur.tete.rotation.x = deg_to_rad(-8.0)

	hud = Hud.new()
	hud.joueur = joueur
	add_child(hud)
	var mini := MiniCarte.new()
	mini.joueur = joueur
	add_child(mini)
	# Téléphone [A] et contrats reçus : en solo seuls les essais locaux (capture) les utilisent, les messages restent en ligne.
	var contrats := ContratsRecus.new()
	contrats.joueur = joueur
	add_child(contrats)
	var telephone := TelephoneUI.new()
	telephone.joueur = joueur
	telephone.contrats = contrats
	add_child(telephone)
	# Mes véhicules sortis dans le monde et leur menu [G].
	var flotte := Flotte.new()
	flotte.joueur = joueur
	flotte.route = ecole.get("route") as RouteEcole
	add_child(flotte)
	var menu_vehicules := MenuVehicules.new()
	menu_vehicules.joueur = joueur
	menu_vehicules.flotte = flotte
	add_child(menu_vehicules)
	var tablette := Tablette.new()
	tablette.joueur = joueur
	add_child(tablette)
	add_child(MenuPause.new())
	var reprise := RepriseVue.new()
	reprise.joueur = joueur
	add_child(reprise)
	guide = Guide.new()
	guide.joueur = joueur
	add_child(guide)
	# Menu debug : en solo dans les builds de développement ; en ligne, réservé à l'administrateur.
	if (MondeJeu.en_ligne and Compte.est_admin) or (not MondeJeu.en_ligne and OS.is_debug_build()):
		add_child(MenuDebug.new())
	if MondeJeu.en_ligne:
		var monde := MondePartage.new()
		monde.joueur = joueur
		monde.ecole = ecole
		add_child(monde)
		mini.monde = monde
		if Compte.est_admin:
			add_child(PanneauAdmin.new())
		var ordres := OrdresAdmin.new()
		ordres.joueur = joueur
		add_child(ordres)
		var defis := DefisPetanque.new()
		defis.joueur = joueur
		defis.ecole = ecole
		add_child(defis)
		var conseillere := PnjNiveau.new()
		conseillere.joueur = joueur
		conseillere.ecole = ecole
		add_child(conseillere)

	capturer_souris()
	# Windows peut refuser la capture si la fenêtre n'a pas encore le focus : on réessaie.
	get_tree().create_timer(0.5).timeout.connect(capturer_souris)
	# Retire l'écran de chargement une fois la scène dessinée (sans effet s'il n'y en a pas). Derrière lui, on fait d'abord
	# tout voir une fois à l'affichage, pour éviter les à-coups ensuite (les outils n'ont pas d'écran : rien de tout ça).
	if EcranChargement.plein_affiche() and MondeJeu.en_ligne:
		var chauffe := Prechauffage.new()
		chauffe.scene = self
		chauffe.joueur = joueur
		add_child(chauffe)
	else:
		EcranChargement.masquer_apres_frames(get_tree())


## (Re)capture la souris pour la vue à la première personne, sauf si une interface est ouverte.
## On repasse d'abord en VISIBLE : Godot peut se croire « capturé » alors que Windows a refusé
## (fenêtre lancée en arrière-plan), et réaffecter la même valeur ne referait rien.
func capturer_souris() -> void:
	if not is_inside_tree() or get_tree().paused or Tablette.ouverte:
		return
	if joueur == null or not joueur.controles_actifs:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.mouse_mode = Parametres.mode_souris_jeu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		capturer_souris.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	# Un clic dans la fenêtre (re)capture toujours la souris (après Alt+Tab, lancement sans focus…).
	# (Le clic droit est réservé au regard « glisser » en bureau à distance.)
	if event is InputEventMouseButton and event.is_pressed() \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		capturer_souris()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
