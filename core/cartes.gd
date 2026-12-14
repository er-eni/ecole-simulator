class_name Cartes
extends RefCounted
## Cartes de promotion possédées (communes à toutes les villes). Logique pure.

signal choisie(id: String)

var stats: Dictionary
var rng := RandomNumberGenerator.new()
## id -> nombre d'exemplaires
var possedees: Dictionary = {}
var choisies: int = 0
## Les trois cartes proposées en ce moment (conservées tant qu'on n'a pas choisi).
var offre: Array[String] = []
## Kouign-amann : la prochaine offre ne contient que des cartes rares ou légendaires.
var garantie_rare: bool = false


func _init(p_stats: Dictionary = {}) -> void:
	stats = p_stats
	rng.randomize()


## Nombre total de diplômés demandé pour la carte numéro k (0, 1, 2…) : 4, 10, 18, 28…
static func seuil(k: int) -> int:
	return Equilibrage.CARTES_PREMIER_SEUIL * (k + 1) + Equilibrage.CARTES_CROISSANCE * k * (k + 1) / 2


func diplomes() -> int:
	# « cartes_base » : diplômés déjà comptés avant la dernière renaissance (les cartes repartent de zéro).
	return maxi(int(stats.get("eleves_diplomes", 0.0)) - int(stats.get("cartes_base", 0.0)), 0)


func en_attente() -> bool:
	return diplomes() >= seuil(choisies)


## Somme des bonus d'un effet sur toutes les cartes possédées.
func bonus(effet: String) -> float:
	var total := 0.0
	for id: String in possedees:
		var c: Dictionary = DonneesCartes.LISTE[id]
		if c["effet"] == effet:
			total += float(c["valeur"]) * int(possedees[id])
	return total


## Les trois cartes à proposer (tirage selon la rareté, sans doublon).
func proposer() -> Array[String]:
	if not offre.is_empty():
		return offre
	var restantes: Array = DonneesCartes.LISTE.keys()
	if garantie_rare:
		restantes = restantes.filter(func(id: String) -> bool: return int(DonneesCartes.LISTE[id]["rarete"]) >= 1)
	while offre.size() < 3 and not restantes.is_empty():
		var total := 0.0
		for id: String in restantes:
			total += _poids(id)
		var tirage := rng.randf() * total
		var prise: String = restantes[restantes.size() - 1]
		for id: String in restantes:
			tirage -= _poids(id)
			if tirage <= 0.0:
				prise = id
				break
		restantes.erase(prise)
		offre.append(prise)
	return offre


func choisir(id: String) -> bool:
	if not en_attente() or not offre.has(id):
		return false
	possedees[id] = int(possedees.get(id, 0)) + 1
	choisies += 1
	offre.clear()
	garantie_rare = false
	stats["cartes_choisies"] = float(stats.get("cartes_choisies", 0.0)) + 1.0
	choisie.emit(id)
	return true


## Si une offre attend déjà, elle est retirée pour être tirée à nouveau.
func garantir_rare() -> void:
	garantie_rare = true
	offre.clear()


func _poids(id: String) -> float:
	return Equilibrage.CARTES_POIDS_RARETE[int(DonneesCartes.LISTE[id]["rarete"])]


func vers_dictionnaire() -> Dictionary:
	return {"possedees": possedees.duplicate(), "choisies": choisies, "offre": offre.duplicate(), "rare": garantie_rare}


func depuis_dictionnaire(d: Dictionary) -> void:
	possedees.clear()
	var p: Variant = d.get("possedees")
	if p is Dictionary:
		for id: Variant in p:
			if id is String and DonneesCartes.LISTE.has(id) and (p[id] is int or p[id] is float):
				possedees[id] = maxi(int(p[id]), 0)
	var c: Variant = d.get("choisies", 0)
	choisies = maxi(int(c) if c is int or c is float else 0, 0)
	offre.clear()
	garantie_rare = bool(d.get("rare", false))
	var o: Variant = d.get("offre")
	if o is Array:
		for id: Variant in o:
			if id is String and DonneesCartes.LISTE.has(id) and not offre.has(id) and offre.size() < 3:
				offre.append(id)
