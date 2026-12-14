class_name Portefeuille
extends RefCounted
## Argent de la partie (partagé par toutes les écoles).

signal change(argent: float, delta: float)

var argent: float = 0.0
var total_gagne: float = 0.0


func ajouter(montant: float) -> void:
	if montant == 0.0 or not is_finite(montant):
		return
	argent += montant
	if montant > 0.0:
		total_gagne += montant
	change.emit(argent, montant)


## Rend de l'argent déjà dépensé (achat annulé) : ce n'est pas un gain, le total gagné ne bouge pas.
func rembourser(montant: float) -> void:
	if montant <= 0.0 or not is_finite(montant):
		return
	argent += montant
	change.emit(argent, montant)


func peut_payer(montant: float) -> bool:
	return montant >= 0.0 and montant <= argent + 1e-6


## Dépense si possible. Renvoie false si l'argent est insuffisant.
func depenser(montant: float) -> bool:
	if not peut_payer(montant):
		return false
	argent = maxf(argent - montant, 0.0)
	change.emit(argent, -montant)
	return true
