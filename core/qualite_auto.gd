class_name QualiteAuto
extends RefCounted
## Décide du niveau de qualité d'affichage (0 = pleine … 3 = minimale) d'après les images par seconde réellement mesurées.
## Logique pure : l'autoload Qualite lui donne le temps écoulé de chaque image et applique le niveau qu'elle choisit.
## Baisse vite (le jeu rame), remonte lentement ; un niveau qui ne tient pas allonge l'attente avant d'y retourner.

const NIVEAU_MAX := 3

var niveau: int = 0
## Dernière mesure d'images par seconde (sur la dernière fenêtre complète).
var ips: float = 0.0

var _temps: float = 0.0
var _images: int = 0
var _stable_depuis: float = 0.0
var _attente: float = Equilibrage.QUALITE_ATTENTE_REMONTEE_S
var _vient_de_monter: bool = false


## À appeler à chaque image avec sa durée. Renvoie vrai quand le niveau vient de changer.
func echantillon(delta: float) -> bool:
	# Un à-coup isolé (chargement, fenêtre en arrière-plan) ne dit rien de la fluidité : on repart de zéro.
	if delta > 0.5:
		_temps = 0.0
		_images = 0
		return false
	_temps += delta
	_images += 1
	_stable_depuis += delta
	if _temps < Equilibrage.QUALITE_ECHANTILLON_S:
		return false
	ips = float(_images) / _temps
	_temps = 0.0
	_images = 0
	return _decider()


func _decider() -> bool:
	if ips < Equilibrage.QUALITE_IPS_BAS and niveau < NIVEAU_MAX:
		if _vient_de_monter:
			# Le niveau d'avant ne tenait pas : on attend plus longtemps avant de réessayer.
			_attente = minf(_attente * 2.0, Equilibrage.QUALITE_ATTENTE_MAX_S)
		_vient_de_monter = false
		niveau += 1
		_stable_depuis = 0.0
		return true
	_vient_de_monter = false
	if ips > Equilibrage.QUALITE_IPS_HAUT and niveau > 0 and _stable_depuis >= _attente:
		niveau -= 1
		_stable_depuis = 0.0
		_vient_de_monter = true
		return true
	if ips < Equilibrage.QUALITE_IPS_HAUT:
		_stable_depuis = 0.0 if niveau == 0 else minf(_stable_depuis, _attente * 0.5)
	return false


func reinitialiser() -> void:
	niveau = 0
	ips = 0.0
	_temps = 0.0
	_images = 0
	_stable_depuis = 0.0
	_attente = Equilibrage.QUALITE_ATTENTE_REMONTEE_S
	_vient_de_monter = false
