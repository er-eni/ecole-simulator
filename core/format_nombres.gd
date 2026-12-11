class_name FormatNombres
extends RefCounted
## Formatage des nombres à la française (cf. GDD §6.3) :
##   12 450 € · 1,2 k · 3,4 M · 5,6 Md · puis notation scientifique 1,2e15.

## Espace insécable (séparateur de milliers et avant les unités).
const ESPACE := " "
const SEUIL_COMPLET := 100_000.0
const SEUIL_SCIENTIFIQUE := 1e15
const UNITES: Array = [[1e9, "Md"], [1e6, "M"], [1e3, "k"]]


## Entier avec séparateurs de milliers : 1234567 -> « 1 234 567 ». Arrondi vers zéro.
static func entier(n: float) -> String:
	var negatif := n < 0.0
	var chiffres := String.num_int64(int(floor(absf(n))))
	var resultat := ""
	var compte := 0
	for i in range(chiffres.length() - 1, -1, -1):
		resultat = chiffres[i] + resultat
		compte += 1
		if compte % 3 == 0 and i > 0:
			resultat = ESPACE + resultat
	return ("-" + resultat) if negatif and resultat != "0" else resultat


## Format « lisible » : complet sous 100 000, abrégé au-delà.
static func formater(n: float) -> String:
	if absf(n) < SEUIL_COMPLET:
		return entier(n)
	return compact(n)


## Format toujours abrégé dès 1 000 (pour les petits espaces : « 1,2 k »).
static func compact(n: float) -> String:
	var a := absf(n)
	var signe := "-" if n < 0.0 and a >= 1.0 else ""
	if a < 1000.0:
		return signe + entier(a)
	if a >= SEUIL_SCIENTIFIQUE:
		return signe + scientifique(a)
	for u: Array in UNITES:
		var valeur_unite: float = u[0]
		if a >= valeur_unite:
			return signe + _decimale(a / valeur_unite) + ESPACE + str(u[1])
	return signe + entier(a)


## Notation scientifique à la française : 1,2e15.
static func scientifique(n: float) -> String:
	var a := absf(n)
	var exposant := int(floor(log(a) / log(10.0)))
	var mantisse := a / pow(10.0, exposant)
	# Corrige l'imprécision des flottants (ex. 1e100 vu comme 9,99…e99).
	if mantisse >= 10.0 - 1e-9:
		mantisse /= 10.0
		exposant += 1
	elif mantisse < 1.0 - 1e-9:
		mantisse *= 10.0
		exposant -= 1
	mantisse = clampf(mantisse, 1.0, 9.99)
	return ("-" if n < 0.0 else "") + _decimale(mantisse) + "e" + str(exposant)


## Une décimale sous 100 (tronquée, virgule française), entier au-delà ; « ,0 » supprimé.
static func _decimale(v: float) -> String:
	if v >= 100.0:
		return entier(v)
	var dixiemes := int(floor(v * 10.0 + 1e-9))
	var ent := dixiemes / 10
	var dec := dixiemes % 10
	if dec == 0:
		return str(ent)
	return "%d,%d" % [ent, dec]


## Montant en euros : « 12 450 € ».
static func argent(n: float) -> String:
	return formater(n) + ESPACE + "€"


## Revenu par seconde : avec une décimale sous 100 € pour ne pas afficher « 0 € » à tort.
static func revenu(n: float) -> String:
	if absf(n) >= 100.0:
		return argent_compact(n)
	return _decimale(maxf(n, 0.0)) + ESPACE + "€"


## Montant en euros, toujours abrégé : « 1,2 k€ ».
static func argent_compact(n: float) -> String:
	var texte := compact(n)
	if absf(n) >= 1000.0 and absf(n) < SEUIL_SCIENTIFIQUE:
		return texte + "€"
	return texte + ESPACE + "€"


## Durée lisible : « 45 s », « 2 min 05 s », « 3 h 07 min ».
static func duree(secondes: float) -> String:
	var s := int(maxf(secondes, 0.0))
	var h := s / 3600
	var m := (s % 3600) / 60
	var sec := s % 60
	if h > 0:
		return "%d h %02d min" % [h, m]
	if m > 0:
		return "%d min %02d s" % [m, sec]
	return "%d s" % sec
