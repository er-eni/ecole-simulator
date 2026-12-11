class_name DonneesCartes
extends RefCounted
## Cartes de promotion : une carte parmi trois tous les quelques diplômés. Elles se cumulent.
## « effet » est lu par le modèle ; « valeur » est une fraction (0.1 = 10 %), des secondes pour
## rush_duree ou des points pour satisfaction. Textes : carte.<id>.nom / carte.<id>.desc.

const COMMUNE := 0
const RARE := 1
const LEGENDAIRE := 2

const LISTE: Dictionary = {
	"tarifs": {"rarete": COMMUNE, "effet": "frais", "valeur": 0.12},
	"primes": {"rarete": COMMUNE, "effet": "primes", "valeur": 0.2},
	"baskets": {"rarete": COMMUNE, "effet": "vitesse", "valeur": 0.07},
	"flyers": {"rarete": COMMUNE, "effet": "arrivees", "valeur": 0.15},
	"onduleur": {"rarete": COMMUNE, "effet": "pannes", "valeur": 0.2},
	"poubelles": {"rarete": COMMUNE, "effet": "dechets", "valeur": 0.2},
	"doigts": {"rarete": COMMUNE, "effet": "maintien", "valeur": 0.1},
	"pedagogie": {"rarete": RARE, "effet": "xp", "valeur": 0.2},
	"influenceur": {"rarete": RARE, "effet": "linkedin", "valeur": 0.2},
	"adrenaline": {"rarete": RARE, "effet": "rush_duree", "valeur": 2.0},
	"canape": {"rarete": RARE, "effet": "satisfaction", "valeur": 8.0},
	"pause": {"rarete": RARE, "effet": "pauses", "valeur": 0.2},
	"aimant": {"rarete": RARE, "effet": "dore", "valeur": 0.25},
	"lingot": {"rarete": LEGENDAIRE, "effet": "dore_gain", "valeur": 1.0},
	"prestige": {"rarete": LEGENDAIRE, "effet": "frais", "valeur": 0.5},
	"major": {"rarete": LEGENDAIRE, "effet": "primes", "valeur": 1.0},
}
