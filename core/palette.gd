class_name Palette
extends RefCounted
## Couleurs de la direction artistique : chaudes, saturées, lisibles (cf. GDD §3).

# --- Interface ---
const FOND_SOMBRE := Color(0.106, 0.125, 0.2, 1.0)
const PANNEAU := Color(0.106, 0.125, 0.2, 0.92)
const PANNEAU_CLAIR := Color(0.169, 0.196, 0.322, 1.0)
const PANNEAU_SURVOL := Color(0.227, 0.267, 0.439, 1.0)
const ACCENT := Color(1.0, 0.714, 0.153, 1.0)        # jaune-orangé
const ACCENT_2 := Color(0.18, 0.769, 0.714, 1.0)     # turquoise
const ARGENT := Color(0.478, 0.898, 0.51, 1.0)       # vert « billet »
const ELEVE := Color(0.373, 0.659, 1.0, 1.0)         # bleu élève
const TEXTE := Color(0.957, 0.945, 0.918, 1.0)
const TEXTE_DOUX := Color(0.722, 0.741, 0.839, 1.0)
const DANGER := Color(0.937, 0.278, 0.435, 1.0)

# --- Monde 3D ---
const MUR := Color(0.925, 0.886, 0.8, 1.0)
const MUR_BAS := Color(0.31, 0.565, 0.737, 1.0)      # soubassement bleu
const SOL := Color(0.788, 0.553, 0.353, 1.0)         # parquet chaud
const PLAFOND := Color(0.961, 0.945, 0.91, 1.0)
const BOIS := Color(0.71, 0.475, 0.29, 1.0)
const BOIS_CLAIR := Color(0.871, 0.69, 0.478, 1.0)
const METAL := Color(0.29, 0.314, 0.439, 1.0)
const ECRAN := Color(0.4, 0.85, 1.0, 1.0)
const PLANTE := Color(0.341, 0.71, 0.373, 1.0)
const FENETRE := Color(0.7, 0.88, 1.0, 1.0)

## Couleurs de vêtements pour les élèves (tirées au hasard).
const TENUES: Array[Color] = [
	Color(0.937, 0.278, 0.435), Color(0.18, 0.769, 0.714), Color(1.0, 0.714, 0.153),
	Color(0.373, 0.659, 1.0), Color(0.62, 0.42, 0.9), Color(0.478, 0.898, 0.51),
]
const PEAUX: Array[Color] = [
	Color(0.98, 0.83, 0.69), Color(0.87, 0.67, 0.5), Color(0.65, 0.45, 0.3), Color(0.45, 0.3, 0.2),
]
