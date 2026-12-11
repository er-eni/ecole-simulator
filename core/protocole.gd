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


## Ma position dans le monde (x en coordonnées « monde », voir MondeJeu) ; v = id de la voiture conduite, "" à pied.
static func message_position(x: float, y: float, z: float, r: float, v: String) -> Dictionary:
	return {"t": "position", "x": snappedf(x, 0.01), "y": snappedf(y, 0.1), "z": snappedf(z, 0.01), "r": snappedf(r, 0.01), "v": v}


## Les autres joueurs : message « joueurs » du serveur -> [{nom, parcelle, x, y, z, r, v}], entrées invalides ignorées.
static func lire_joueurs(message: Dictionary) -> Array[Dictionary]:
	var resultat: Array[Dictionary] = []
	var liste: Variant = message.get("j")
	if not (liste is Array):
		return resultat
	for entree: Variant in liste:
		if not (entree is Array) or (entree as Array).size() < 7:
			continue
		var e: Array = entree
		if not (e[0] is String) or not _nombre(e[1]) or not _nombre(e[2]) or not _nombre(e[3]) or not _nombre(e[4]) \
				or not _nombre(e[5]) or not (e[6] is String):
			continue
		resultat.append({"nom": e[0], "parcelle": int(e[1]), "x": float(e[2]), "y": float(e[3]), "z": float(e[4]),
			"r": float(e[5]), "v": e[6]})
	return resultat


## Les panneaux : message « parcelles » du serveur -> [{p, nom, ecole, en_ligne}].
static func lire_parcelles(message: Dictionary) -> Array[Dictionary]:
	var resultat: Array[Dictionary] = []
	var liste: Variant = message.get("liste")
	if not (liste is Array):
		return resultat
	for entree: Variant in liste:
		if not (entree is Dictionary) or not _nombre(entree.get("p")) or not (entree.get("nom") is String):
			continue
		var p := int(entree["p"])
		if p < 0 or p >= DonneesReseau.NB_PARCELLES:
			continue
		var ecole: Variant = entree.get("ecole")
		resultat.append({"p": p, "nom": entree["nom"], "ecole": ecole if ecole is String else "",
			"en_ligne": bool(entree.get("en_ligne", false))})
	return resultat


## --- Administrateur (le serveur refuse tout à un compte ordinaire) ---

static func message_admin_joueurs() -> Dictionary:
	return {"t": "admin_joueurs"}


static func message_admin_ordre(nom: String, ordre: Dictionary) -> Dictionary:
	return {"t": "admin_ordre", "nom": nom, "ordre": ordre}


static func message_admin_supprimer(nom: String) -> Dictionary:
	return {"t": "admin_supprimer", "nom": nom}


## Ordre « donner de l'argent » (montant entier, positif ou négatif).
static func ordre_argent(montant: float) -> Dictionary:
	return {"type": "argent", "montant": roundf(montant)}


## Ordre « passer ce joueur à l'école X ».
static func ordre_ecole(ecole: String) -> Dictionary:
	return {"type": "ecole", "ecole": ecole}


## Un ordre reçu est-il utilisable ? Renvoie l'ordre nettoyé, ou {} (le client ne fait confiance à rien).
static func lire_ordre(brut: Variant) -> Dictionary:
	if not (brut is Dictionary):
		return {}
	var o: Dictionary = brut
	match str(o.get("type", "")):
		"argent":
			var m: Variant = o.get("montant")
			if _nombre(m) and is_finite(float(m)) and absf(float(m)) <= 1.0e12 and roundf(float(m)) != 0.0:
				return ordre_argent(float(m))
		"ecole":
			var e: Variant = o.get("ecole")
			if e is String and DonneesEcoles.ECOLES.has(e):
				return ordre_ecole(e)
	return {}


## Liste d'ordres (bienvenue) : seuls les ordres valides sont gardés.
static func lire_ordres(brut: Variant) -> Array[Dictionary]:
	var resultat: Array[Dictionary] = []
	if brut is Array:
		for o: Variant in brut:
			var propre := lire_ordre(o)
			if not propre.is_empty():
				resultat.append(propre)
	return resultat


## Tableau de l'administrateur : message « admin_joueurs » -> [{nom, parcelle, ecole, admin, activite, en_ligne}].
static func lire_joueurs_admin(message: Dictionary) -> Array[Dictionary]:
	var resultat: Array[Dictionary] = []
	var liste: Variant = message.get("liste")
	if not (liste is Array):
		return resultat
	for e: Variant in liste:
		if not (e is Dictionary) or not (e.get("nom") is String):
			continue
		var parcelle: Variant = e.get("parcelle")
		var ecole: Variant = e.get("ecole")
		resultat.append({"nom": e["nom"], "parcelle": int(parcelle) if _nombre(parcelle) else -1,
			"ecole": ecole if ecole is String else "", "admin": bool(e.get("admin", false)),
			"activite": float(e["activite"]) if _nombre(e.get("activite")) else 0.0,
			"en_ligne": bool(e.get("en_ligne", false))})
	return resultat


static func _nombre(v: Variant) -> bool:
	return v is float or v is int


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
