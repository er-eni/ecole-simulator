class_name ReglesMaisons
extends RefCounted
## Règles des maisons du centre, sans scène ni réseau : qui possède quelle parcelle, où en est un chantier, ce qui
## empêche d'acheter ou de construire. Le serveur fait foi (serveur/src/maisons.js) ; le jeu s'en sert pour griser
## les boutons et afficher les chantiers. « maisons » : la liste reçue du serveur, [{p, nom, maison, cible, fin}]
## (maison = modèle terminé ou "", cible = modèle en chantier ou "", fin = fin du chantier en secondes de l'horloge du serveur).


## L'entrée d'un joueur (ou {} s'il n'a pas de parcelle).
static func entree_de(maisons: Array[Dictionary], nom: String) -> Dictionary:
	for e in maisons:
		if str(e["nom"]) == nom:
			return e
	return {}


## L'entrée de la parcelle p (ou {} si elle est à vendre).
static func entree_parcelle(maisons: Array[Dictionary], p: int) -> Dictionary:
	for e in maisons:
		if int(e["p"]) == p:
			return e
	return {}


## Ce qu'on voit sur une parcelle à l'heure donnée : {maison, chantier, reste_s, progression}.
## Un chantier dont l'heure de fin est passée est une maison terminée (comme côté serveur).
static func etat_visuel(entree: Dictionary, heure_s: float) -> Dictionary:
	var maison := str(entree.get("maison", ""))
	var cible := str(entree.get("cible", ""))
	var fin := float(entree.get("fin", 0.0))
	if cible != "" and fin <= heure_s:
		return {"maison": cible, "chantier": "", "reste_s": 0.0, "progression": 1.0}
	if cible == "":
		return {"maison": maison, "chantier": "", "reste_s": 0.0, "progression": 1.0}
	var duree := DonneesMaisons.duree_s(cible)
	var reste := fin - heure_s
	return {"maison": "", "chantier": cible, "reste_s": reste, "progression": clampf(1.0 - reste / duree, 0.0, 1.0)}


## Ce qui empêche d'acheter la parcelle p : "" si c'est possible, sinon « format », « deja » (déjà une parcelle),
## « prise » ou « argent ».
static func refus_parcelle(argent: float, maisons: Array[Dictionary], nom: String, p: int) -> String:
	if p < 0 or p >= DonneesMaisons.nombre():
		return "format"
	if not entree_de(maisons, nom).is_empty():
		return "deja"
	if not entree_parcelle(maisons, p).is_empty():
		return "prise"
	if argent < DonneesMaisons.prix_parcelle():
		return "argent"
	return ""


## Ce qui empêche de construire le modèle « id » : "" si c'est possible, sinon « format », « sans_parcelle »,
## « en_cours » (un chantier à la fois), « deja » (c'est déjà cette maison) ou « argent ».
static func refus_construction(argent: float, maisons: Array[Dictionary], nom: String, id: String, heure_s: float) -> String:
	if not DonneesMaisons.existe(id):
		return "format"
	var entree := entree_de(maisons, nom)
	if entree.is_empty():
		return "sans_parcelle"
	var etat := etat_visuel(entree, heure_s)
	if str(etat["chantier"]) != "":
		return "en_cours"
	if str(etat["maison"]) == id:
		return "deja"
	if argent < DonneesMaisons.prix(id):
		return "argent"
	return ""
