class_name Startup
extends RefCounted
## La start-up de Kévin : on lui confie de l'argent, il le dépense sous nos yeux. Logique pure.

var portefeuille: Portefeuille
var stats: Dictionary
var rng := RandomNumberGenerator.new()

## Partie en cours (non sauvegardée : quitter, c'est perdre la mise).
var mise: float = 0.0
var valeur: float = 0.0
var tours: int = 0
var en_cours: bool = false

## Monuments de la honte plantés devant les écoles.
var monuments: Array[String] = []
var investi_total: float = 0.0
var recupere_total: float = 0.0


func _init(p_portefeuille: Portefeuille, p_stats: Dictionary = {}) -> void:
	portefeuille = p_portefeuille
	stats = p_stats
	rng.randomize()


func investir(montant: float) -> bool:
	if en_cours or montant < Equilibrage.KEVIN_MISE_MINI or not portefeuille.depenser(montant):
		return false
	mise = montant
	valeur = montant * (1.0 - Equilibrage.KEVIN_FRAIS)
	tours = 0
	en_cours = true
	investi_total += montant
	stats["investissements"] = float(stats.get("investissements", 0.0)) + 1.0
	return true


## Une ligne du relevé. Renvoie {"type", "variante", "variation", "fini": ""|"faillite"|"rachat",
## "monument"}.
func tour() -> Dictionary:
	if not en_cours:
		return {}
	tours += 1
	var t := rng.randf()
	var type := "depense"
	for cle: String in Equilibrage.KEVIN_EVENEMENTS:
		t -= float(Equilibrage.KEVIN_EVENEMENTS[cle][0])
		if t <= 0.0:
			type = cle
			break
	var evenement: Array = Equilibrage.KEVIN_EVENEMENTS[type]
	var avant := valeur
	valeur *= float(evenement[1])
	var r := {"type": type, "variante": rng.randi_range(1, int(evenement[2])), "variation": valeur - avant,
		"fini": "", "monument": ""}
	if type == "rachat":
		r["fini"] = "rachat"
		retirer()
	elif tours >= Equilibrage.KEVIN_TOURS_MAX or valeur < mise * Equilibrage.KEVIN_FAILLITE:
		r["fini"] = "faillite"
		r["monument"] = _faillite()
	return r


## « Retirer mes billes » : récupère ce qui reste. Renvoie la somme.
func retirer() -> float:
	if not en_cours:
		return 0.0
	en_cours = false
	var somme := valeur
	valeur = 0.0
	recupere_total += somme
	# Comme au casino, cet argent ne compte pas dans « l'argent gagné » par l'école.
	portefeuille.argent += somme
	portefeuille.change.emit(portefeuille.argent, somme)
	return somme


## Quitter en pleine partie : Kévin garde tout.
func abandonner() -> String:
	return _faillite() if en_cours else ""


func _faillite() -> String:
	en_cours = false
	valeur = 0.0
	stats["faillites"] = float(stats.get("faillites", 0.0)) + 1.0
	for m in DonneesQuartier.MONUMENTS:
		if not monuments.has(m):
			monuments.append(m)
			return m
	return ""


func vers_dictionnaire() -> Dictionary:
	return {"monuments": monuments.duplicate(), "investi": investi_total, "recupere": recupere_total}


func depuis_dictionnaire(d: Dictionary) -> void:
	monuments.clear()
	var m: Variant = d.get("monuments")
	if m is Array:
		for id: Variant in m:
			if id is String and DonneesQuartier.MONUMENTS.has(id) and not monuments.has(id):
				monuments.append(id)
	var i: Variant = d.get("investi", 0.0)
	var r: Variant = d.get("recupere", 0.0)
	investi_total = maxf(float(i), 0.0) if i is int or i is float else 0.0
	recupere_total = maxf(float(r), 0.0) if r is int or r is float else 0.0
