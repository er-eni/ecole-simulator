extends "res://tests/cas_de_test.gd"
## Ordres de l'administrateur : lecture sûre des messages du serveur et application à la partie.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()


func test_lecture_des_ordres() -> void:
	verifier(Protocole.lire_ordre({"type": "argent", "montant": 5000}) == {"type": "argent", "montant": 5000.0}, "argent valide")
	verifier(Protocole.lire_ordre({"type": "ecole", "ecole": "rennes"}) == {"type": "ecole", "ecole": "rennes"}, "école valide")
	for mauvais: Variant in [null, 5, {}, {"type": "argent"}, {"type": "argent", "montant": "10"}, {"type": "argent", "montant": 0},
			{"type": "argent", "montant": 1.0e13}, {"type": "argent", "montant": INF}, {"type": "ecole", "ecole": "mars"},
			{"type": "ecole"}, {"type": "pirate", "montant": 5}]:
		verifier(Protocole.lire_ordre(mauvais).is_empty(), "ordre refusé : %s" % str(mauvais))
	var liste := Protocole.lire_ordres([{"type": "argent", "montant": 10}, {"type": "x"}, 3, {"type": "ecole", "ecole": "paris"}])
	verifier_egal(liste.size(), 2, "seuls les ordres valides sont gardés")
	verifier_egal(Protocole.lire_ordres("pas une liste").size(), 0, "pas une liste")


func test_ordre_argent() -> void:
	EtatJeu.argent = 100.0
	verifier_egal(EtatJeu.appliquer_ordre(Protocole.ordre_argent(900.0)), "argent", "don appliqué")
	verifier_proche(EtatJeu.argent, 1000.0, 0.001, "argent donné")
	EtatJeu.appliquer_ordre(Protocole.ordre_argent(-400.0))
	verifier_proche(EtatJeu.argent, 600.0, 0.001, "argent retiré")
	EtatJeu.appliquer_ordre(Protocole.ordre_argent(-99999.0))
	verifier_proche(EtatJeu.argent, 0.0, 0.001, "jamais négatif")


func test_ordre_ecole() -> void:
	verifier_egal(EtatJeu.appliquer_ordre(Protocole.ordre_ecole("nantes")), "", "déjà dans cette école : rien")
	verifier_egal(EtatJeu.appliquer_ordre(Protocole.ordre_ecole("lyon")), "ecole", "changement d'école")
	verifier_egal(EtatJeu.ecole_actuelle, "lyon", "école actuelle")
	verifier_egal(EtatJeu.appliquer_ordre({"type": "ecole", "ecole": "mars"}), "", "école inconnue ignorée")
	verifier_egal(EtatJeu.appliquer_ordre({"type": "bidon"}), "", "type inconnu ignoré")


func test_admin_des_la_connexion() -> void:
	Compte.est_admin = false
	Compte.ordres_en_attente = []
	Compte._sur_message({"t": "bienvenue", "nom": "Chef", "jeton": "j", "parcelle": 0, "admin": true,
		"ordres": [{"type": "argent", "montant": 50}, {"type": "zzz"}]})
	verifier(Compte.est_admin, "admin reconnu")
	verifier_egal(Compte.ordres_en_attente.size(), 1, "un seul ordre valide gardé")
	verifier_egal(Compte.prendre_ordres().size(), 1, "ordres remis")
	verifier_egal(Compte.prendre_ordres().size(), 0, "et vidés")
	Compte.deconnecter()
	verifier(not Compte.est_admin, "plus admin après la déconnexion")


func test_lecture_du_tableau_admin() -> void:
	var liste := Protocole.lire_joueurs_admin({"liste": [
		{"nom": "Alice", "parcelle": 2, "ecole": "paris", "admin": false, "activite": 1000, "en_ligne": true},
		{"nom": "Bob", "parcelle": null, "ecole": null},
		{"pas_de_nom": 1}, 7]})
	verifier_egal(liste.size(), 2, "entrées invalides ignorées")
	verifier(liste[0]["en_ligne"] and liste[0]["parcelle"] == 2, "première entrée")
	verifier(liste[1]["parcelle"] == -1 and liste[1]["ecole"] == "", "valeurs absentes remplacées")