extends "res://tests/cas_de_test.gd"
## Fiches de cours projetées au tableau.


func test_toutes_les_fiches_ont_un_texte() -> void:
	for n in DonneesCours.NB_FICHES:
		verifier(Textes.TEXTES.has("cours.%d.titre" % n), "titre %d présent" % n)
		verifier(Textes.TEXTES.has("cours.%d.texte" % n), "texte %d présent" % n)
		verifier(DonneesCours.texte(n).split("\n").size() == 3, "fiche %d : trois lignes" % n)


func test_defilement() -> void:
	verifier(DonneesCours.fiche(0, 0) == 0, "la salle 0 commence par sa première fiche")
	verifier(DonneesCours.fiche(1, 0) == DonneesCours.PAR_CHAPITRE, "chaque salle a son chapitre")
	verifier(DonneesCours.fiche(DonneesCours.NB_CHAPITRES, 0) == 0, "les salles suivantes reprennent les chapitres")
	var vues: Dictionary = {}
	for e in DonneesCours.PAR_CHAPITRE * 2:
		var n := DonneesCours.fiche(2, e)
		verifier(n >= 0 and n < DonneesCours.NB_FICHES, "numéro valide")
		vues[n] = true
	verifier(vues.size() == DonneesCours.PAR_CHAPITRE, "tout le chapitre finit par passer")
