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
	var energie := float(e["energie"]) * Ambiance.SOLEIL_ENERGIE * Ambiance.facteur_soleil()
	soleil.light_energy = energie
	soleil.visible = energie > 0.005
	soleil.light_color = e["soleil"]
	soleil.rotation_degrees.x = -maxf(float(e["hauteur"]), 4.0)
	ciel.sky_top_color = e["ciel_haut"]
	ciel.sky_horizon_color = e["horizon"]
	ciel.ground_horizon_color = e["horizon"]
	ciel.ground_bottom_color = (e["horizon"] as Color).darkened(0.7)
	env.ambient_light_color = e["ambiante"]
	env.ambient_light_energy = Ambiance.AMBIANTE_ENERGIE * float(e["ambiante_facteur"]) * Ambiance.facteur_rendu()
	env.fog_light_color = (e["horizon"] as Color).lerp(Ambiance.BRUME, 0.4)
	Construction.eclairer_verres(e["ciel_haut"], e["horizon"], clampf(float(e["energie"]), 0.0, 1.0))
