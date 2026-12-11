class_name CourseEnLigne
extends RefCounted
## Règles pures de la course à plusieurs sur le circuit : prime du podium et grille de départ.

## Prime (en argent) d'un pilote classé « rang » (1 = vainqueur) parmi « arrives » pilotes arrivés.
## Rien en dessous de COURSE_PILOTES_PRIME_MINI pilotes arrivés : deux comptes ne se passent pas la prime.
static func prime(rang: int, arrives: int, revenu_de_base: float) -> float:
	if rang < 1 or rang > 3 or arrives < Equilibrage.COURSE_PILOTES_PRIME_MINI:
		return 0.0
	var base := roundf(maxf(Equilibrage.COURSE_PRIME_MINI, revenu_de_base * Equilibrage.COURSE_PRIME_S))
	return base * float(4 - rang)


## Place sur la grille de départ (i = 0 pour le premier) : décalage par rapport à la ligne, le long du tracé
## (négatif = derrière la ligne) et sur le côté. Deux voitures par rangée.
static func place_grille(i: int) -> Vector2:
	var rangee := i / 2
	return Vector2(-9.0 - 4.0 * rangee, -2.0 if i % 2 == 0 else 2.0)


## Mon rang et le nombre d'arrivés dans un classement lu par Protocole.lire_classement.
static func rang_de(classement: Array[Dictionary], nom: String) -> Dictionary:
	var arrives := 0
	var rang := 0
	for c: Dictionary in classement:
		if int(c["rang"]) > 0:
			arrives += 1
			if str(c["nom"]) == nom:
				rang = int(c["rang"])
	return {"rang": rang, "arrives": arrives}