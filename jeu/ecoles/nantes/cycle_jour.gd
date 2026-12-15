class_name CycleJour
extends Node
## Fait avancer l'éclairage du monde (soleil, ciel, ambiance) selon l'heure : voir Ambiance.etat.

var env: Environment
var ciel: ProceduralSkyMaterial
var soleil: DirectionalLight3D
var _minuteur: float = 0.0


func _ready() -> void:
	appliquer(Ambiance.heure_actuelle())


func _process(delta: float) -> void:
	_minuteur -= delta
	if _minuteur <= 0.0:
		_minuteur = 0.25
		appliquer(Ambiance.heure_actuelle())


func appliquer(heure: float) -> void:
	var e := Ambiance.etat(heure)
	# Le temps (voir Meteo) : la pluie et les nuages grisent le ciel et assombrissent le soleil, le brouillard épaissit la brume.
	var temps := MeteoCiel.actuelle
	var pluie := float(temps["pluie"])
	var brume := float(temps["brouillard"])
	var gris := clampf(pluie * 0.75 + float(temps["nuage"]) * 0.25, 0.0, 0.85)
	var teinte := Color(0.62, 0.66, 0.72) * clampf(float(e["energie"]), 0.12, 1.0)
	var energie := float(e["energie"]) * Ambiance.SOLEIL_ENERGIE * Ambiance.facteur_soleil() * (1.0 - 0.6 * pluie - 0.3 * brume)
	soleil.light_energy = energie
	soleil.visible = energie > 0.005
	soleil.light_color = e["soleil"]
	soleil.rotation_degrees.x = -maxf(float(e["hauteur"]), 4.0)
	var haut: Color = (e["ciel_haut"] as Color).lerp(teinte, gris)
	var horizon: Color = (e["horizon"] as Color).lerp(teinte.lightened(0.1), maxf(gris, brume))
	ciel.sky_top_color = haut
	ciel.sky_horizon_color = horizon
	ciel.ground_horizon_color = horizon
	ciel.ground_bottom_color = horizon.darkened(0.7)
	env.ambient_light_color = e["ambiante"]
	env.ambient_light_energy = Ambiance.AMBIANTE_ENERGIE * float(e["ambiante_facteur"]) * Ambiance.facteur_rendu() * (1.0 - 0.25 * pluie)
	env.fog_light_color = horizon.lerp(Ambiance.BRUME, 0.4)
	env.fog_density = Ambiance.BRUME_DENSITE * (1.0 + 12.0 * brume + 3.0 * pluie)
	Construction.eclairer_verres(haut, horizon, clampf(float(e["energie"]), 0.0, 1.0))
