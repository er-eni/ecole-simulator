extends "res://tests/cas_de_test.gd"
## Objectifs guidés : progression selon les statistiques et textes existants.


func test_progression() -> void:
	var stats := {}
	verifier_egal(Objectifs.courant(stats), 0, "premier objectif au départ")
	stats["eleves_accueillis"] = 1.0
	verifier_egal(Objectifs.courant(stats), 1)
	# Un objectif plus loin atteint ne fait pas sauter un objectif précédent.
	stats["contrats_signes"] = 1.0
	verifier_egal(Objectifs.courant(stats), 1)
	for o: Dictionary in Objectifs.LISTE:
		stats[o["stat"]] = float(o["valeur"])
	verifier_egal(Objectifs.courant(stats), Objectifs.LISTE.size(), "tous atteints")
	verifier_egal(Objectifs.texte(stats), Textes.t("objectif.fin"))


func test_textes_existent() -> void:
	for o: Dictionary in Objectifs.LISTE:
		verifier(Textes.TEXTES.has(o["texte"]), "texte %s" % o["texte"])
	verifier(not Objectifs.texte({}).contains("{"), "variables remplacées")


func test_stats_alimentees_par_le_modele() -> void:
	# Chaque statistique d'objectif doit être incrémentée quelque part dans le modèle.
	var source := FileAccess.get_file_as_string("res://core/modele_ecole.gd") \
		+ FileAccess.get_file_as_string("res://core/garage.gd") + FileAccess.get_file_as_string("res://jeu/ecoles/nantes/route_ecole.gd") \
		+ FileAccess.get_file_as_string("res://core/rush.gd") + FileAccess.get_file_as_string("res://core/cartes.gd") \
		+ FileAccess.get_file_as_string("res://core/pauses.gd") \
		+ FileAccess.get_file_as_string("res://core/boulangerie.gd") + FileAccess.get_file_as_string("res://core/startup.gd") \
		+ FileAccess.get_file_as_string("res://ui/quartier/partie_petanque.gd")
	for o: Dictionary in Objectifs.LISTE:
		verifier(source.contains("\"%s\"" % o["stat"]), "stat %s alimentée" % o["stat"])
