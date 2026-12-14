class_name MonteeNiveau
extends RefCounted
## Montée de niveau d'école (en ligne) : quand toutes les salles de l'école sont débloquées, une conseillère
## propose l'école du niveau suivant (une ville de DonneesEcoles.ORDRE) contre de l'argent. Règles pures.


## Toutes les salles de l'école sont-elles débloquées ?
static func toutes_salles(modele: ModeleEcole) -> bool:
	for debloquee: bool in modele.salles_debloquees:
		if not debloquee:
			return false
	return true


## Prix de l'école `ville` : un multiple du prix de sa 2e salle.
static func prix(ville: String) -> float:
	var base: float = float(Equilibrage.MONTEE_PRIX.get(ville, DonneesEcoles.ECOLES[ville]["prix_salle"]))
	return roundf(base * (1.0 - EtatJeu.renaissance.remise_montee()))


## Ce que propose la conseillère : {"ville": id, "prix": montant}, ou {} s'il n'y a rien à proposer
## (salles encore fermées, ou dernière école).
static func proposition(modele: ModeleEcole) -> Dictionary:
	var suivante := DonneesEcoles.voisine(modele.id, 1)
	if suivante == "" or not toutes_salles(modele):
		return {}
	return {"ville": suivante, "prix": prix(suivante)}


## Paie et renvoie l'école suivante, ou "" si ce n'est pas possible (rien à proposer, argent insuffisant).
static func acheter(modele: ModeleEcole, portefeuille: Portefeuille) -> String:
	var offre := proposition(modele)
	if offre.is_empty() or not portefeuille.depenser(float(offre["prix"])):
		return ""
	return str(offre["ville"])