extends "res://tests/cas_de_test.gd"
## Mode en ligne : règles des noms, messages du protocole, choix de la sauvegarde, adresses.


func test_noms_valides() -> void:
	verifier(Protocole.nom_valide("Marie_42"), "lettres, chiffres, tiret bas")
	verifier(Protocole.nom_valide("a-b"), "3 caractères avec tiret")
	verifier(not Protocole.nom_valide("ab"), "trop court")
	verifier(not Protocole.nom_valide("a".repeat(17)), "trop long")
	verifier(not Protocole.nom_valide("avec espace"), "espace interdit")
	verifier(not Protocole.nom_valide("éléphant"), "accents interdits")
	verifier(not Protocole.nom_valide("a;b'c"), "symboles interdits")


func test_mots_de_passe() -> void:
	verifier(Protocole.mdp_valide("123456"), "6 caractères")
	verifier(not Protocole.mdp_valide("12345"), "5 caractères")
	verifier(not Protocole.mdp_valide("x".repeat(65)), "65 caractères")


func test_messages() -> void:
	verifier(Protocole.message_inscription("Marie", "secret1", "code") == {"t": "inscription", "nom": "Marie", "mdp": "secret1", "code": "code", "v": Protocole.version_jeu()}, "inscription")
	verifier(Protocole.message_connexion("Marie", "secret1")["t"] == "connexion", "connexion")
	verifier(Protocole.message_reprise("abc") == {"t": "reprise", "jeton": "abc", "v": Protocole.version_jeu()}, "reprise")
	var m := Protocole.message_sauvegarde({"etat": {}})
	verifier(m["t"] == "sauvegarde" and m["donnees"] is Dictionary, "sauvegarde")
	# Le message doit survivre à un aller-retour JSON (c'est ainsi qu'il voyage).
	var json := JSON.new()
	verifier(json.parse(JSON.stringify(m)) == OK and json.data["donnees"] is Dictionary, "aller-retour JSON")


func test_textes_d_erreur() -> void:
	for code: String in ["identifiants", "nom_invalide", "mdp_invalide", "code_invitation", "complet", "nom_pris",
			"trop_de_tentatives", "session_expiree", "injoignable", "format", "interne", "non_connecte", "trop_gros", "trop_rapide", "interdit", "inconnu", "supprime", "absent", "occupe", "pas_de_partie", "defi_expire", "course_en_cours", "pas_de_course", "trop_tot"]:
		verifier(Textes.TEXTES.has("reseau.erreur.%s" % code), "texte pour %s" % code)
		verifier(not Protocole.texte_erreur(code).begins_with("["), "texte lisible pour %s" % code)
	verifier(Protocole.texte_erreur("zzz").contains("zzz"), "code inconnu : le code est cité")


func test_choix_de_la_sauvegarde() -> void:
	var vieille := {"horodatage": 100.0}
	var recente := {"horodatage": 200.0}
	verifier(Protocole.choisir_sauvegarde({}, {}) == "aucune", "rien nulle part")
	verifier(Protocole.choisir_sauvegarde(vieille, {}) == "locale", "seulement locale")
	verifier(Protocole.choisir_sauvegarde({}, vieille) == "serveur", "seulement serveur")
	verifier(Protocole.choisir_sauvegarde(vieille, recente) == "serveur", "le serveur est plus récent")
	verifier(Protocole.choisir_sauvegarde(recente, vieille) == "locale", "la locale est plus récente")
	verifier(Protocole.choisir_sauvegarde(recente, recente) == "locale", "égalité : la locale")


func test_adresses_de_remplacement_locales_seulement() -> void:
	verifier(Protocole.adresse_locale("ws://localhost:8787"), "localhost avec port")
	verifier(Protocole.adresse_locale("ws://127.0.0.1:8799"), "127.0.0.1")
	verifier(Protocole.adresse_locale("ws://localhost"), "localhost seul")
	verifier(not Protocole.adresse_locale("wss://serveur-pirate.example.com"), "serveur étranger refusé")
	verifier(not Protocole.adresse_locale("ws://localhost.example.com"), "faux localhost refusé")
	verifier(not Protocole.adresse_locale("ws://127.0.0.1.example.com:80"), "fausse adresse IP refusée")
	verifier(not Protocole.adresse_locale(""), "vide refusé")


func test_regles_identiques_au_serveur() -> void:
	# Les bornes doivent rester celles de serveur/src/validation.js.
	var source := FileAccess.get_file_as_string("res://serveur/src/validation.js")
	for ligne: String in ["NOM_MIN = %d" % DonneesReseau.NOM_MIN, "NOM_MAX = %d" % DonneesReseau.NOM_MAX,
			"MDP_MIN = %d" % DonneesReseau.MDP_MIN, "MDP_MAX = %d" % DonneesReseau.MDP_MAX]:
		verifier(source.contains(ligne), "le serveur a « %s »" % ligne)

func test_regles_linkedin_identiques_au_serveur() -> void:
	var source := FileAccess.get_file_as_string("res://serveur/src/linkedin.js")
	verifier(source.contains("TEXTE_MAX = %d" % DonneesReseau.LINKEDIN_TEXTE_MAX), "longueur d'un message")
	verifier(source.contains("HISTORIQUE_MAX = %d" % DonneesReseau.LINKEDIN_HISTORIQUE_MAX), "taille de l'historique")


func test_version_du_serveur_egale_celle_du_jeu() -> void:
	# Le serveur n'accepte que la version de son package.json : elle doit suivre config/version du jeu.
	var paquet: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://serveur/package.json"))
	verifier(paquet is Dictionary, "package.json lisible")
	verifier_egal(str((paquet as Dictionary).get("version", "")), Protocole.version_jeu(), "version du serveur = version du jeu")


func test_messages_identification_portent_la_version() -> void:
	verifier_egal(str(Protocole.message_connexion("a", "b")["v"]), Protocole.version_jeu(), "connexion")
	verifier_egal(str(Protocole.message_inscription("a", "b", "c")["v"]), Protocole.version_jeu(), "inscription")
	verifier_egal(str(Protocole.message_reprise("x")["v"]), Protocole.version_jeu(), "reprise")
	verifier(Protocole.version_jeu() != "", "version connue")
