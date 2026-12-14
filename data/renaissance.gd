class_name DonneesRenaissance
extends RefCounted
## Boosts de renaissance, achetés avec les points gagnés en renaissant.
## Textes : renaissance.<id>.nom / renaissance.<id>.desc. « valeur » est l'effet par niveau.
## Les maisons (en ligne) ne sont jamais touchées : elles sont hors de la partie solo.

const BOOSTS: Dictionary = {
	"frais": {"effet": "frais", "valeur": 0.10, "niveau_max": 20, "prix": [1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10]},
	"depart": {"effet": "depart", "valeur": 2000.0, "niveau_max": 5, "prix": [1, 2, 3, 4, 5]},
	"secretaire": {"effet": "secretaire", "valeur": 1.0, "niveau_max": 1, "prix": [3]},
	"montee": {"effet": "montee", "valeur": 0.10, "niveau_max": 5, "prix": [2, 3, 4, 5, 6]},
}
const ORDRE: Array[String] = ["frais", "depart", "secretaire", "montee"]
