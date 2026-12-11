class_name Pauses
extends RefCounted
## Pauses de la salle de repos : la clope (très rapide, puis nauséeux) et le café (un peu plus
## rapide). La recharge démarre à la prise. Logique pure.

const TYPES: Array[String] = ["clope", "cafe"]

var stats: Dictionary
var cartes: Cartes
var recharges: Dictionary = {"clope": 0.0, "cafe": 0.0}
var clope_s: float = 0.0
var nausee_s: float = 0.0
var cafe_s: float = 0.0


func _init(p_stats: Dictionary = {}, p_cartes: Cartes = null) -> void:
	stats = p_stats
	cartes = p_cartes


## Disponibles après quelques diplômés.
func debloquees() -> bool:
	return float(stats.get("eleves_diplomes", 0.0)) >= Equilibrage.PAUSES_DIPLOMES_REQUIS


func recharge(type: String) -> float:
	return float(recharges[type])


func recharge_totale(type: String) -> float:
	var base := Equilibrage.CLOPE_RECHARGE_S if type == "clope" else Equilibrage.CAFE_RECHARGE_S
	var reduction := cartes.bonus("pauses") if cartes != null else 0.0
	return base * (1.0 - minf(reduction, 0.6))


func prendre(type: String) -> bool:
	if not TYPES.has(type) or recharge(type) > 0.0:
		return false
	recharges[type] = recharge_totale(type)
	if type == "clope":
		clope_s = Equilibrage.CLOPE_DUREE_S
		nausee_s = 0.0
	else:
		cafe_s = Equilibrage.CAFE_DUREE_S
	stats["pauses_prises"] = float(stats.get("pauses_prises", 0.0)) + 1.0
	return true


## Multiplicateur de vitesse à pied.
func facteur_vitesse() -> float:
	if nausee_s > 0.0:
		return Equilibrage.NAUSEE_VITESSE
	var f := Equilibrage.CLOPE_VITESSE if clope_s > 0.0 else 1.0
	return f * (Equilibrage.CAFE_VITESSE if cafe_s > 0.0 else 1.0)


## 0..1 : force du tangage et de la teinte verdâtre (s'estompe sur la fin).
func intensite_nausee() -> float:
	return clampf(nausee_s / 1.5, 0.0, 1.0)


func avancer(delta: float) -> void:
	for type in TYPES:
		recharges[type] = maxf(recharge(type) - delta, 0.0)
	cafe_s = maxf(cafe_s - delta, 0.0)
	if clope_s > 0.0:
		clope_s -= delta
		if clope_s <= 0.0:
			nausee_s = maxf(Equilibrage.NAUSEE_DUREE_S + clope_s, 0.0)
			clope_s = 0.0
	else:
		nausee_s = maxf(nausee_s - delta, 0.0)


func vers_dictionnaire() -> Dictionary:
	return recharges.duplicate()


func depuis_dictionnaire(d: Dictionary) -> void:
	for type in TYPES:
		var v: Variant = d.get(type, 0.0)
		var s := float(v) if v is int or v is float else 0.0
		recharges[type] = clampf(s if is_finite(s) else 0.0, 0.0,
			Equilibrage.CLOPE_RECHARGE_S if type == "clope" else Equilibrage.CAFE_RECHARGE_S)
