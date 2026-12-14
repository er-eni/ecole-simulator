class_name DonneesQuartier
extends RefCounted
## Le quartier de l'autre côté de la route : quels lieux apparaissent à partir de quelle ville.
## Un lieu ouvert dans une ville reste ouvert dans les suivantes.

const LIEUX: Dictionary = {
	"armurerie": "nantes",
	"boutique": "nantes",
	"boulangerie": "quimper",
	"petanque": "quimper",
	"kevin": "quimper",
	"fastfood": "bordeaux",
	"basket": "bordeaux",
	"salon": "lyon",
}

## Pâtisseries de la Maison Beurre-Salé, dans l'ordre de la vitrine.
const PATISSERIES: Array[String] = ["flan", "eclair", "kouign", "cookie", "boite"]

## Idées de Kévin et monuments de la honte (dans l'ordre où ils sont plantés).
const NB_IDEES := 4
const MONUMENTS: Array[String] = ["babyfoot", "licorne", "statue", "trottinettes", "mouette"]


static func present(lieu: String, ville: String) -> bool:
	# En ligne, tous les lieux sont ouverts d'emblée : un nouveau doit pouvoir rejoindre la pétanque d'un ami.
	if MondeJeu.en_ligne:
		return true
	return DonneesEcoles.ORDRE.find(ville) >= DonneesEcoles.ORDRE.find(str(LIEUX[lieu]))


static func ouvert(ville: String) -> bool:
	for lieu: String in LIEUX:
		if present(lieu, ville):
			return true
	return false
