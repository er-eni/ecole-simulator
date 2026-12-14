class_name Peche
extends RefCounted
## La canne à pêche (achetée à la cabane du lac, puis améliorée) et le carnet des poissons attrapés. Règles pures.

signal change

var portefeuille: Portefeuille
## 0 : pas de canne ; 1 : la canne de base ; puis une valeur de plus par amélioration.
var canne: int = 0
## id de poisson -> {"n": nombre attrapé, "kg": record}.
var prises: Dictionary = {}


func _init(p_portefeuille: Portefeuille) -> void:
	portefeuille = p_portefeuille


func possede_canne() -> bool:
	return canne > 0


## Améliorations achetées (0 à la canne de base).
func niveau() -> int:
	return maxi(canne - 1, 0)


static func niveau_max() -> int:
	return Equilibrage.PECHE_AMELIORATIONS_PRIX.size()


## Prix de la canne, puis de la prochaine amélioration ; -1 quand tout est acheté.
func prix_suivant() -> float:
	if canne == 0:
		return Equilibrage.PECHE_CANNE_PRIX
	return -1.0 if niveau() >= niveau_max() else float(Equilibrage.PECHE_AMELIORATIONS_PRIX[niveau()])


func acheter() -> bool:
	var prix := prix_suivant()
	if prix < 0.0 or not portefeuille.depenser(prix):
		return false
	canne += 1
	change.emit()
	return true


## Chance (0 à 1) d'attraper un poisson de cette rareté avec une canne à ce niveau.
static func chance(rarete: String, au_niveau: int) -> float:
	var total := 0.0
	for r: String in DonneesPoissons.RARETES:
		total += _poids(r, au_niveau)
	return _poids(rarete, au_niveau) / total


static func _poids(rarete: String, au_niveau: int) -> float:
	return float(Equilibrage.PECHE_POIDS[rarete]) + float(Equilibrage.PECHE_POIDS_PAR_NIVEAU[rarete]) * au_niveau


## Un poisson mord : la rareté, l'espèce puis le poids sont tirés au hasard. {id, kg, nouveau}.
func pecher(hasard: RandomNumberGenerator) -> Dictionary:
	var prise := tirer(hasard, niveau())
	return enregistrer(str(prise["id"]), float(prise["kg"]))


## Tire un poisson avec une canne à ce niveau, sans l'inscrire au carnet : {id, kg}.
static func tirer(hasard: RandomNumberGenerator, au_niveau: int) -> Dictionary:
	var tirage := hasard.randf()
	var rarete: String = DonneesPoissons.RARETES[0]
	for r: String in DonneesPoissons.RARETES:
		tirage -= chance(r, au_niveau)
		if tirage < 0.0:
			rarete = r
			break
	var especes := DonneesPoissons.de_rarete(rarete)
	var id: String = especes[hasard.randi() % especes.size()]
	var bornes: Array = DonneesPoissons.POISSONS[id]["kg"]
	var kg := snappedf(hasard.randf_range(float(bornes[0]), float(bornes[1])), 0.01)
	return {"id": id, "kg": kg}


## Note une prise dans le carnet. « nouveau » : première fois pour cette espèce.
func enregistrer(id: String, kg: float) -> Dictionary:
	var nouveau := not prises.has(id)
	var ancienne: Dictionary = prises.get(id, {"n": 0, "kg": 0.0})
	prises[id] = {"n": int(ancienne["n"]) + 1, "kg": maxf(float(ancienne["kg"]), kg)}
	change.emit()
	return {"id": id, "kg": kg, "nouveau": nouveau}


## Nombre d'espèces déjà attrapées.
func especes_trouvees() -> int:
	return prises.size()


func vers_dictionnaire() -> Dictionary:
	return {"canne": canne, "prises": prises.duplicate(true)}


func depuis_dictionnaire(d: Dictionary) -> void:
	canne = clampi(int(_n(d.get("canne"))), 0, niveau_max() + 1)
	prises = {}
	var p: Variant = d.get("prises")
	if p is Dictionary:
		for id: Variant in p:
			var e: Variant = p[id]
			if id is String and DonneesPoissons.POISSONS.has(id) and e is Dictionary and int(_n(e.get("n"))) > 0:
				prises[id] = {"n": int(_n(e.get("n"))), "kg": maxf(_n(e.get("kg")), 0.0)}


static func _n(v: Variant) -> float:
	if v is int or v is float:
		var f := float(v)
		return f if is_finite(f) else 0.0
	return 0.0