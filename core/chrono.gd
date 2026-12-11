class_name Chrono
extends RefCounted
## Piste d'essai : passer les portes dans l'ordre, la première est aussi
## l'arrivée. Logique pure.

const RAYON_PORTE := 6.5

var portes: Array[Vector3] = []
var prochaine: int = 0
var en_cours: bool = false
var temps: float = 0.0


func _init(p_portes: Array[Vector3] = []) -> void:
	portes = p_portes


func abandonner() -> void:
	en_cours = false
	prochaine = 0
	temps = 0.0


## Renvoie "depart", "porte", "arrivee" ou "".
func avancer(delta: float, position: Vector3) -> String:
	if en_cours:
		temps += delta
	var porte := portes[prochaine]
	if Vector2(position.x - porte.x, position.z - porte.z).length() > RAYON_PORTE:
		return ""
	if not en_cours:
		en_cours = true
		temps = 0.0
		prochaine = 1
		return "depart"
	if prochaine == 0:
		en_cours = false
		return "arrivee"
	prochaine = (prochaine + 1) % portes.size()
	return "porte"
