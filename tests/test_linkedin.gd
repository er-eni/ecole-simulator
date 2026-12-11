extends "res://tests/cas_de_test.gd"
## Le fil de discussion LinkedIn : nettoyage des textes, lecture des messages du serveur, fil hors ligne.


func test_nettoyage_du_texte() -> void:
	verifier_egal(Protocole.nettoyer_linkedin("  Fier   d'annoncer\nque je suis\tfier.  "), "Fier d'annoncer que je suis fier.")
	verifier_egal(Protocole.nettoyer_linkedin("   "), "", "texte blanc")
	verifier_egal(Protocole.nettoyer_linkedin("x".repeat(900)).length(), DonneesReseau.LINKEDIN_TEXTE_MAX, "texte coupé")
	verifier_egal(Protocole.message_linkedin(" salut ")["texte"], "salut")
	verifier_egal(Protocole.message_linkedin("salut")["t"], "linkedin_envoi")


func test_lecture_des_messages_du_serveur() -> void:
	var bon := Protocole.lire_message_linkedin({"nom": "Alice", "texte": "Coucou", "ts": 1700000000000})
	verifier_egal(bon["nom"], "Alice")
	verifier_egal(bon["texte"], "Coucou")
	verifier(Protocole.lire_message_linkedin({"nom": "Alice", "texte": "  "}).is_empty(), "sans date ni texte")
	verifier(Protocole.lire_message_linkedin("n'importe quoi").is_empty(), "pas un dictionnaire")
	verifier(Protocole.lire_message_linkedin({"nom": 3, "texte": "x", "ts": 1}).is_empty(), "nom invalide")
	var histo := Protocole.lire_historique_linkedin({"messages": [
		{"nom": "A", "texte": "un", "ts": 1}, {"nom": "B"}, {"nom": "C", "texte": "trois", "ts": 3}]})
	verifier_egal(histo.size(), 2, "les entrées invalides sont ignorées")
	verifier_egal(histo[1]["nom"], "C")
	verifier(Protocole.lire_historique_linkedin({}).is_empty(), "pas d'historique")


func test_fil_hors_ligne() -> void:
	var avant := Compte.linkedin_fil.duplicate()
	Compte.linkedin_fil = []
	var recus: Array = []
	var ecoute := func(m: Dictionary) -> void: recus.append(m)
	Compte.linkedin_message.connect(ecoute)
	Compte.envoyer_linkedin("  Bonjour   le monde ")
	Compte.envoyer_linkedin("   ")
	Compte.linkedin_message.disconnect(ecoute)
	verifier_egal(Compte.linkedin_fil.size(), 1, "un seul message (le vide est ignoré)")
	verifier_egal(recus.size(), 1, "signal émis")
	verifier_egal(Compte.linkedin_fil[0]["texte"], "Bonjour le monde")
	# Le fil garde au plus LINKEDIN_HISTORIQUE_MAX messages
	for i in DonneesReseau.LINKEDIN_HISTORIQUE_MAX + 5:
		Compte.envoyer_linkedin("message %d" % i)
	verifier_egal(Compte.linkedin_fil.size(), DonneesReseau.LINKEDIN_HISTORIQUE_MAX, "historique borné")
	verifier_egal(Compte.linkedin_fil[-1]["texte"], "message %d" % (DonneesReseau.LINKEDIN_HISTORIQUE_MAX + 4), "le plus récent est en bas")
	Compte.linkedin_fil.assign(avant)