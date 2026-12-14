class_name Limites
extends Node3D
## Le bord de la carte : une haie qu'on voit, un mur invisible qu'on ne franchit pas, et un
## filet de sécurité qui ramène quiconque tomberait quand même. La route reste ouverte aux
## extrémités (la voiture change de ville avant d'atteindre le mur). Les bords est et ouest viennent de
## MondeJeu : une seule parcelle en solo, toute la rangée de parcelles en ligne.

## Derrière les écoles en U, dont les salles d'angle vont jusqu'à z = -38.
const Z_MIN := -48.0
const Z_MAX := 58.0
const HAUTEUR_MUR := 8.0
const CHUTE_Y := -6.0

var joueur: Joueur
var route: RouteEcole


func _ready() -> void:
	# En ligne, le mur de la carte ronde est celui de MondeRond.
	if MondeJeu.en_ligne:
		return
	var longueur_z := Z_MAX - Z_MIN
	var milieu_z := (Z_MIN + Z_MAX) * 0.5
	var largeur_x := MondeJeu.bord_est - MondeJeu.bord_ouest
	var milieu_x := (MondeJeu.bord_est + MondeJeu.bord_ouest) * 0.5
	for z: float in [Z_MIN, Z_MAX]:
		Construction.collision_boite(self, Vector3(largeur_x, HAUTEUR_MUR, 1.0), Vector3(milieu_x, HAUTEUR_MUR * 0.5, z))
		_haie(Vector3(largeur_x, 1.3, 1.2), Vector3(milieu_x, 0.65, z))
	for x: float in [MondeJeu.bord_ouest, MondeJeu.bord_est]:
		Construction.collision_boite(self, Vector3(1.0, HAUTEUR_MUR, longueur_z), Vector3(x, HAUTEUR_MUR * 0.5, milieu_z))
		for bout: Array in [[Z_MIN, PlanNantes.ROUTE_Z - 2.6], [PlanNantes.ROUTE_Z + 2.6, Z_MAX]]:
			_haie(Vector3(1.2, 1.3, bout[1] - bout[0]), Vector3(x, 0.65, (bout[0] + bout[1]) * 0.5))


func _haie(taille: Vector3, centre: Vector3) -> void:
	Construction.boite(self, taille, centre, Palette.PLANTE.darkened(0.2))


func _physics_process(_delta: float) -> void:
	if joueur != null and joueur.process_mode != Node.PROCESS_MODE_DISABLED and joueur.global_position.y < CHUTE_Y:
		joueur.global_position = PlanNantes.ENTREE + Vector3(0, 0.2, 0)
		joueur.velocity = Vector3.ZERO
	var voiture: Voiture = route.voiture if route != null else null
	if voiture != null and voiture.global_position.y < CHUTE_Y:
		voiture.global_position = RouteEcole.PLACE_GAREE + Vector3(0, 0.2, 0)
		voiture.velocity = Vector3.ZERO
		voiture.vitesse = 0.0
