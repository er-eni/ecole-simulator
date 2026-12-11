class_name Petanque
extends RefCounted
## Partie de pétanque : boules qui roulent et se cognent, règle du « qui n'a pas le point rejoue »,
## et Marius, l'adversaire. Terrain vu de dessus : x en travers, y vers le fond, rond en (0, 0).
## Logique pure.

const JOUEUR := 0
const MARIUS := 1
const RAYON_BOULE := 0.11
const RAYON_COCHONNET := 0.06
const MASSE_COCHONNET := 0.15
const RESTITUTION := 0.85
const PAS := 1.0 / 120.0

var rng := RandomNumberGenerator.new()
var scores: Array[int] = [0, 0]
var restantes: Array[int] = [0, 0]
## {"equipe": -1 (cochonnet)|0|1, "pos": Vector2, "vit": Vector2, "vol": float, "depart", "morte"}
var boules: Array[Dictionary] = []
## À qui de jouer, et qui a lancé le cochonnet de cette mène.
var tour: int = JOUEUR
var engage: int = JOUEUR
## Vrai quand Marius vient de rater « à cause du soleil ».
var coup_de_soleil: bool = false
## Partie à deux (en ligne) : graine commune aux deux joueurs, d'où sortent les cochonnets de chaque mène
## (sinon -1 : hasard local). `menes` compte les mènes jouées.
var graine: int = -1
var menes: int = 0


func _init() -> void:
	rng.randomize()
	nouvelle_mene()


func nouvelle_mene() -> void:
	if graine >= 0:
		rng.seed = graine * 1009 + menes * 7919
	menes += 1
	boules.clear()
	restantes = [Equilibrage.PETANQUE_BOULES, Equilibrage.PETANQUE_BOULES]
	tour = engage
	boules.append(_boule(-1, Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(6.0, 9.0))))


func _boule(equipe: int, pos: Vector2) -> Dictionary:
	return {"equipe": equipe, "pos": pos, "vit": Vector2.ZERO, "vol": 0.0, "depart": pos, "morte": false}


## Passe en partie à deux : même graine chez les deux joueurs, donc mêmes cochonnets ; on repart de zéro.
func regler_graine(p_graine: int) -> void:
	graine = maxi(p_graine, 0)
	menes = 0
	engage = JOUEUR
	scores = [0, 0]
	nouvelle_mene()


## État figé des boules, à envoyer à l'adversaire : [[équipe, x, y, morte 0|1], ...].
func etat() -> Array:
	var liste: Array = []
	for b in boules:
		var p: Vector2 = b["pos"]
		liste.append([int(b["equipe"]), snappedf(p.x, 0.0001), snappedf(p.y, 0.0001), 1 if b["morte"] else 0])
	return liste


## Remplace les boules par l'état reçu (même nombre de boules, mêmes équipes). Renvoie false s'il ne colle pas.
func appliquer_etat(liste: Array) -> bool:
	if liste.size() != boules.size():
		return false
	for i in boules.size():
		if int(liste[i][0]) != int(boules[i]["equipe"]):
			return false
	for i in boules.size():
		boules[i]["pos"] = Vector2(float(liste[i][1]), float(liste[i][2]))
		boules[i]["vit"] = Vector2.ZERO
		boules[i]["vol"] = 0.0
		boules[i]["morte"] = int(liste[i][3]) == 1
	return true


func cochonnet() -> Vector2:
	return boules[0]["pos"]


func terminee() -> bool:
	return maxi(scores[0], scores[1]) >= Equilibrage.PETANQUE_POINTS


static func portee(puissance: float) -> float:
	return lerpf(Equilibrage.PETANQUE_PORTEE_MIN, Equilibrage.PETANQUE_PORTEE_MAX, clampf(puissance, 0.0, 1.0))


## Lance la boule de l'équipe dont c'est le tour. angle en radians (0 = tout droit, + = vers x+).
func lancer(angle: float, puissance: float, tir: bool) -> bool:
	if en_mouvement() or terminee() or restantes[tour] <= 0:
		return false
	restantes[tour] -= 1
	var direction := Vector2(sin(angle), cos(angle))
	var distance := portee(puissance)
	var part := 1.0 if tir else Equilibrage.PETANQUE_PART_VOL
	var vitesse := Equilibrage.PETANQUE_VITESSE_TIR if tir \
		else sqrt(2.0 * Equilibrage.PETANQUE_FROTTEMENT * distance * (1.0 - part))
	var b := _boule(tour, direction * distance * part)
	b["depart"] = Vector2.ZERO
	b["vit"] = direction * vitesse
	b["vol"] = 0.5 + 0.04 * distance   # durée du vol, pendant lequel rien ne la touche
	b["duree_vol"] = b["vol"]
	boules.append(b)
	return true


func en_mouvement() -> bool:
	for b in boules:
		if not b["morte"] and (float(b["vol"]) > 0.0 or (b["vit"] as Vector2).length_squared() > 0.0):
			return true
	return false


func avancer(delta: float) -> void:
	var reste := delta
	while reste > 0.0 and en_mouvement():
		_pas(minf(PAS, reste))
		reste -= PAS


func _pas(dt: float) -> void:
	for b in boules:
		if b["morte"]:
			continue
		if float(b["vol"]) > 0.0:
			b["vol"] = maxf(float(b["vol"]) - dt, 0.0)
			continue
		var v: Vector2 = b["vit"]
		if v == Vector2.ZERO:
			continue
		b["pos"] = (b["pos"] as Vector2) + v * dt
		b["vit"] = v.move_toward(Vector2.ZERO, Equilibrage.PETANQUE_FROTTEMENT * dt)
		var p: Vector2 = b["pos"]
		if absf(p.x) > Equilibrage.PETANQUE_DEMI_LARGEUR or p.y > Equilibrage.PETANQUE_LONGUEUR or p.y < 0.0:
			if int(b["equipe"]) >= 0:
				b["morte"] = true
			else:
				# Le cochonnet reste sur le terrain, pour que la mène puisse finir.
				b["pos"] = Vector2(clampf(p.x, -Equilibrage.PETANQUE_DEMI_LARGEUR, Equilibrage.PETANQUE_DEMI_LARGEUR),
					clampf(p.y, 0.0, Equilibrage.PETANQUE_LONGUEUR))
			b["vit"] = Vector2.ZERO
	_collisions()


func _collisions() -> void:
	for i in boules.size():
		for j in range(i + 1, boules.size()):
			var a := boules[i]
			var b := boules[j]
			if a["morte"] or b["morte"] or float(a["vol"]) > 0.0 or float(b["vol"]) > 0.0:
				continue
			var ecart: Vector2 = (b["pos"] as Vector2) - (a["pos"] as Vector2)
			var mini_d := _rayon(a) + _rayon(b)
			var d := ecart.length()
			if d >= mini_d:
				continue
			var n := ecart / d if d > 0.0001 else Vector2.RIGHT
			var ma := _masse(a)
			var mb := _masse(b)
			var recouvrement := mini_d - d
			a["pos"] = (a["pos"] as Vector2) - n * recouvrement * mb / (ma + mb)
			b["pos"] = (b["pos"] as Vector2) + n * recouvrement * ma / (ma + mb)
			var approche: float = ((a["vit"] as Vector2) - (b["vit"] as Vector2)).dot(n)
			if approche <= 0.0:
				continue
			var impulsion := (1.0 + RESTITUTION) * approche / (1.0 / ma + 1.0 / mb)
			a["vit"] = (a["vit"] as Vector2) - n * impulsion / ma
			b["vit"] = (b["vit"] as Vector2) + n * impulsion / mb


static func _rayon(b: Dictionary) -> float:
	return RAYON_COCHONNET if int(b["equipe"]) < 0 else RAYON_BOULE


static func _masse(b: Dictionary) -> float:
	return MASSE_COCHONNET if int(b["equipe"]) < 0 else 1.0


## Distance au cochonnet de la meilleure boule d'une équipe (INF si aucune).
func meilleure(equipe: int) -> float:
	var d := INF
	for b in boules:
		if int(b["equipe"]) == equipe and not b["morte"]:
			d = minf(d, (b["pos"] as Vector2).distance_to(cochonnet()))
	return d


## Équipe qui tient le point, ou -1.
func point() -> int:
	var a := meilleure(JOUEUR)
	var b := meilleure(MARIUS)
	if a == b:
		return -1
	return JOUEUR if a < b else MARIUS


## À appeler quand tout s'est arrêté : désigne qui joue. Quand plus personne n'a de boule, compte
## les points et renvoie {"gagnant": equipe|-1, "points": n} ; sinon {}.
func suite() -> Dictionary:
	if restantes[JOUEUR] <= 0 and restantes[MARIUS] <= 0:
		var gagnant := point()
		var points := 0
		if gagnant >= 0:
			var limite := meilleure(1 - gagnant)
			for b in boules:
				if int(b["equipe"]) == gagnant and not b["morte"] and (b["pos"] as Vector2).distance_to(cochonnet()) < limite:
					points += 1
			scores[gagnant] += points
			engage = gagnant
		return {"gagnant": gagnant, "points": points}
	var tient := point()
	var suivant := 1 - tour if tient < 0 else 1 - tient
	tour = suivant if restantes[suivant] > 0 else 1 - suivant
	return {}


## Angle et puissance pour amener une boule sur « cible » (sans compter les chocs).
static func viser(cible: Vector2, tir: bool) -> Vector2:
	var distance := cible.length()
	var puissance := inverse_lerp(Equilibrage.PETANQUE_PORTEE_MIN, Equilibrage.PETANQUE_PORTEE_MAX, distance)
	if tir:
		puissance -= 0.003   # la boule arrive juste avant, et percute
	return Vector2(atan2(cible.x, cible.y), clampf(puissance, 0.0, 1.0))


## Le coup de Marius : {"angle", "puissance", "tir"}.
func coup_marius() -> Dictionary:
	var cible := cochonnet()
	var tir := false
	if point() == JOUEUR and meilleure(JOUEUR) < 0.6 and rng.randf() < 0.45:
		tir = true
		var proche := INF
		for b in boules:
			var d: float = (b["pos"] as Vector2).distance_to(cochonnet())
			if int(b["equipe"]) == JOUEUR and not b["morte"] and d < proche:
				proche = d
				cible = b["pos"]
	var v := viser(cible, tir)
	coup_de_soleil = rng.randf() < Equilibrage.MARIUS_SOLEIL
	var flou := 4.0 if coup_de_soleil else 1.0
	return {"angle": v.x + rng.randfn(0.0, Equilibrage.MARIUS_ECART_ANGLE * flou),
		"puissance": clampf(v.y + rng.randfn(0.0, Equilibrage.MARIUS_ECART_PUISSANCE * flou), 0.0, 1.0), "tir": tir}
