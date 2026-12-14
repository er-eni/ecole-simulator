class_name TelephoneJeu
extends RefCounted
## Le téléphone du joueur : messages reçus et envoyés pendant la session, prix des contrats. Logique pure.
## Rien n'est sauvegardé : à la fermeture du jeu, la messagerie repart vide.

signal change

const SMS_MAX := 120
const BOITE_MAX := 40

var portefeuille: Portefeuille
## Les plus récents en dernier : {de, texte, moi (envoyé par moi), lu}. « de » est l'autre personne.
var messages: Array[Dictionary] = []
var non_lus: int = 0


func _init(p_portefeuille: Portefeuille) -> void:
	portefeuille = p_portefeuille


## Retire les caractères de contrôle et les espaces en trop, borne la longueur.
static func nettoyer(texte: String) -> String:
	var propre := ""
	for i in texte.length():
		var c := texte.unicode_at(i)
		propre += " " if c < 32 or c == 127 else texte[i]
	var mots := propre.split(" ", false)
	return " ".join(mots).left(SMS_MAX)


func recevoir(de: String, texte: String) -> void:
	_ajouter({"de": de, "texte": texte, "moi": false, "lu": false})
	non_lus += 1
	change.emit()


func noter_envoi(a: String, texte: String) -> void:
	_ajouter({"de": a, "texte": texte, "moi": true, "lu": true})
	change.emit()


func marquer_lus() -> void:
	if non_lus == 0:
		return
	for m in messages:
		m["lu"] = true
	non_lus = 0
	change.emit()


func _ajouter(m: Dictionary) -> void:
	messages.append(m)
	while messages.size() > BOITE_MAX:
		messages.remove_at(0)


## Les messages échangés avec un joueur, du plus ancien au plus récent.
func conversation(nom: String) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for m in messages:
		if m["de"] == nom:
			liste.append(m)
	return liste


## Interlocuteurs, le plus récent d'abord.
func interlocuteurs() -> Array[String]:
	var noms: Array[String] = []
	for i in range(messages.size() - 1, -1, -1):
		var nom := str(messages[i]["de"])
		if not noms.has(nom):
			noms.append(nom)
	return noms


static func prix(type: String) -> float:
	return float(Equilibrage.TELEPHONE_PRIX.get(type, 0.0))


## "" si on peut appeler, sinon "inconnu" ou "argent".
func refus(type: String) -> String:
	if not Equilibrage.TELEPHONE_PRIX.has(type):
		return "inconnu"
	return "" if portefeuille.peut_payer(prix(type)) else "argent"


func payer(type: String) -> bool:
	if refus(type) != "":
		return false
	return portefeuille.depenser(prix(type))


## Le serveur a refusé le contrat : on rend l'argent.
func rembourser(type: String) -> void:
	if Equilibrage.TELEPHONE_PRIX.has(type):
		portefeuille.rembourser(prix(type))


func refus_brigade() -> String:
	return "" if portefeuille.peut_payer(Equilibrage.BRIGADE_PRIX) else "argent"


func payer_brigade() -> bool:
	return portefeuille.depenser(Equilibrage.BRIGADE_PRIX)


func rembourser_brigade() -> void:
	portefeuille.rembourser(Equilibrage.BRIGADE_PRIX)


## Retire jusqu'à « montant » (amende) : on ne met jamais le joueur dans le négatif. Renvoie ce qui a été prélevé.
func prelever(montant: float) -> float:
	var vrai := minf(maxf(montant, 0.0), portefeuille.argent)
	if vrai > 0.0:
		portefeuille.depenser(vrai)
	return vrai
