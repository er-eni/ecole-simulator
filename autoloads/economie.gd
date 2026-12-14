extends Node
## Fait avancer toutes les écoles en parallèle Rien n'est gagné quand le jeu est fermé.

## Multiplicateur global (la renaissance et le garage s'y ajoutent ; le Rush est appliqué en plus).
var multiplicateur_global: float = 1.0


## Revenu continu total (frais de scolarité de toutes les écoles), en €/s.
func revenu_par_seconde() -> float:
	var total := 0.0
	for e: ModeleEcole in EtatJeu.ecoles.values():
		total += e.revenu_par_seconde()
	return total


## Rush, prospect doré, cookie et menu complet.
func bonus_temporaires() -> float:
	return EtatJeu.rush.multiplicateur() * EtatJeu.boulangerie.multiplicateur_revenus() * EtatJeu.fast_food.multiplicateur_revenus()


## Revenus par seconde sans les bonus temporaires : sert à fixer les prix et les primes du quartier.
func revenu_de_base() -> float:
	return revenu_par_seconde() / maxf(bonus_temporaires(), 1.0)


func _process(delta: float) -> void:
	if not EtatJeu.partie_en_cours:
		return
	for e: ModeleEcole in EtatJeu.ecoles.values():
		e.multiplicateur_externe = multiplicateur_global * EtatJeu.renaissance.multiplicateur() * EtatJeu.garage.multiplicateur() * bonus_temporaires()
		if e == EtatJeu.ecole():
			e.avancer(delta)
		else:
			e.avancer_abstrait(delta)
