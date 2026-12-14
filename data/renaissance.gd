class_name DonneesRenaissance
extends RefCounted
## Boosts de renaissance, achetés avec les points gagnés en renaissant.
## Textes : renaissance.<id>.nom / renaissance.<id>.desc. « valeur » est l'effet par niveau.
## « des » : renaissance à partir de laquelle le boost s'ouvre ; « par » : niveaux de plus ouverts à chaque
## renaissance. On ne peut donc pas tout acheter d'un coup, même avec beaucoup de points.
## Les maisons (en ligne) ne sont jamais touchées : elles sont hors de la partie solo.

const BOOSTS: Dictionary = {
	# Débloque le lac derrière l'école, sa cabane de pêche et les poissons à collectionner.
	"lac": {"effet": "lac", "valeur": 1.0, "niveau_max": 1, "des": 1, "par": 1, "prix": [1]},
	"frais": {"effet": "frais", "valeur": 0.10, "niveau_max": 20, "des": 1, "par": 2,
		"prix": [1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10]},
	"depart": {"effet": "depart", "valeur": 2000.0, "niveau_max": 5, "des": 1, "par": 1, "prix": [1, 2, 3, 4, 5]},
	"primes": {"effet": "primes", "valeur": 0.15, "niveau_max": 5, "des": 1, "par": 1, "prix": [1, 2, 3, 4, 5]},
	"secretaire": {"effet": "secretaire", "valeur": 1.0, "niveau_max": 1, "des": 2, "par": 1, "prix": [3]},
	"montee": {"effet": "montee", "valeur": 0.10, "niveau_max": 5, "des": 2, "par": 1, "prix": [2, 3, 4, 5, 6]},
	"arrivees": {"effet": "arrivees", "valeur": 0.10, "niveau_max": 5, "des": 2, "par": 1, "prix": [1, 2, 3, 4, 5]},
	"vitesse": {"effet": "vitesse", "valeur": 0.06, "niveau_max": 4, "des": 3, "par": 1, "prix": [2, 3, 4, 5]},
	"postes": {"effet": "postes", "valeur": 2.0, "niveau_max": 3, "des": 3, "par": 1, "prix": [2, 4, 6]},
}
const ORDRE: Array[String] = ["lac", "frais", "depart", "primes", "secretaire", "montee", "arrivees", "vitesse", "postes"]
## Effets lus directement par l'école et le joueur (avec les cartes) ; les autres ont leur propre fonction.
const EFFETS_MODELE: Array[String] = ["primes", "arrivees", "vitesse"]
