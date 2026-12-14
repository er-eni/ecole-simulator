class_name Ambiance
extends RefCounted
## Éclairage du monde : une fin d'après-midi. Soleil bas et chaud, ombres bleutées, brume légère.
## Tout se règle ici ; pour une image plus claire ou plus sombre, commencer par EXPOSITION.

const EXPOSITION: float = 0.95

const CIEL_HAUT := Color(0.2, 0.33, 0.6)
const CIEL_HORIZON := Color(0.93, 0.67, 0.5)
const CIEL_SOL := Color(0.24, 0.26, 0.28)

## Lumière ambiante : ce que reçoivent les zones à l'ombre.
const AMBIANTE := Color(0.77, 0.75, 0.8)
const AMBIANTE_ENERGIE: float = 0.36

const SOLEIL := Color(1.0, 0.8, 0.58)
const SOLEIL_ENERGIE: float = 0.72
## Hauteur (négative vers le sol) et orientation du soleil, en degrés.
const SOLEIL_ANGLE := Vector3(-34.0, 38.0, 0.0)

const BRUME := Color(0.8, 0.63, 0.57)
const BRUME_DENSITE: float = 0.005

## Plafonniers de l'école : salle ouverte, salle fermée.
const LAMPE := Color(1.0, 0.8, 0.52)
const LAMPE_ENERGIE: float = 1.0
const LAMPE_ETEINTE: float = 0.08

## La version web (rendu Compatibilité) éclaire plus fort : on atténue d'autant.
## Le soleil sature le plus : il est atténué davantage que le reste.
const FACTEUR_WEB: float = 0.9
const FACTEUR_WEB_SOLEIL: float = 0.28


## Cycle jour/nuit : un jour dure DUREE_JOUR_S secondes réelles, sur l'horloge de l'ordinateur (donc la même heure pour
## tous les joueurs en ligne). Les constantes ci-dessus sont l'éclairage de 17 h 30 ; les autres heures en dérivent.
const DUREE_JOUR_S: float = 1200.0
## Heure imposée (captures, tests) ; négatif = horloge réelle.
static var heure_forcee: float = -1.0

## Points du cycle : heure, hauteur du soleil (degrés), facteur d'énergie du soleil, couleur du soleil,
## ciel en haut, ciel à l'horizon, facteur d'ambiante, couleur ambiante.
const CYCLE: Array = [
	[0.0, -10.0, 0.0, Color(0.5, 0.6, 1.0), Color(0.02, 0.04, 0.1), Color(0.06, 0.08, 0.17), 0.4, Color(0.4, 0.46, 0.8)],
	[5.5, -8.0, 0.0, Color(0.5, 0.6, 1.0), Color(0.04, 0.07, 0.16), Color(0.12, 0.13, 0.25), 0.45, Color(0.45, 0.5, 0.8)],
	[7.0, 8.0, 0.6, Color(1.0, 0.62, 0.4), Color(0.28, 0.38, 0.62), Color(0.98, 0.62, 0.45), 0.9, Color(0.8, 0.72, 0.78)],
	[10.0, 45.0, 1.15, Color(1.0, 0.95, 0.85), Color(0.2, 0.42, 0.78), Color(0.72, 0.82, 0.92), 1.1, Color(0.78, 0.82, 0.9)],
	[14.0, 60.0, 1.2, Color(1.0, 0.96, 0.88), Color(0.18, 0.4, 0.8), Color(0.74, 0.84, 0.94), 1.1, Color(0.78, 0.82, 0.9)],
	[17.5, 34.0, 1.0, SOLEIL, CIEL_HAUT, CIEL_HORIZON, 1.0, AMBIANTE],
	[19.5, 6.0, 0.55, Color(1.0, 0.5, 0.3), Color(0.22, 0.22, 0.45), Color(0.95, 0.45, 0.35), 0.8, Color(0.7, 0.6, 0.72)],
	[21.0, -8.0, 0.0, Color(0.5, 0.6, 1.0), Color(0.05, 0.07, 0.18), Color(0.2, 0.15, 0.3), 0.5, Color(0.45, 0.5, 0.8)],
	[24.0, -10.0, 0.0, Color(0.5, 0.6, 1.0), Color(0.02, 0.04, 0.1), Color(0.06, 0.08, 0.17), 0.4, Color(0.4, 0.46, 0.8)],
]


## Heure du jour (0 à 24).
static func heure_actuelle() -> float:
	if heure_forcee >= 0.0:
		return heure_forcee
	return fmod(Time.get_unix_time_from_system(), DUREE_JOUR_S) / DUREE_JOUR_S * 24.0


## Éclairage à l'heure donnée : {hauteur, energie, soleil, ciel_haut, horizon, ambiante_facteur, ambiante}.
static func etat(heure: float) -> Dictionary:
	var h := fposmod(heure, 24.0)
	var i := 0
	while i < CYCLE.size() - 2 and h >= float(CYCLE[i + 1][0]):
		i += 1
	var a: Array = CYCLE[i]
	var b: Array = CYCLE[i + 1]
	var t := clampf((h - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	return {
		"hauteur": lerpf(a[1], b[1], t), "energie": lerpf(a[2], b[2], t), "soleil": (a[3] as Color).lerp(b[3], t),
		"ciel_haut": (a[4] as Color).lerp(b[4], t), "horizon": (a[5] as Color).lerp(b[5], t),
		"ambiante_facteur": lerpf(a[6], b[6], t), "ambiante": (a[7] as Color).lerp(b[7], t),
	}


static func nuit(heure: float) -> bool:
	return float(etat(heure)["energie"]) <= 0.01


static func facteur_rendu() -> float:
	return FACTEUR_WEB if _web() else 1.0


static func facteur_soleil() -> float:
	return FACTEUR_WEB_SOLEIL if _web() else 1.0


static func _web() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"
