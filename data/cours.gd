class_name DonneesCours
extends RefCounted
## Fiches de cours projetées au tableau pendant les cours. Les textes sont dans data/textes_fr.gd
## (clés « cours.N.titre » et « cours.N.texte »). Trois chapitres de six fiches, un par salle :
## virtualisation, PowerShell, Linux.

const NB_CHAPITRES := 3
const PAR_CHAPITRE := 6
const NB_FICHES := NB_CHAPITRES * PAR_CHAPITRE


## Numéro de la fiche (0 à NB_FICHES - 1) affichée par la salle à cette étape de son cours.
static func fiche(salle: int, etape: int) -> int:
	return (salle % NB_CHAPITRES) * PAR_CHAPITRE + etape % PAR_CHAPITRE


static func titre(numero: int) -> String:
	return Textes.t("cours.%d.titre" % numero)


static func texte(numero: int) -> String:
	return Textes.t("cours.%d.texte" % numero)
