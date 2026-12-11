extends "res://tests/cas_de_test.gd"
## Sauvegarde : écriture atomique, .bak, corruption, migration, aperçu, suppression.

const DOSSIER_TEST := "user://tests_sauvegarde"

var f: FichierSauvegarde


func avant_chaque() -> void:
	_vider_dossier()
	f = FichierSauvegarde.new(DOSSIER_TEST)


func apres_chaque() -> void:
	_vider_dossier()


func _vider_dossier() -> void:
	var d := ProjectSettings.globalize_path(DOSSIER_TEST)
	if DirAccess.dir_exists_absolute(d):
		for nom in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(nom))
		DirAccess.remove_absolute(d)


func _donnees(argent: float, eleves: int = 2) -> Dictionary:
	return {
		"horodatage": 1_700_000_000.0,
		"apercu": {"ecole": "nantes", "argent": argent, "temps_jeu_s": 61.0, "date": "2026-12-07 10:00:00"},
		"etat": {"argent": argent, "eleves_inscrits": eleves, "places": 4, "temps_jeu_s": 61.0,
			"ecole_actuelle": "nantes", "statistiques": {}},
	}


func _ecrire_brut(chemin: String, texte: String) -> void:
	var fa := FileAccess.open(chemin, FileAccess.WRITE)
	fa.store_string(texte)
	fa.close()


func test_ecriture_puis_lecture() -> void:
	verifier_egal(f.ecrire(1, _donnees(123.5)), OK, "écriture")
	var r := f.lire(1)
	verifier(r["ok"], "lecture")
	verifier_egal(r["source"], "principal")
	verifier_proche(r["donnees"]["etat"]["argent"], 123.5)
	verifier_egal(int(r["donnees"]["version"]), MigrationsSauvegarde.VERSION_ACTUELLE, "version écrite")
	verifier(not FileAccess.file_exists(f.chemin_tmp(1)), "pas de .tmp résiduel")


func test_bak_contient_la_sauvegarde_precedente() -> void:
	f.ecrire(1, _donnees(100.0))
	f.ecrire(1, _donnees(200.0))
	verifier(FileAccess.file_exists(f.chemin_bak(1)), ".bak créé")
	var bak := FichierSauvegarde.decoder(f.chemin_bak(1))
	verifier_proche(bak["etat"]["argent"], 100.0, 0.0001, ".bak = sauvegarde précédente")
	verifier_proche(f.lire(1)["donnees"]["etat"]["argent"], 200.0)


func test_principal_corrompu_charge_le_bak() -> void:
	f.ecrire(1, _donnees(100.0))
	f.ecrire(1, _donnees(200.0))
	_ecrire_brut(f.chemin(1), "{\"version\": 2, \"etat\": {\"argent\": 5")   # JSON tronqué
	var r := f.lire(1)
	verifier(r["ok"], "restauration depuis le .bak")
	verifier_egal(r["source"], "bak")
	verifier_proche(r["donnees"]["etat"]["argent"], 100.0)


func test_principal_vide_charge_le_bak() -> void:
	f.ecrire(1, _donnees(100.0))
	f.ecrire(1, _donnees(200.0))
	_ecrire_brut(f.chemin(1), "")
	verifier_egal(f.lire(1)["source"], "bak")


func test_ecriture_apres_corruption_preserve_le_bak_valide() -> void:
	f.ecrire(1, _donnees(100.0))
	f.ecrire(1, _donnees(200.0))
	_ecrire_brut(f.chemin(1), "n'importe quoi")
	f.ecrire(1, _donnees(300.0))
	verifier_proche(f.lire(1)["donnees"]["etat"]["argent"], 300.0)
	verifier_proche(FichierSauvegarde.decoder(f.chemin_bak(1))["etat"]["argent"], 100.0,
		0.0001, "le fichier corrompu n'écrase pas le .bak")


func test_tout_corrompu() -> void:
	_ecrire_brut(f.chemin(2), "garbage")
	_ecrire_brut(f.chemin_bak(2), "[1, 2, 3]")
	var r := f.lire(2)
	verifier(not r["ok"], "lecture refusée")
	verifier_egal(r["erreur"], "corrompue")
	verifier_egal(f.apercu(2)["valide"], false)


func test_emplacement_absent() -> void:
	var r := f.lire(3)
	verifier(not r["ok"])
	verifier_egal(r["erreur"], "absente")
	verifier_egal(f.apercu(3)["existe"], false)


func test_tmp_orphelin_ignore() -> void:
	f.ecrire(1, _donnees(100.0))
	_ecrire_brut(f.chemin_tmp(1), "{incomplet")   # crash pendant une écriture
	verifier_proche(f.lire(1)["donnees"]["etat"]["argent"], 100.0)
	verifier_egal(f.ecrire(1, _donnees(150.0)), OK, "l'écriture suivante écrase le .tmp")


func test_migration_v1_jusqu_a_la_derniere_version() -> void:
	_ecrire_brut(f.chemin(1), JSON.stringify({
		"version": 1, "argent": 42.0, "eleves": 3, "places": 4, "temps_jeu": 90.0, "horodatage": 1_700_000_000.0}))
	var r := f.lire(1)
	verifier(r["ok"], "sauvegarde v1 chargée")
	var d: Dictionary = r["donnees"]
	verifier_egal(int(d["version"]), MigrationsSauvegarde.VERSION_ACTUELLE)
	verifier_proche(d["etat"]["argent"], 42.0)
	verifier_egal((d["etat"]["ecoles"]["nantes"]["eleves"] as Array).size(), 3, "élèves migrés v1 -> v3")
	verifier_proche(d["apercu"]["temps_jeu_s"], 90.0)


func test_version_future_ou_invalide_refusee() -> void:
	verifier(MigrationsSauvegarde.migrer({"version": 99, "etat": {}}).is_empty(), "version future")
	verifier(MigrationsSauvegarde.migrer({"etat": {}}).is_empty(), "sans version")
	verifier(MigrationsSauvegarde.migrer({"version": [1], "etat": {}}).is_empty(), "version d'un type invalide")


func test_grands_nombres_preserves() -> void:
	f.ecrire(1, _donnees(1.23456789012345e20))
	verifier_egal(float(f.lire(1)["donnees"]["etat"]["argent"]), 1.23456789012345e20, "précision complète")


func test_apercu_et_suppression() -> void:
	f.ecrire(2, _donnees(777.0))
	var a := f.apercu(2)
	verifier(a["existe"] and a["valide"])
	verifier_proche(a["argent"], 777.0)
	f.supprimer(2)
	verifier(not f.existe(2), "supprimé")


func _inscrire(n: int) -> void:
	var e := EtatJeu.ecole()
	for i in n:
		e.file_prospects.append(60.0)
		e.accueillir()


func test_etat_jeu_aller_retour() -> void:
	EtatJeu.reinitialiser()
	EtatJeu.argent = 1234.5
	_inscrire(2)
	EtatJeu.temps_jeu_s = 99.0
	EtatJeu.ecole().reputation = 3.0
	var d := EtatJeu.vers_dictionnaire()
	EtatJeu.reinitialiser()
	EtatJeu.depuis_dictionnaire(JSON.parse_string(JSON.stringify(d)))
	verifier_proche(EtatJeu.argent, 1234.5)
	verifier_egal(EtatJeu.ecole().nb_eleves(), 2)
	verifier_proche(EtatJeu.ecole().reputation, 3.0)
	verifier_proche(EtatJeu.temps_jeu_s, 99.0)
	verifier_proche(float(EtatJeu.statistiques["eleves_accueillis"]), 2.0)
	verifier(EtatJeu.ecole().stats == EtatJeu.statistiques, "statistiques partagées avec le modèle")
	EtatJeu.reinitialiser()


func test_flux_complet_sans_gain_d_absence() -> void:
	var fichier_reel: FichierSauvegarde = Sauvegarde.fichier
	Sauvegarde.fichier = f   # on n'écrit jamais dans les vraies sauvegardes du joueur
	Sauvegarde.nouvelle_partie(1)
	EtatJeu.ajouter_argent(500.0)
	_inscrire(2)
	verifier(Sauvegarde.sauvegarder(), "sauvegarde")
	# Simule une absence de 3 h en reculant l'horodatage.
	var d: Dictionary = f.lire(1)["donnees"]
	d["horodatage"] = Time.get_unix_time_from_system() - 3.0 * 3600.0
	f.ecrire(1, d)
	EtatJeu.reinitialiser()
	verifier(Sauvegarde.charger(1), "chargement")
	verifier_proche(EtatJeu.argent, 500.0, 0.01, "3 h hors du jeu ne rapportent rien")
	verifier_egal(EtatJeu.ecole().nb_eleves(), 2)
	verifier_egal(EtatJeu.emplacement, 1)
	Sauvegarde.quitter_partie()
	verifier(not EtatJeu.partie_en_cours)
	Sauvegarde.fichier = fichier_reel
	EtatJeu.reinitialiser()


func test_migration_v2_vers_v3() -> void:
	_ecrire_brut(f.chemin(1), JSON.stringify({"version": 2, "horodatage": 0.0, "apercu": {},
		"etat": {"argent": 10.0, "eleves_inscrits": 3, "places": 4, "temps_jeu_s": 5.0}}))
	var r := f.lire(1)
	verifier(r["ok"], "sauvegarde v2 chargée")
	EtatJeu.depuis_dictionnaire(r["donnees"]["etat"])
	verifier_egal(EtatJeu.ecole().nb_eleves(), 3, "élèves repris")
	verifier_egal(EtatJeu.ecole().nb_postes_installes(), 4, "places reprises en postes")
	EtatJeu.reinitialiser()


func test_etat_jeu_valeurs_aberrantes() -> void:
	EtatJeu.depuis_dictionnaire({"argent": "beaucoup", "temps_jeu_s": -10, "ecoles": {"nantes": "x", "inconnue": {}},
		"ecole_actuelle": "atlantide"})
	verifier_proche(EtatJeu.argent, Equilibrage.ARGENT_DEPART, 0.0001, "texte ignoré")
	verifier_proche(EtatJeu.temps_jeu_s, 0.0)
	verifier_egal(EtatJeu.ecole_actuelle, "nantes")
	verifier_egal(EtatJeu.ecole().nb_postes_installes(), 2)
	EtatJeu.reinitialiser()

func test_migration_v3_vers_v4() -> void:
	var v3 := {"version": 3, "etat": {"argent": 10.0, "ecoles": {"nantes": {"diplomes": 2, "satisfaction": 70.0}}}}
	var d := MigrationsSauvegarde.migrer(v3)
	verifier_egal(int(d["version"]), MigrationsSauvegarde.VERSION_ACTUELLE)
	var ecole: Dictionary = d["etat"]["ecoles"]["nantes"]
	verifier_egal(int(ecole["niveau_cours"]), 0)
	verifier_egal(int(ecole["palier_max"]), 0)
	verifier_egal(int(ecole["profs"]), 0)
	verifier_egal((ecole["confort"] as Array).size(), 0)
	verifier_egal(int(ecole["diplomes"]), 2, "le reste est conservé")
