class_name TableauRecords
extends RefCounted
## Le texte du tableau des meilleurs temps d'un circuit (les 4 premiers), tel que le serveur le tient.


## Les lignes « 1. Nom  28.40 s » ; vide hors ligne (le tableau n'existe qu'en ligne).
static func texte(circuit: String, records: Dictionary = {}) -> String:
	if not MondeJeu.en_ligne and records.is_empty():
		return ""
	var tous: Dictionary = records if not records.is_empty() else Compte.records
	var liste: Array = tous.get(circuit, [])
	var lignes: Array[String] = [Textes.t("records.titre", {"circuit": Textes.t("records.nom_" + circuit)})]
	if liste.is_empty():
		lignes.append(Textes.t("records.vide"))
	for i in mini(liste.size(), DonneesReseau.RECORDS_AFFICHES):
		var e: Dictionary = liste[i]
		lignes.append(Textes.t("records.ligne", {"rang": i + 1, "nom": str(e["nom"]), "temps": "%.2f" % float(e["temps"])}))
	return "\n".join(lignes)