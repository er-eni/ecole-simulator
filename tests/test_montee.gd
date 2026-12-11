extends "res://tests/cas_de_test.gd"
## Montée de niveau d'école : quand la conseillère propose, combien ça coûte, ce que change l'achat.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()


func _tout_debloquer(modele: ModeleEcole) -> void:
	for s in modele.nb_salles():
		modele.salles_debloquees[s] = true


func test_rien_tant_que_des_salles_sont_fermees() -> void:
	var m := EtatJeu.ecole()
	verifier(not MonteeNiveau.toutes_salles(m), "Nantes au départ : une salle fermée")
	verifier(MonteeNiveau.proposition(m).is_empty(), "pas de proposition")
	_tout_debloquer(m)
	verifier(MonteeNiveau.toutes_salles(m), "toutes les salles ouvertes")
	var offre := MonteeNiveau.proposition(m)
	verifier(offre["ville"] == "rennes", "Rennes est proposée après Nantes")
	verifier_egal(offre["prix"], 2.0 * float(DonneesEcoles.ECOLES["rennes"]["prix_salle"]), "prix = 2 x la 2e salle de Rennes")


func test_derniere_ecole_sans_proposition() -> void:
	var m := EtatJeu.ecoles["paris"] as ModeleEcole
	_tout_debloquer(m)
	verifier(MonteeNiveau.proposition(m).is_empty(), "rien après Paris")
	verifier_egal(EtatJeu.ecole_actuelle, "nantes", "sans effet sur l'école actuelle")


func test_prix_croissants() -> void:
	var precedent := 0.0
	for ville: String in DonneesEcoles.ORDRE.slice(1):
		var p := MonteeNiveau.prix(ville)
		verifier(p > precedent, "le prix de %s dépasse celui de la ville d'avant" % ville)
		precedent = p


func test_achat_refuse_sans_argent() -> void:
	_tout_debloquer(EtatJeu.ecole())
	EtatJeu.argent = MonteeNiveau.prix("rennes") - 1.0
	verifier_egal(EtatJeu.monter_de_niveau(), "", "argent insuffisant")
	verifier_egal(EtatJeu.ecole_actuelle, "nantes", "toujours à Nantes")
	verifier_proche(EtatJeu.argent, MonteeNiveau.prix("rennes") - 1.0, 0.001, "rien n'a été payé")


func test_achat_refuse_salles_fermees() -> void:
	EtatJeu.argent = 1.0e9
	verifier_egal(EtatJeu.monter_de_niveau(), "", "salles fermées")
	verifier_proche(EtatJeu.argent, 1.0e9, 0.001, "rien n'a été payé")


func test_achat_reussi() -> void:
	_tout_debloquer(EtatJeu.ecole())
	var prix := MonteeNiveau.prix("rennes")
	EtatJeu.argent = prix + 100.0
	verifier_egal(EtatJeu.monter_de_niveau(), "rennes", "on passe à Rennes")
	verifier_egal(EtatJeu.ecole_actuelle, "rennes", "école actuelle")
	verifier_proche(EtatJeu.argent, 100.0, 0.001, "le prix est payé")
	verifier_egal(float(EtatJeu.statistiques.get("villes_visitees", 0.0)), 1.0, "compté comme une ville visitée")
	# La nouvelle école repart de zéro : une salle fermée, donc pas de nouvelle proposition tout de suite.
	verifier(MonteeNiveau.proposition(EtatJeu.ecole()).is_empty(), "pas de proposition en arrivant")
	verifier_egal(EtatJeu.monter_de_niveau(), "", "pas de double montée")
	# L'ancienne école garde son état dans la sauvegarde.
	var d := EtatJeu.vers_dictionnaire()
	verifier_egal(d["ecole_actuelle"], "rennes", "sauvegardé")