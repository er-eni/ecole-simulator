class_name FastFood
extends RefCounted
## Récompense du coup de feu : le bonus « Menu complet », puis une pause obligatoire. Logique pure.

var menu_s: float = 0.0
var recharge_s: float = 0.0


func pret() -> bool:
	return recharge_s <= 0.0


## Fin d'un service : renvoie la durée du bonus gagné.
func terminer(servis: int) -> float:
	recharge_s = Equilibrage.BURGER_RECHARGE_S
	var duree := minf(servis * Equilibrage.MENU_PAR_BURGER_S, Equilibrage.MENU_MAX_S)
	menu_s = maxf(menu_s, duree)
	return duree


func multiplicateur_revenus() -> float:
	return Equilibrage.MENU_REVENUS if menu_s > 0.0 else 1.0


func avancer(delta: float) -> void:
	menu_s = maxf(menu_s - delta, 0.0)
	recharge_s = maxf(recharge_s - delta, 0.0)


func vers_dictionnaire() -> Dictionary:
	return {"recharge_s": recharge_s}


func depuis_dictionnaire(d: Dictionary) -> void:
	var r: Variant = d.get("recharge_s", 0.0)
	recharge_s = clampf(float(r), 0.0, Equilibrage.BURGER_RECHARGE_S) if (r is int or r is float) and is_finite(float(r)) else 0.0
