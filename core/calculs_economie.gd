class_name CalculsEconomie
extends RefCounted
## Formules économiques pures (sans état, testables en headless).


## Revenu continu en €/s.
static func revenu_par_seconde(eleves: int, frais_par_eleve_s: float, multiplicateur: float = 1.0) -> float:
	return maxf(0.0, float(eleves) * frais_par_eleve_s * multiplicateur)
