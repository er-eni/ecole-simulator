class_name Casino
extends RefCounted
## Casino parodique du PC du bureau : argent DU JEU uniquement, aucune connexion. La maison
## garde toujours son avantage (Equilibrage.CASINO_RETOUR). Logique pure, hasard injectable.

const CASES_MINES := 25
const ZEROS_ROULETTE := 6
const CASES_ROULETTE := 42   # 18 rouges, 18 noires, 6 vertes

var portefeuille: Portefeuille
var stats: Dictionary
var rng := RandomNumberGenerator.new()
var mise_totale: float = 0.0
var gain_total: float = 0.0
var bonus_pris: bool = false


func _init(p_portefeuille: Portefeuille, p_stats: Dictionary = {}) -> void:
	portefeuille = p_portefeuille
	stats = p_stats
	rng.randomize()


func perte_nette() -> float:
	return mise_totale - gain_total


func miser(montant: float) -> bool:
	if montant < 1.0 or not portefeuille.depenser(montant):
		return false
	mise_totale += montant
	stats["paris_casino"] = float(stats.get("paris_casino", 0.0)) + 1.0
	return true


## Verse un gain. Il ne compte pas dans « l'argent total gagné » par l'école.
func payer(montant: float) -> void:
	if montant <= 0.0 or not is_finite(montant):
		return
	gain_total += montant
	portefeuille.argent += montant
	portefeuille.change.emit(portefeuille.argent, montant)


## « Bonus de bienvenue » : une seule fois, pour ferrer le joueur.
func prendre_bonus() -> bool:
	if bonus_pris:
		return false
	bonus_pris = true
	portefeuille.argent += Equilibrage.CASINO_BONUS
	portefeuille.change.emit(portefeuille.argent, Equilibrage.CASINO_BONUS)
	return true


# ----- Crash : la courbe monte, il faut encaisser avant qu'elle explose -----

## P(point >= x) = retour / x : quel que soit le moment d'encaisser, le retour moyen est le même.
func tirer_crash() -> float:
	var u := rng.randf()
	return clampf(Equilibrage.CASINO_RETOUR / maxf(1.0 - u, 0.0001), 1.0, Equilibrage.CASINO_CRASH_MAX)


# ----- Mines : ouvrir des cases sans tomber sur une mine -----

func tirer_mines(nombre: int) -> Array[int]:
	var cases: Array[int] = []
	for i in CASES_MINES:
		cases.append(i)
	var mines: Array[int] = []
	for i in clampi(nombre, 1, CASES_MINES - 1):
		mines.append(cases.pop_at(rng.randi_range(0, cases.size() - 1)))
	return mines


static func multiplicateur_mines(nombre: int, ouvertes: int) -> float:
	if ouvertes <= 0:
		return 1.0
	var chance := 1.0
	for i in ouvertes:
		chance *= float(CASES_MINES - nombre - i) / float(CASES_MINES - i)
	return minf(Equilibrage.CASINO_MINES_RETOUR / chance, Equilibrage.CASINO_MINES_MAX) if chance > 0.0 else 0.0


# ----- Plinko : la bille rebondit à gauche ou à droite à chaque rangée -----

## Chemin de la bille : true = à droite. La case d'arrivée est le nombre de « droite ».
func tirer_plinko() -> Array[bool]:
	var chemin: Array[bool] = []
	for i in Equilibrage.PLINKO_POIDS.size() - 1:
		chemin.append(rng.randf() < 0.5)
	return chemin


static func _binomiale(n: int, k: int) -> float:
	var r := 1.0
	for i in k:
		r *= float(n - i) / float(i + 1)
	return r


static func multiplicateur_plinko(case_arrivee: int) -> float:
	var n := Equilibrage.PLINKO_POIDS.size() - 1
	var moyenne := 0.0
	for k in n + 1:
		moyenne += _binomiale(n, k) / pow(2.0, n) * Equilibrage.PLINKO_POIDS[k]
	return Equilibrage.PLINKO_POIDS[case_arrivee] * Equilibrage.CASINO_RETOUR / moyenne


# ----- Machine à sous : trois rouleaux -----

func _tirer_symbole() -> int:
	var total := 0.0
	for p: float in Equilibrage.SOUS_FREQUENCES:
		total += p
	var t := rng.randf() * total
	for i in Equilibrage.SOUS_FREQUENCES.size():
		t -= Equilibrage.SOUS_FREQUENCES[i]
		if t <= 0.0:
			return i
	return Equilibrage.SOUS_FREQUENCES.size() - 1


func tirer_rouleaux() -> Array[int]:
	return [_tirer_symbole(), _tirer_symbole(), _tirer_symbole()]


## Gain « brut » : trois identiques, ou deux fois le premier symbole (le plus courant).
static func _brut_sous(a: int, b: int, c: int) -> float:
	if a == b and b == c:
		return Equilibrage.SOUS_GAINS[a]
	if int(a == 0) + int(b == 0) + int(c == 0) == 2:
		return Equilibrage.SOUS_PAIRE
	return 0.0


static func multiplicateur_rouleaux(r: Array[int]) -> float:
	var f := Equilibrage.SOUS_FREQUENCES
	var total := 0.0
	for p: float in f:
		total += p
	var moyenne := 0.0
	for a in f.size():
		for b in f.size():
			for c in f.size():
				moyenne += f[a] * f[b] * f[c] / pow(total, 3) * _brut_sous(a, b, c)
	return _brut_sous(r[0], r[1], r[2]) * Equilibrage.CASINO_RETOUR / moyenne


# ----- Roulette (avec six zéros : la maison se sert bien) -----

func tirer_roulette() -> int:
	return rng.randi_range(0, CASES_ROULETTE - 1)


static func couleur_roulette(case_tiree: int) -> String:
	if case_tiree < ZEROS_ROULETTE:
		return "vert"
	return "rouge" if (case_tiree - ZEROS_ROULETTE) % 2 == 0 else "noir"


## Multiplicateur de la mise si on a parié « pari » (rouge, noir ou vert).
static func multiplicateur_roulette(pari: String, case_tiree: int) -> float:
	if couleur_roulette(case_tiree) != pari:
		return 0.0
	return 6.0 if pari == "vert" else 2.0


func vers_dictionnaire() -> Dictionary:
	return {"mise_totale": mise_totale, "gain_total": gain_total, "bonus_pris": bonus_pris}


func depuis_dictionnaire(d: Dictionary) -> void:
	var m: Variant = d.get("mise_totale", 0.0)
	var g: Variant = d.get("gain_total", 0.0)
	mise_totale = maxf(float(m), 0.0) if m is int or m is float else 0.0
	gain_total = maxf(float(g), 0.0) if g is int or g is float else 0.0
	bonus_pris = bool(d.get("bonus_pris", false))
