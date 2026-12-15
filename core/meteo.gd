class_name Meteo
extends RefCounted
## Le temps qu'il fait : le même pour tous les joueurs, sans serveur. Il se déduit de l'heure UTC : chaque bloc de
## METEO_BLOC_S secondes a son temps (tiré d'un mélange d'entiers, identique partout), avec un fondu vers le bloc suivant.
## Logique pure.

const CIELS: Array[String] = ["clair", "nuageux", "pluie", "brouillard", "orage"]
## Poids de tirage de chaque ciel (sur 100) : le beau temps domine.
const POIDS: Array[int] = [42, 24, 18, 10, 6]
## Vent moyen (m/s) de chaque ciel.
const VENT: Array[float] = [2.0, 4.0, 6.0, 1.5, 11.0]


## Un entier bien mélangé (le même sur toutes les machines).
static func _melange(n: int) -> int:
	var x := (n * 0x9E3779B1 + 0x7F4A7C15) & 0x7FFFFFFF
	x = ((x >> 15) ^ x) * 0x2C1B3C6D & 0x7FFFFFFF
	x = ((x >> 12) ^ x) * 0x297A2D39 & 0x7FFFFFFF
	return (x >> 15) ^ x


## Ciel du bloc : un indice de CIELS.
static func ciel(bloc: int) -> int:
	var tirage := _melange(bloc) % 100
	var cumul := 0
	for i in POIDS.size():
		cumul += POIDS[i]
		if tirage < cumul:
			return i
	return 0


## Un bloc : {"ciel", "pluie" 0..1, "brouillard" 0..1, "nuage" 0..1, "vent" Vector2 (x vers l'est, y vers le nord, m/s)}.
static func bloc(numero: int) -> Dictionary:
	return bloc_ciel(ciel(numero), numero)


## Le même bloc avec un ciel imposé (les captures d'écran et les essais).
static func bloc_ciel(c: int, numero: int) -> Dictionary:
	var graine := _melange(numero + 7919)
	var angle := float(graine % 3600) / 3600.0 * TAU
	var force: float = VENT[c] * (0.6 + float(_melange(numero + 104729) % 100) / 100.0 * 0.8)
	return {
		"ciel": c,
		"pluie": 0.55 if c == 2 else (1.0 if c == 4 else 0.0),
		"brouillard": 0.9 if c == 3 else (0.15 if c == 2 else 0.0),
		"nuage": 0.0 if c == 0 else (0.45 if c == 1 else 1.0),
		"vent": Vector2(sin(angle), cos(angle)) * force,
	}


## Le temps à l'instant t (secondes UTC) : le bloc courant, fondu dans le suivant sur la fin du bloc.
static func a(t: float) -> Dictionary:
	var duree := Equilibrage.METEO_BLOC_S
	var numero := floori(t / duree)
	var reste := t - numero * duree
	var actuel := bloc(numero)
	var debut := duree * (1.0 - Equilibrage.METEO_FONDU)
	if reste <= debut:
		return actuel
	var poids := smoothstep(0.0, 1.0, (reste - debut) / (duree - debut))
	var suivant := bloc(numero + 1)
	return {
		"ciel": actuel["ciel"] if poids < 0.5 else suivant["ciel"],
		"pluie": lerpf(float(actuel["pluie"]), float(suivant["pluie"]), poids),
		"brouillard": lerpf(float(actuel["brouillard"]), float(suivant["brouillard"]), poids),
		"nuage": lerpf(float(actuel["nuage"]), float(suivant["nuage"]), poids),
		"vent": (actuel["vent"] as Vector2).lerp(suivant["vent"], poids),
	}


## Le temps maintenant (heure UTC de cette machine ; une machine à quelques secondes d'écart voit à peine la différence).
static func maintenant() -> Dictionary:
	return a(Time.get_unix_time_from_system())


## Une phrase pour les instruments : « Pluie · vent 6 m/s vers le nord-est ».
static func texte(m: Dictionary) -> String:
	var vent: Vector2 = m["vent"]
	var points := ["nord", "nord_est", "est", "sud_est", "sud", "sud_ouest", "ouest", "nord_ouest"]
	var angle := fposmod(atan2(vent.x, vent.y), TAU)
	var cap: String = points[int(roundf(angle / (TAU / 8.0))) % 8]
	return Textes.t("meteo.ligne", {"ciel": Textes.t("meteo.ciel_" + CIELS[int(m["ciel"])]), "force": roundi(vent.length()),
		"cap": Textes.t("meteo.cap_" + cap)})
