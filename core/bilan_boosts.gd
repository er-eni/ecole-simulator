class_name BilanBoosts
extends RefCounted
## Tous les bonus dont profite le joueur, rangés par origine, pour l'onglet « Mes boosts » de la tablette.
## Renvoie des sections {"titre", "lignes"} ; lecture seule de l'état de la partie.

## Effets des cartes et des boosts, dans l'ordre d'affichage. Les « points » et « secondes » ne sont pas des %.
const EFFETS: Array[String] = ["frais", "primes", "arrivees", "xp", "vitesse", "maintien", "satisfaction", "pannes",
	"dechets", "rush_duree", "linkedin", "pauses", "dore", "dore_gain"]
const EFFETS_BRUTS: Array[String] = ["satisfaction", "rush_duree"]


## Multiplicateur des revenus qui ne s'éteint jamais (cartes, renaissance, voitures).
static func revenus_permanents() -> float:
	return (1.0 + EtatJeu.cartes.bonus("frais")) * EtatJeu.renaissance.multiplicateur() * EtatJeu.garage.multiplicateur()


static func sections() -> Array[Dictionary]:
	var liste: Array[Dictionary] = [
		{"titre": Textes.t("boosts.cartes"), "lignes": _cartes()},
		{"titre": Textes.t("boosts.renaissance", {"nombre": EtatJeu.renaissance.nombre}), "lignes": _renaissance()},
		{"titre": Textes.t("boosts.personnage"), "lignes": _personnage()},
		{"titre": Textes.t("boosts.temporaires"), "lignes": _temporaires()},
	]
	for s: Dictionary in liste:
		if (s["lignes"] as Array).is_empty():
			(s["lignes"] as Array).append(Textes.t("boosts.aucun"))
	return liste


static func ligne_effet(effet: String, valeur: float) -> String:
	var affiche := roundi(valeur) if EFFETS_BRUTS.has(effet) else roundi(valeur * 100.0)
	return Textes.t("boosts.effet." + effet, {"valeur": affiche})


static func _cartes() -> Array[String]:
	var lignes: Array[String] = []
	for effet in EFFETS:
		var v := EtatJeu.cartes.bonus(effet)
		if v > 0.0:
			lignes.append(ligne_effet(effet, v))
	return lignes


static func _renaissance() -> Array[String]:
	var lignes: Array[String] = []
	var r := EtatJeu.renaissance
	if r.points_gagnes > 0:
		lignes.append(Textes.t("boosts.points", {"valeur": roundi(Equilibrage.RENAISSANCE_BONUS_PAR_POINT * r.points_gagnes * 100.0),
			"points": r.points_gagnes}))
	for id: String in DonneesRenaissance.ORDRE:
		if r.niveau(id) > 0:
			lignes.append(Textes.t("boosts.boost", {"nom": Textes.t("renaissance.%s.nom" % id), "niveau": r.niveau(id),
				"desc": Textes.t("renaissance.%s.desc" % id)}))
	return lignes


static func _personnage() -> Array[String]:
	var lignes: Array[String] = []
	var p := EtatJeu.profil
	if p.niveau("cartons") > 0 or EtatJeu.mobilite.cartons_en_plus() > 0:
		lignes.append(Textes.t("perso.cartons_etat", {"valeur": p.capacite_cartons()}))
	if p.niveau("mains") > 0:
		lignes.append(Textes.t("perso.mains_etat", {"valeur": roundi((Equilibrage.MAINTIEN_FACTEURS[0] / p.facteur_maintien() - 1.0) * 100.0)}))
	if p.niveau("prime") > 0:
		lignes.append(Textes.t("boosts.prime"))
	if EtatJeu.peche.possede_canne():
		lignes.append(Textes.t("boosts.canne", {"niveau": EtatJeu.peche.canne,
			"chance": CarnetPeche.pourcent(Peche.chance("legendaire", EtatJeu.peche.niveau()))}))
	if not EtatJeu.garage.voitures.is_empty():
		lignes.append(Textes.t("boosts.voitures", {"nombre": EtatJeu.garage.voitures.size(),
			"valeur": roundi((EtatJeu.garage.multiplicateur() - 1.0) * 100.0)}))
	if EtatJeu.mobilite.facteur_vitesse() > 1.0:
		lignes.append(Textes.t("boosts.mobilite", {"nom": Textes.t("mobilite." + EtatJeu.mobilite.actif),
			"valeur": roundi((EtatJeu.mobilite.facteur_vitesse() - 1.0) * 100.0)}))
	return lignes


static func _temporaires() -> Array[String]:
	var lignes: Array[String] = []
	var facteur := Economie.bonus_temporaires()
	if facteur > 1.0:
		lignes.append(Textes.t("boosts.revenus_moment", {"facteur": "%.1f" % facteur}))
	if EtatJeu.boulangerie.bonus_satisfaction() > 0.0:
		lignes.append(ligne_effet("satisfaction", EtatJeu.boulangerie.bonus_satisfaction()))
	if EtatJeu.boulangerie.facteur_vitesse() * EtatJeu.pauses.facteur_vitesse() > 1.0:
		lignes.append(ligne_effet("vitesse", EtatJeu.boulangerie.facteur_vitesse() * EtatJeu.pauses.facteur_vitesse() - 1.0))
	if EtatJeu.ecole().evenements.salon_actif():
		lignes.append(Textes.t("boosts.salon", {"facteur": roundi(Equilibrage.SALON_FACTEUR),
			"secondes": ceili(EtatJeu.ecole().evenements.salon_restant)}))
	return lignes
