class_name DonneesDecor
extends RefCounted
## Thèmes de décoration de l'école (onglet École de la tablette). Textes : decor.<id>.nom.
## « prix » est payé une fois (x facteur de la ville) ; « tapis », « affiches » et « bois » colorent le décor.

const THEMES: Dictionary = {
	"classique": {"prix": 0.0, "tapis": Color(0.55, 0.2, 0.22), "affiches": [Color(0.9, 0.78, 0.35), Color(0.35, 0.55, 0.8), Color(0.85, 0.4, 0.35)], "plantes": 1},
	"nature": {"prix": 800.0, "tapis": Color(0.25, 0.5, 0.3), "affiches": [Color(0.5, 0.8, 0.45), Color(0.95, 0.85, 0.5), Color(0.3, 0.65, 0.6)], "plantes": 3},
	"moderne": {"prix": 2500.0, "tapis": Color(0.2, 0.22, 0.3), "affiches": [Color(0.95, 0.95, 0.97), Color(0.18, 0.77, 0.71), Color(1.0, 0.71, 0.15)], "plantes": 1},
	"retro": {"prix": 6000.0, "tapis": Color(0.85, 0.5, 0.18), "affiches": [Color(0.9, 0.3, 0.45), Color(0.3, 0.75, 0.85), Color(0.95, 0.8, 0.2)], "plantes": 2},
}
const ORDRE: Array[String] = ["classique", "nature", "moderne", "retro"]
