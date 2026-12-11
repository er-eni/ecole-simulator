extends "res://tests/cas_de_test.gd"
## Économie de base.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()


func apres_chaque() -> void:
	EtatJeu.partie_en_cours = false
	EtatJeu.reinitialiser()


## Installe n élèves dans l'école courante (satisfaction neutre = multiplicateur 1).
func _eleves(n: int) -> void:
	var e := EtatJeu.ecole()
	for i in n:
		e.postes_installes[i] = true
		e.file_prospects.append(60.0)
		e.accueillir()


func _satisfaction_neutre() -> void:
	# Satisfaction donnant un multiplicateur exactement égal à 1.
	var mn := Equilibrage.SATISFACTION_MULT_MIN
	var mx := Equilibrage.SATISFACTION_MULT_MAX
	EtatJeu.ecole().satisfaction = (1.0 - mn) / (mx - mn) * 100.0


func test_revenu_par_seconde() -> void:
	verifier_proche(CalculsEconomie.revenu_par_seconde(10, 0.5), 5.0)
	verifier_proche(CalculsEconomie.revenu_par_seconde(10, 0.5, 2.0), 10.0, 0.0001, "multiplicateur")
	verifier_proche(CalculsEconomie.revenu_par_seconde(0, 0.5), 0.0)
	verifier_proche(CalculsEconomie.revenu_par_seconde(-3, 0.5), 0.0, 0.0001, "jamais négatif")


func test_argent_et_depenses() -> void:
	EtatJeu.ajouter_argent(100.0)
	verifier_proche(EtatJeu.argent, 100.0)
	verifier(EtatJeu.depenser(40.0), "dépense possible")
	verifier_proche(EtatJeu.argent, 60.0)
	verifier(not EtatJeu.depenser(1000.0), "dépense refusée si fonds insuffisants")
	verifier(not EtatJeu.depenser(-5.0), "montant négatif refusé")
	verifier_proche(EtatJeu.argent, 60.0)
	verifier_proche(EtatJeu.argent_total_gagne, 100.0, 0.0001, "le total gagné n'inclut pas les dépenses")


func test_revenu_continu() -> void:
	_eleves(2)
	_satisfaction_neutre()
	var e := EtatJeu.ecole()
	e.minuteur_panne = 1e9
	e.minuteur_dechet = 1e9
	Economie._process(10.0)
	verifier_proche(EtatJeu.argent, 10.0 * 2.0 * Equilibrage.FRAIS_SCOLARITE_PAR_ELEVE_S, 0.01)
