class_name Aides
extends RefCounted
## Fiches « Nouveau ! » : chacune est montrée une seule fois, quand la mécanique apparaît.
## Textes : fiche.<id>.titre / fiche.<id>.texte. Logique pure.

## Dans l'ordre de découverte.
const ORDRE: Array[String] = ["rush", "pauses", "cartes", "dore", "bureau", "casino", "quartier", "fastfood", "salon", "salon_etudiant"]

var vues: Array[String] = []
var actives: bool = true


## La mécanique est-elle arrivée dans la partie ? « dore » et « casino » sont déclenchées
## par l'événement lui-même (prospect doré présent, casino ouvert).
static func arrivee(id: String, stats: Dictionary, carte_en_attente: bool, dore_present: bool, ville: String = "") -> bool:
	match id:
		"rush":
			return float(stats.get("eleves_diplomes", 0.0)) >= 1.0
		"pauses":
			return float(stats.get("eleves_diplomes", 0.0)) >= Equilibrage.PAUSES_DIPLOMES_REQUIS
		"cartes":
			return carte_en_attente
		"dore":
			return dore_present
		"bureau":
			return float(stats.get("villes_visitees", 0.0)) >= 1.0
		"quartier":
			return ville != "" and DonneesQuartier.present("boulangerie", ville)
		"fastfood", "salon":
			return ville != "" and DonneesQuartier.present(id, ville)
	return false


## Prochaine fiche à montrer, ou "".
func prochaine(stats: Dictionary, carte_en_attente: bool, dore_present: bool, ville: String = "") -> String:
	if not actives:
		return ""
	# Le prospect doré n'attend pas : sa fiche passe devant.
	if dore_present and not vues.has("dore"):
		return "dore"
	for id in ORDRE:
		if not vues.has(id) and arrivee(id, stats, carte_en_attente, dore_present, ville):
			return id
	return ""


func marquer(id: String) -> void:
	if ORDRE.has(id) and not vues.has(id):
		vues.append(id)


func vers_dictionnaire() -> Dictionary:
	return {"vues": vues.duplicate(), "actives": actives}


func depuis_dictionnaire(d: Dictionary) -> void:
	vues.clear()
	var v: Variant = d.get("vues")
	if v is Array:
		for id: Variant in v:
			if id is String:
				marquer(id)
	actives = bool(d.get("actives", true))
