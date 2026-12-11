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


static func facteur_rendu() -> float:
	return FACTEUR_WEB if _web() else 1.0


static func facteur_soleil() -> float:
	return FACTEUR_WEB_SOLEIL if _web() else 1.0


static func _web() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"
