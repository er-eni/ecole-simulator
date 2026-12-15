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


## Version du jeu, annoncée au serveur à l'identification : s'il en a une autre, il déconnecte le joueur
## et le jeu l'invite à recharger la page (voir MiseAJour).
static func version_jeu() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))


static func message_inscription(nom: String, mdp: String, code: String) -> Dictionary:
	return {"t": "inscription", "nom": nom, "mdp": mdp, "code": code, "v": version_jeu()}


static func message_connexion(nom: String, mdp: String) -> Dictionary:
	return {"t": "connexion", "nom": nom, "mdp": mdp, "v": version_jeu()}


static func message_reprise(jeton: String) -> Dictionary:
	return {"t": "reprise", "jeton": jeton, "v": version_jeu()}


## Demande de visite de l'école de la parcelle p (réponse : visite_ecole).
## Réponse « visite_ecole » du serveur : seuls les types attendus passent (les valeurs sont ensuite vérifiées
## par ModeleEcole.depuis_dictionnaire).
static func lire_visite(m: Dictionary) -> Dictionary:
	var etat: Variant = m.get("etat")
	var p: Variant = m.get("p")
	return {"p": int(p) if p is int or p is float else -1, "nom": str(m.get("nom", "")), "ecole": str(m.get("ecole", "nantes")),
		"theme": str(m.get("theme", "classique")), "etat": etat if etat is Dictionary else {}}


static func message_visite(p: int) -> Dictionary:
	return {"t": "visite", "p": p}


static func message_sauvegarde(donnees: Dictionary) -> Dictionary:
	return {"t": "sauvegarde", "donnees": donnees}


## Ma position dans le monde (x en coordonnées « monde », voir MondeJeu) ; v = id de la voiture conduite, "" à pied.
## « a » : à bord de l'avion de transport d'un joueur, [son nom, x, y, z] dans le repère de l'avion.
static func message_position(x: float, y: float, z: float, r: float, v: String, o: String = "", a: Array = []) -> Dictionary:
	var m := {"t": "position", "x": snappedf(x, 0.01), "y": snappedf(y, 0.1), "z": snappedf(z, 0.01), "r": snappedf(r, 0.01), "v": v, "o": o}
	if a.size() == 4:
		m["a"] = [str(a[0]), snappedf(float(a[1]), 0.01), snappedf(float(a[2]), 0.01), snappedf(float(a[3]), 0.01)]
	return m


static func _lire_a_bord(a: Variant) -> Array:
	if not (a is Array) or (a as Array).size() != 4 or not (a[0] is String) or not _nombre(a[1]) or not _nombre(a[2]) or not _nombre(a[3]):
		return []
	return [a[0], float(a[1]), float(a[2]), float(a[3])]


## Deux véhicules se sont percutés : « n » le joueur percuté ("" : un des miens), « v » son véhicule.
static func message_choc(n: String, v: String, p: Vector3) -> Dictionary:
	return {"t": "choc", "n": n, "v": v, "x": snappedf(p.x, 0.1), "y": snappedf(p.y, 0.1), "z": snappedf(p.z, 0.1)}


## « explosion » reçu : {x, y, z, de, a, v}, ou {}.
static func lire_explosion(m: Dictionary) -> Dictionary:
	if not _nombre(m.get("x")) or not _nombre(m.get("y")) or not _nombre(m.get("z")) or not (m.get("de") is String) \
			or not (m.get("a") is String) or not (m.get("v") is String):
		return {}
	return {"x": float(m["x"]), "y": float(m["y"]), "z": float(m["z"]), "de": m["de"], "a": m["a"], "v": m["v"]}


## Drapeaux d'un joueur (colonne « e » de la liste) : assommé, protégé.
const ETAT_ASSOMME := 1
const ETAT_PROTEGE := 2

## Les autres joueurs : message « joueurs » du serveur -> [{nom, parcelle, x, y, z, r, v, e, o}], entrées invalides ignorées.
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
			"r": float(e[5]), "v": e[6], "e": int(e[7]) if e.size() > 7 and _nombre(e[7]) else 0,
			"o": e[8] if e.size() > 8 and e[8] is String else "",
			"a": _lire_a_bord(e[9]) if e.size() > 9 else []})
	return resultat


## Les panneaux : message « parcelles » du serveur -> [{p, nom, ecole, en_ligne, lac}].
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
			"en_ligne": bool(entree.get("en_ligne", false)), "lac": bool(entree.get("lac", false))})
	return resultat


## --- Fil de discussion LinkedIn ---

## Texte propre d'un message : une seule ligne, sans caractères de contrôle, LINKEDIN_TEXTE_MAX caractères au plus
## (mêmes règles que le serveur, serveur/src/linkedin.js). Chaîne vide si inutilisable.
static func nettoyer_linkedin(texte: String) -> String:
	var propre := ""
	var espace := true
	for i in texte.length():
		var c := texte.unicode_at(i)
		var blanc := c <= 32 or c == 127
		if blanc:
			if not espace:
				propre += " "
			espace = true
		else:
			propre += texte[i]
			espace = false
	return propre.strip_edges().left(DonneesReseau.LINKEDIN_TEXTE_MAX)


static func message_linkedin(texte: String) -> Dictionary:
	return {"t": "linkedin_envoi", "texte": nettoyer_linkedin(texte)}


## Un message du fil : {nom, texte, ts} (ts en millisecondes Unix), ou {} s'il est invalide.
static func lire_message_linkedin(entree: Variant) -> Dictionary:
	if not (entree is Dictionary):
		return {}
	var e: Dictionary = entree
	if not (e.get("nom") is String) or not (e.get("texte") is String) or not _nombre(e.get("ts")):
		return {}
	var texte := nettoyer_linkedin(e["texte"])
	if texte == "":
		return {}
	return {"nom": e["nom"], "texte": texte, "ts": float(e["ts"])}


## L'historique donné à la connexion : message « linkedin_historique » -> [{nom, texte, ts}].
static func lire_historique_linkedin(message: Dictionary) -> Array[Dictionary]:
	var resultat: Array[Dictionary] = []
	var liste: Variant = message.get("messages")
	if not (liste is Array):
		return resultat
	for entree: Variant in liste:
		var m := lire_message_linkedin(entree)
		if not m.is_empty():
			resultat.append(m)
	return resultat.slice(maxi(resultat.size() - DonneesReseau.LINKEDIN_HISTORIQUE_MAX, 0))


## --- Passants partagés, joueur contre joueur, meilleurs temps ---

static func message_pnj_ecrase(numero: int) -> Dictionary:
	return {"t": "pnj_ecrase", "id": numero}


## « pnj_etat » : {heure (ms du serveur), morts: {numéro: date de la mort en ms}}. Entrées invalides ignorées.
static func lire_pnj_etat(message: Dictionary) -> Dictionary:
	var morts: Dictionary = {}
	var liste: Variant = message.get("morts")
	if liste is Array:
		for e: Variant in liste:
			if e is Array and (e as Array).size() >= 2 and _nombre(e[0]) and _nombre(e[1]):
				var numero := int(e[0])
				if numero >= 0 and numero < DonneesReseau.PNJ_NOMBRE:
					morts[numero] = float(e[1])
	return {"heure": float(message.get("heure", 0.0)) if _nombre(message.get("heure")) else 0.0, "morts": morts}


## « pnj_mort » : {id, ts}, ou {} si invalide.
static func lire_pnj_mort(message: Dictionary) -> Dictionary:
	if not _nombre(message.get("id")) or not _nombre(message.get("ts")):
		return {}
	var numero := int(message["id"])
	if numero < 0 or numero >= DonneesReseau.PNJ_NOMBRE:
		return {}
	return {"id": numero, "ts": float(message["ts"]), "par": str(message.get("par", ""))}


## mode : "voiture" (écrasé) ou "balle" (touché par un tir).
static func message_pvp_touche(cible: String, mode: String) -> Dictionary:
	return {"t": "pvp_touche", "cible": cible, "mode": mode}


## « pvp_assomme » : {par, mode, duree_s}, ou {} si invalide. La durée est bornée : le serveur n'a pas le droit
## de bloquer un joueur plus longtemps que prévu.
static func lire_pvp_assomme(message: Dictionary) -> Dictionary:
	var mode := str(message.get("mode", ""))
	if not (message.get("par") is String) or (mode != "voiture" and mode != "balle"):
		return {}
	var duree := DonneesReseau.PVP_ASSOMME_S
	if _nombre(message.get("duree_ms")):
		duree = clampf(float(message["duree_ms"]) / 1000.0, 0.5, DonneesReseau.PVP_ASSOMME_S)
	var protege := DonneesReseau.PVP_PROTECTION_S
	if _nombre(message.get("protege_ms")):
		protege = clampf(float(message["protege_ms"]) / 1000.0, 0.0, DonneesReseau.PVP_ASSOMME_S + DonneesReseau.PVP_PROTECTION_S)
	return {"par": str(message["par"]).left(DonneesReseau.NOM_MAX), "mode": mode, "duree_s": duree, "protege_s": protege}


## « pvp_protege » : durée de protection en secondes (0 si invalide), bornée.
static func lire_pvp_protege(message: Dictionary) -> float:
	if not _nombre(message.get("duree_ms")):
		return 0.0
	return clampf(float(message["duree_ms"]) / 1000.0, 0.0, DonneesReseau.PVP_PROTECTION_S)


## --- Téléphone : messages et contrats ---

const CONTRATS: Array[String] = ["blocus", "tueur", "pizza", "controleur", "paparazzi", "depanneur"]


## Mes véhicules à l'arrêt : [{v, pos (repère du monde), cap}].
static func message_vehicules(liste: Array) -> Dictionary:
	var l: Array = []
	for e: Dictionary in liste:
		var p: Vector3 = e["pos"]
		l.append([str(e["v"]), snappedf(p.x, 0.01), snappedf(p.y, 0.1), snappedf(p.z, 0.01), snappedf(float(e["cap"]), 0.01)])
	return {"t": "vehicules", "l": l}


## « vehicules » reçu : {nom: [{v, pos, cap}]}, entrées invalides et modèles inconnus ignorés.
static func lire_vehicules(message: Dictionary) -> Dictionary:
	var resultat: Dictionary = {}
	var tous: Variant = message.get("j")
	if not (tous is Array):
		return resultat
	for joueur: Variant in tous:
		if not (joueur is Array) or (joueur as Array).size() < 2 or not (joueur[0] is String) or not (joueur[1] is Array):
			continue
		var liste: Array[Dictionary] = []
		for e: Variant in (joueur[1] as Array).slice(0, Equilibrage.VEHICULES_SORTIS_MAX):
			if not (e is Array) or (e as Array).size() < 5 or not (e[0] is String) or not _nombre(e[1]) or not _nombre(e[2]) \
					or not _nombre(e[3]) or not _nombre(e[4]):
				continue
			var id := str(e[0])
			var aerien := id.begins_with("air_") and Equilibrage.AERONEFS.has(id.substr(4))
			if not aerien and not Equilibrage.VOITURES.has(id):
				continue
			liste.append({"v": id, "pos": Vector3(float(e[1]), float(e[2]), float(e[3])), "cap": float(e[4])})
		resultat[str(joueur[0])] = liste
	return resultat


static func message_sms(a: String, texte: String) -> Dictionary:
	return {"t": "sms", "a": a, "texte": texte}


static func message_contrat(cible: String, type: String) -> Dictionary:
	return {"t": "contrat", "cible": cible, "type": type}


static func message_contrat_fin(type: String) -> Dictionary:
	return {"t": "contrat_fin", "type": type}


## « sms » reçu : {de, texte}, ou {} si invalide. Le texte est nettoyé et borné (le serveur n'a pas le dernier mot).
static func lire_sms(m: Dictionary) -> Dictionary:
	if not (m.get("de") is String) or not (m.get("texte") is String):
		return {}
	var texte := TelephoneJeu.nettoyer(str(m["texte"]))
	if texte == "":
		return {}
	return {"de": str(m["de"]).left(DonneesReseau.NOM_MAX), "texte": texte}


## « contrat » reçu : {type, de, duree_s}, ou {} si le type est inconnu. La durée est bornée.
static func lire_contrat(m: Dictionary) -> Dictionary:
	var type := str(m.get("type", ""))
	if not CONTRATS.has(type) or not (m.get("de") is String):
		return {}
	var duree := 120.0
	if _nombre(m.get("duree_ms")):
		duree = clampf(float(m["duree_ms"]) / 1000.0, 5.0, 600.0)
	return {"type": type, "de": str(m["de"]).left(DonneesReseau.NOM_MAX), "duree_s": duree}


## « tel_ok » / « tel_refus » : {genre, type, raison, a}, ou {} si invalide.
static func lire_tel(m: Dictionary) -> Dictionary:
	var genre := str(m.get("genre", ""))
	if genre != "sms" and genre != "contrat":
		return {}
	return {"genre": genre, "type": str(m.get("type", "")).left(16), "raison": str(m.get("raison", "")).left(16),
		"a": str(m.get("a", "")).left(DonneesReseau.NOM_MAX)}


static func message_record(circuit: String, temps: float) -> Dictionary:
	return {"t": "record_envoi", "circuit": circuit, "temps": snappedf(temps, 0.01)}


## « records » : {circuit, liste: [{nom, temps}]} (au plus RECORDS_AFFICHES lignes), ou {} si invalide.
static func lire_records(message: Dictionary) -> Dictionary:
	var circuit: Variant = message.get("circuit")
	if not (circuit is String) or not DonneesCircuits.classement_existe(circuit):
		return {}
	var liste: Array[Dictionary] = []
	var brut: Variant = message.get("liste")
	if brut is Array:
		for e: Variant in brut:
			if e is Dictionary and (e as Dictionary).get("nom") is String and _nombre((e as Dictionary).get("temps")):
				liste.append({"nom": str(e["nom"]).left(DonneesReseau.NOM_MAX), "temps": float(e["temps"])})
	return {"circuit": circuit, "liste": liste.slice(0, DonneesReseau.RECORDS_AFFICHES)}


## --- Maisons du centre ---

## Mon appareil percute la tour : hauteur, côté de chute, point d'impact (coordonnées de la tour).
static func message_tour_crash(h: float, cote: float, px: float, pz: float) -> Dictionary:
	return {"t": "tour_crash", "h": snappedf(h, 0.1), "s": int(cote), "px": snappedf(px, 0.1), "pz": snappedf(pz, 0.1)}


## « tour » : {h, cote, px, pz, age_s}, ou {} si invalide. Les valeurs sont bornées.
static func lire_tour(m: Dictionary) -> Dictionary:
	for cle: String in ["age", "h", "s", "px", "pz"]:
		if not _nombre(m.get(cle)) or not is_finite(float(m[cle])):
			return {}
	return {"h": ReglesTour.hauteur_cassure(float(m["h"])), "cote": -1.0 if float(m["s"]) < 0.0 else 1.0,
		"px": clampf(float(m["px"]), -ReglesTour.DEMI, ReglesTour.DEMI), "pz": clampf(float(m["pz"]), -ReglesTour.DEMI, ReglesTour.DEMI),
		"age_s": maxf(float(m["age"]) / 1000.0, 0.0)}


## J'achète (ou rachète) un étage de la tour, au prix que j'ai vu.
static func message_etage_acheter(etage: int, prix: float) -> Dictionary:
	return {"t": "etage_acheter", "e": etage, "prix": roundf(prix)}


## « etages_etat » : les étages occupés [{e, nom, paye}]. Tout ce qui est invalide est écarté.
static func lire_etages(message: Dictionary) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var brut: Variant = message.get("liste")
	if not (brut is Array):
		return liste
	for l: Variant in brut:
		if not (l is Dictionary):
			continue
		var d: Dictionary = l
		if not (_nombre(d.get("e")) and d.get("nom") is String and _nombre(d.get("paye"))):
			continue
		var e := int(d["e"])
		var paye := float(d["paye"])
		if e < 0 or e >= ReglesTour.ETAGES or paye <= 0.0:
			continue
		liste.append({"e": e, "nom": str(d["nom"]).left(DonneesReseau.NOM_MAX), "paye": paye})
	return liste


## « etage_ok » : {e, prix}, ou {} si invalide.
static func lire_etage_ok(message: Dictionary) -> Dictionary:
	if not (_nombre(message.get("e")) and _nombre(message.get("prix"))):
		return {}
	var e := int(message["e"])
	if e < 0 or e >= ReglesTour.ETAGES or float(message["prix"]) <= 0.0:
		return {}
	return {"e": e, "prix": float(message["prix"])}


static func message_maison_parcelle(p: int) -> Dictionary:
	return {"t": "maison_parcelle", "p": p}


static func message_maison_construire(id: String) -> Dictionary:
	return {"t": "maison_construire", "maison": id}


## « maisons_etat » : la liste des parcelles achetées [{p, nom, maison, cible, fin}] (fin en secondes de l'horloge du serveur).
## Tout ce qui est invalide est écarté.
static func lire_maisons(message: Dictionary) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var brut: Variant = message.get("liste")
	if not (brut is Array):
		return liste
	for e: Variant in brut:
		if not (e is Dictionary):
			continue
		var d: Dictionary = e
		if not (_nombre(d.get("p")) and d.get("nom") is String and d.get("maison") is String and d.get("cible") is String and _nombre(d.get("fin"))):
			continue
		var p := int(d["p"])
		var maison := str(d["maison"])
		var cible := str(d["cible"])
		if p < 0 or p >= DonneesMaisons.nombre() or (maison != "" and not DonneesMaisons.existe(maison)) or (cible != "" and not DonneesMaisons.existe(cible)):
			continue
		liste.append({"p": p, "nom": str(d["nom"]).left(DonneesReseau.NOM_MAX), "maison": maison, "cible": cible, "fin": maxf(float(d["fin"]) / 1000.0, 0.0)})
	return liste


## « maison_ok » : {action: "parcelle", p} ou {action: "construire", maison, fin}, ou {} si invalide.
static func lire_maison_ok(message: Dictionary) -> Dictionary:
	var action := str(message.get("action", ""))
	if action == "parcelle" and _nombre(message.get("p")):
		var p := int(message["p"])
		if p >= 0 and p < DonneesMaisons.nombre():
			return {"action": action, "p": p}
	elif action == "construire" and message.get("maison") is String and DonneesMaisons.existe(str(message["maison"])) and _nombre(message.get("fin")):
		return {"action": action, "maison": str(message["maison"]), "fin": float(message["fin"]) / 1000.0}
	return {}


## --- Course à plusieurs ---

static func message_course_rejoindre(circuit: String = "piste") -> Dictionary:
	return {"t": "course_rejoindre", "circuit": circuit}


static func message_course_quitter() -> Dictionary:
	return {"t": "course_quitter"}


static func message_course_arrivee() -> Dictionary:
	return {"t": "course_arrivee"}


## Ma position sur le circuit (coordonnées du circuit) ; v = id de ma voiture.
static func message_course_pos(x: float, z: float, r: float, v: String) -> Dictionary:
	return {"t": "course_pos", "x": snappedf(x, 0.01), "z": snappedf(z, 0.01), "r": snappedf(r, 0.01), "v": v}


## Liste de noms (pilotes dans l'ordre de la grille).
static func lire_noms(brut: Variant) -> Array[String]:
	var noms: Array[String] = []
	if brut is Array:
		for n: Variant in brut:
			if n is String:
				noms.append(n)
	return noms


## Positions des pilotes : [[nom, x, z, cap, voiture]] -> [{nom, x, z, r, v}].
static func lire_course_pos(m: Dictionary) -> Array[Dictionary]:
	var resultat: Array[Dictionary] = []
	var liste: Variant = m.get("j")
	if not (liste is Array):
		return resultat
	for e: Variant in liste:
		if e is Array and (e as Array).size() >= 5 and e[0] is String and _nombre(e[1]) and _nombre(e[2]) and _nombre(e[3]) \
				and e[4] is String and is_finite(float(e[1])) and is_finite(float(e[2])) and is_finite(float(e[3])):
			resultat.append({"nom": e[0], "x": float(e[1]), "z": float(e[2]), "r": float(e[3]), "v": e[4]})
	return resultat


## Classement : [{nom, rang (0 = pas arrivé), temps (secondes, -1 si pas arrivé)}] ; le serveur donne des millisecondes.
static func lire_classement(brut: Variant) -> Array[Dictionary]:
	var resultat: Array[Dictionary] = []
	if brut is Array:
		for e: Variant in brut:
			if e is Dictionary and e.get("nom") is String:
				resultat.append({"nom": e["nom"], "rang": int(e["rang"]) if _nombre(e.get("rang")) else 0,
					"temps": float(e["temps"]) / 1000.0 if _nombre(e.get("temps")) else -1.0})
	return resultat


## --- Pétanque à deux ---

static func message_defi(nom: String, mise: float) -> Dictionary:
	return {"t": "defi", "nom": nom, "mise": int(roundf(mise))}


static func message_defi_reponse(de: String, accepte: bool) -> Dictionary:
	return {"t": "defi_reponse", "de": de, "accepte": accepte}


static func message_petanque_coup(angle: float, puissance: float, tir: bool) -> Dictionary:
	return {"t": "petanque_coup", "angle": snappedf(angle, 0.00001), "puissance": snappedf(puissance, 0.00001), "tir": tir}


## État des boules ([[équipe, x, y, morte], ...], voir Petanque.etat).
static func message_petanque_etat(boules: Array) -> Dictionary:
	return {"t": "petanque_etat", "boules": boules}


static func message_petanque_fin(score_defieur: int, score_defie: int) -> Dictionary:
	return {"t": "petanque_fin", "scores": [score_defieur, score_defie]}


static func message_petanque_quitter() -> Dictionary:
	return {"t": "petanque_quitter"}


## Coup reçu : {angle, puissance, tir}, ou {} s'il est invalide.
static func lire_coup(m: Dictionary) -> Dictionary:
	var a: Variant = m.get("angle")
	var p: Variant = m.get("puissance")
	if not _nombre(a) or not _nombre(p) or not (m.get("tir") is bool) or not is_finite(float(a)) or not is_finite(float(p)):
		return {}
	return {"angle": clampf(float(a), -4.0, 4.0), "puissance": clampf(float(p), 0.0, 1.0), "tir": m["tir"]}


## État des boules reçu : tableau [[équipe, x, y, morte]] nettoyé, ou [] s'il est invalide.
static func lire_etat_boules(m: Dictionary) -> Array:
	var liste: Variant = m.get("boules")
	var resultat: Array = []
	if not (liste is Array) or (liste as Array).is_empty() or (liste as Array).size() > 12:
		return resultat
	for e: Variant in liste:
		if not (e is Array) or (e as Array).size() != 4 or not _nombre(e[0]) or not _nombre(e[1]) or not _nombre(e[2]) \
				or not _nombre(e[3]) or not is_finite(float(e[1])) or not is_finite(float(e[2])):
			return []
		resultat.append([int(e[0]), float(e[1]), float(e[2]), int(e[3])])
	return resultat


## Début de partie : {adversaire, equipe (0 = défieur), graine, mise}, ou {} s'il est invalide.
static func lire_debut_petanque(m: Dictionary) -> Dictionary:
	if not (m.get("adversaire") is String) or not _nombre(m.get("equipe")) or not _nombre(m.get("graine")) or not _nombre(m.get("mise")):
		return {}
	var equipe := int(m["equipe"])
	if equipe < 0 or equipe > 1 or float(m["mise"]) < 0.0 or float(m["mise"]) > 1.0e9:
		return {}
	return {"adversaire": m["adversaire"], "equipe": equipe, "graine": int(m["graine"]), "mise": float(m["mise"])}


## Verdict du serveur : {gagnant (-1, 0 ou 1), mise, annule, abandon, litige}.
static func lire_fin_petanque(m: Dictionary) -> Dictionary:
	return {"gagnant": int(m["gagnant"]) if _nombre(m.get("gagnant")) else -1,
		"mise": float(m["mise"]) if _nombre(m.get("mise")) else 0.0,
		"annule": bool(m.get("annule", false)), "abandon": bool(m.get("abandon", false)), "litige": bool(m.get("litige", false))}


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
