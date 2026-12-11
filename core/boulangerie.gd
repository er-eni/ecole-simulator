class_name Boulangerie
extends RefCounted
## Maison Beurre-Salé : stock des fournées, effets des pâtisseries et crise de foie. Logique pure.

signal fournee

var portefeuille: Portefeuille
var stats: Dictionary
var cartes: Cartes
var pauses: Pauses

var stock: Dictionary = {}
var fournee_s: float = Equilibrage.FOURNEE_INTERVALLE_S
var flan_s: float = 0.0
var eclair_s: float = 0.0
var cookie_s: float = 0.0
## Nombre de gâteaux pas encore digérés.
var gourmandise: float = 0.0


func _init(p_portefeuille: Portefeuille, p_stats: Dictionary, p_cartes: Cartes, p_pauses: Pauses) -> void:
	portefeuille = p_portefeuille
	stats = p_stats
	cartes = p_cartes
	pauses = p_pauses
	_remplir()


## « revenu » : revenus par seconde hors bonus temporaires ; « facteur » : facteur de prix de la ville.
static func prix(id: String, revenu: float, facteur: float) -> float:
	var p: Dictionary = Equilibrage.PATISSERIES[id]
	return roundf(maxf(float(p["mini"]) * facteur, revenu * float(p["secondes"])))


## "" si on peut acheter, sinon la raison : "stock", "argent", "carte" ou "calme".
func refus(id: String, montant: float, ecole: ModeleEcole) -> String:
	if int(stock.get(id, 0)) <= 0:
		return "stock"
	if id == "kouign" and cartes.garantie_rare:
		return "carte"
	if id == "boite" and not (ecole.greve or ecole.greve_eleves):
		return "calme"
	return "" if portefeuille.peut_payer(montant) else "argent"


## Achète et mange (ou offre) la pâtisserie. Renvoie "ok", "foie" (crise de foie) ou le refus.
func acheter(id: String, montant: float, ecole: ModeleEcole) -> String:
	var raison := refus(id, montant, ecole)
	if raison != "":
		return raison
	portefeuille.depenser(montant)
	stock[id] = int(stock[id]) - 1
	stats["patisseries_mangees"] = float(stats.get("patisseries_mangees", 0.0)) + 1.0
	match id:
		"flan":
			flan_s = Equilibrage.FLAN_DUREE_S
			pauses.nausee_s = maxf(pauses.nausee_s, Equilibrage.FLAN_NAUSEE_S)
			pauses.clope_s = 0.0
		"eclair":
			eclair_s = Equilibrage.ECLAIR_DUREE_S
		"kouign":
			cartes.garantir_rare()
		"cookie":
			cookie_s = Equilibrage.COOKIE_DUREE_S
		"boite":
			ecole.calmer_greve()
			return "ok"   # pour les profs : rien à digérer
	gourmandise += 1.0
	if gourmandise > Equilibrage.FOIE_MAX:
		gourmandise = 0.0
		pauses.nausee_s = Equilibrage.FOIE_NAUSEE_S
		pauses.clope_s = 0.0
		return "foie"
	return "ok"


func multiplicateur_revenus() -> float:
	return Equilibrage.COOKIE_REVENUS if cookie_s > 0.0 else 1.0


func facteur_vitesse() -> float:
	return Equilibrage.ECLAIR_VITESSE if eclair_s > 0.0 else 1.0


## Multiplicateur de la durée des actions à maintenir.
func facteur_maintien() -> float:
	return Equilibrage.ECLAIR_MAINTIEN if eclair_s > 0.0 else 1.0


func bonus_satisfaction() -> float:
	return Equilibrage.FLAN_SATISFACTION if flan_s > 0.0 else 0.0


func nouvelle_fournee() -> void:
	fournee_s = Equilibrage.FOURNEE_INTERVALLE_S
	_remplir()
	fournee.emit()


func avancer(delta: float) -> void:
	flan_s = maxf(flan_s - delta, 0.0)
	eclair_s = maxf(eclair_s - delta, 0.0)
	cookie_s = maxf(cookie_s - delta, 0.0)
	gourmandise = maxf(gourmandise - delta / Equilibrage.DIGESTION_S, 0.0)
	fournee_s -= delta
	if fournee_s <= 0.0:
		nouvelle_fournee()


func _remplir() -> void:
	for id in DonneesQuartier.PATISSERIES:
		stock[id] = int(Equilibrage.PATISSERIES[id]["stock"])


func vers_dictionnaire() -> Dictionary:
	return {"stock": stock.duplicate(), "fournee_s": fournee_s}


func depuis_dictionnaire(d: Dictionary) -> void:
	var s: Variant = d.get("stock")
	if s is Dictionary:
		for id in DonneesQuartier.PATISSERIES:
			var v: Variant = s.get(id, stock[id])
			if v is int or v is float:
				stock[id] = clampi(int(v), 0, int(Equilibrage.PATISSERIES[id]["stock"]))
	var f: Variant = d.get("fournee_s", fournee_s)
	if (f is int or f is float) and is_finite(float(f)):
		fournee_s = clampf(float(f), 0.0, Equilibrage.FOURNEE_INTERVALLE_S)
