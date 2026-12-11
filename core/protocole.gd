class_name Protocole
extends RefCounted
## Messages échangés avec le serveur en ligne et règles associées (logique pure, testable sans réseau).
## Le protocole côté serveur est décrit dans serveur/src/serveur.js.


## Lettres sans accent, chiffres, tiret et tiret bas ; DonneesReseau.NOM_MIN à NOM_MAX caractères.
static func nom_valide(nom: String) -> bool:
	if nom.length() < DonneesReseau.NOM_MIN or nom.length() > DonneesReseau.NOM_MAX:
		return false
	for i in nom.length():
		var c := nom.unicode_at(i)
		var ok := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 45 or c == 95
		if not ok:
			return false
	return true


static func mdp_valide(mdp: String) -> bool:
	return mdp.length() >= DonneesReseau.MDP_MIN and mdp.length() <= DonneesReseau.MDP_MAX


static func message_inscription(nom: String, mdp: String, code: String) -> Dictionary:
	return {"t": "inscription", "nom": nom, "mdp": mdp, "code": code}


static func message_connexion(nom: String, mdp: String) -> Dictionary:
	return {"t": "connexion", "nom": nom, "mdp": mdp}


static func message_reprise(jeton: String) -> Dictionary:
	return {"t": "reprise", "jeton": jeton}


static func message_sauvegarde(donnees: Dictionary) -> Dictionary:
	return {"t": "sauvegarde", "donnees": donnees}


## Texte français d'un code d'erreur du serveur (« identifiants » -> « Nom ou mot de passe incorrect »).
static func texte_erreur(code: String) -> String:
	var cle := "reseau.erreur.%s" % code
	return Textes.t(cle) if Textes.TEXTES.has(cle) else Textes.t("reseau.erreur.inconnue", {"code": code})


## Quelle sauvegarde garder à la connexion : « serveur », « locale » ou « aucune ».
## On compare l'horodatage écrit par le jeu (même horloge des deux côtés) ; à égalité, la locale gagne.
static func choisir_sauvegarde(locale: Dictionary, serveur: Dictionary) -> String:
	var a_locale := not locale.is_empty()
	var a_serveur := not serveur.is_empty()
	if not a_locale and not a_serveur:
		return "aucune"
	if a_locale and not a_serveur:
		return "locale"
	if a_serveur and not a_locale:
		return "serveur"
	return "serveur" if float(serveur.get("horodatage", 0.0)) > float(locale.get("horodatage", 0.0)) else "locale"


## Une adresse de remplacement n'est acceptée que si elle pointe sur l'ordinateur du joueur
## (« ws://localhost.exemple.com » est refusée : après le nom d'hôte, il faut « : », « / » ou la fin).
static func adresse_locale(url: String) -> bool:
	for prefixe in DonneesReseau.PREFIXES_LOCAUX:
		if url.begins_with(prefixe):
			var suite := url.substr(prefixe.length())
			if suite == "" or suite.begins_with(":") or suite.begins_with("/"):
				return true
	return false
