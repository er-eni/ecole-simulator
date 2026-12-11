class_name Garage
extends RefCounted
## Permis de conduire et voitures du joueur (communs à toutes les villes). Logique pure.

signal change

var portefeuille: Portefeuille
var stats: Dictionary
var permis: bool = false
## Code de la route réussi (il reste l'épreuve du rond-point).
var code_ok: bool = false
var voitures: Array[String] = []
## Voiture garée devant l'école et conduite par le joueur ("" = aucune).
var active: String = ""


func _init(p_portefeuille: Portefeuille, p_stats: Dictionary = {}) -> void:
	portefeuille = p_portefeuille
	stats = p_stats


## Chaque voiture possédée fait un peu de publicité à l'école.
func multiplicateur() -> float:
	return 1.0 + Equilibrage.BONUS_PAR_VOITURE * voitures.size()


## Renvoie "" si le permis peut être acheté, sinon la raison ("deja", "argent").
func refus_permis() -> String:
	if permis:
		return "deja"
	return "" if portefeuille.peut_payer(Equilibrage.PERMIS_PRIX) else "argent"


func acheter_permis() -> bool:
	if refus_permis() != "" or not portefeuille.depenser(Equilibrage.PERMIS_PRIX):
		return false
	permis = true
	stats["permis_achetes"] = 1.0
	change.emit()
	return true


## Achète une voiture (ou reprend gratuitement une voiture déjà possédée) et la rend active.
func choisir(id: String) -> bool:
	if not permis or not Equilibrage.VOITURES.has(id) or id == active:
		return false
	if not voitures.has(id):
		if not portefeuille.depenser(float(Equilibrage.VOITURES[id]["prix"])):
			return false
		voitures.append(id)
		stats["voitures_achetees"] = float(stats.get("voitures_achetees", 0.0)) + 1.0
	active = id
	change.emit()
	return true


func vers_dictionnaire() -> Dictionary:
	return {"permis": permis, "code": code_ok, "voitures": voitures.duplicate(), "active": active}


func depuis_dictionnaire(d: Dictionary) -> void:
	permis = bool(d.get("permis", false))
	code_ok = bool(d.get("code", false))
	voitures.clear()
	var liste: Variant = d.get("voitures")
	if liste is Array:
		for v: Variant in liste:
			if v is String and Equilibrage.VOITURES.has(v) and not voitures.has(v):
				voitures.append(v)
	active = str(d.get("active", ""))
	if not voitures.has(active):
		active = "" if voitures.is_empty() else voitures[-1]
