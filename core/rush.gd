class_name Rush
extends RefCounted
## Combo « Rush » : enchaîner les actions à la main multiplie les revenus. Gère aussi la
## « folie » offerte par un prospect doré. Logique pure, non sauvegardée.

signal palier_change(palier: int)

var stats: Dictionary
var cartes: Cartes
var enchainees: int = 0
var reste_s: float = 0.0
var folie_s: float = 0.0


func _init(p_stats: Dictionary = {}, p_cartes: Cartes = null) -> void:
	stats = p_stats
	cartes = p_cartes


## Disponible après le premier diplômé.
func debloque() -> bool:
	return float(stats.get("eleves_diplomes", 0.0)) >= 1.0


func fenetre_s() -> float:
	return Equilibrage.RUSH_FENETRE_S + (cartes.bonus("rush_duree") if cartes != null else 0.0)


## 0 = pas de rush, puis 1, 2, 3.
func palier() -> int:
	var p := 0
	for seuil: int in Equilibrage.RUSH_SEUILS:
		if enchainees >= seuil:
			p += 1
	return p


func multiplicateur_combo() -> float:
	var p := palier()
	return 1.0 if p == 0 else Equilibrage.RUSH_MULTIPLICATEURS[p - 1]


## Facteur total appliqué aux revenus.
func multiplicateur() -> float:
	return multiplicateur_combo() * (Equilibrage.DORE_FOLIE_FACTEUR if folie_s > 0.0 else 1.0)


## Une action réussie par le joueur lui-même (jamais par un employé).
func action() -> void:
	if not debloque():
		return
	var avant := palier()
	enchainees += 1
	reste_s = fenetre_s()
	if palier() != avant:
		if avant == 0:
			stats["rushs"] = float(stats.get("rushs", 0.0)) + 1.0
		palier_change.emit(palier())


func lancer_folie() -> void:
	folie_s = Equilibrage.DORE_FOLIE_S


func avancer(delta: float) -> void:
	folie_s = maxf(folie_s - delta, 0.0)
	if reste_s <= 0.0:
		return
	reste_s = maxf(reste_s - delta, 0.0)
	if reste_s <= 0.0:
		var avant := palier()
		enchainees = 0
		if avant > 0:
			palier_change.emit(0)
