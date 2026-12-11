class_name MondeJeu
extends RefCounted
## La carte du jeu vue depuis la parcelle du joueur. Ma parcelle est TOUJOURS centrée sur x = 0 dans ma
## scène (rien n'est déplacé : toutes les coordonnées de l'école restent valables) ; les parcelles des autres
## sont décalées de PAS_PARCELLE mètres par parcelle d'écart. Les positions échangées avec le serveur sont
## en coordonnées « monde » (x local + numéro de parcelle * PAS_PARCELLE).
## En solo (hors ligne), la carte est celle d'avant : une seule parcelle, voyage entre les villes.

## Vrai quand la partie est jouée en ligne (plusieurs parcelles, plus de voyage entre les villes).
static var en_ligne: bool = false
static var ma_parcelle: int = 0
## Bords de la carte (haies et murs invisibles) et bouts de la route, en x local.
static var bord_ouest: float = -(Equilibrage.ROUTE_LIMITE_X + 6.0)
static var bord_est: float = Equilibrage.ROUTE_LIMITE_X + 6.0
static var route_ouest: float = -Equilibrage.ROUTE_LIMITE_X
static var route_est: float = Equilibrage.ROUTE_LIMITE_X

## Marge entre le bord de la première/dernière parcelle et la haie.
const MARGE_BORD := 6.0
const DEMI_PARCELLE := DonneesReseau.PAS_PARCELLE * 0.5


static func regler_solo() -> void:
	en_ligne = false
	ma_parcelle = 0
	bord_ouest = -(Equilibrage.ROUTE_LIMITE_X + 6.0)
	bord_est = Equilibrage.ROUTE_LIMITE_X + 6.0
	route_ouest = -Equilibrage.ROUTE_LIMITE_X
	route_est = Equilibrage.ROUTE_LIMITE_X


static func regler_en_ligne(parcelle: int) -> void:
	en_ligne = true
	ma_parcelle = clampi(parcelle, 0, DonneesReseau.NB_PARCELLES - 1)
	bord_ouest = decalage(0) - DEMI_PARCELLE - MARGE_BORD
	bord_est = decalage(DonneesReseau.NB_PARCELLES - 1) + DEMI_PARCELLE + MARGE_BORD
	route_ouest = bord_ouest + 6.0
	route_est = bord_est - 6.0


## Abscisse locale du centre d'une parcelle.
static func decalage(parcelle: int) -> float:
	return float(parcelle - ma_parcelle) * DonneesReseau.PAS_PARCELLE


static func vers_monde(x_local: float) -> float:
	return x_local + float(ma_parcelle) * DonneesReseau.PAS_PARCELLE


static func vers_local(x_monde: float) -> float:
	return x_monde - float(ma_parcelle) * DonneesReseau.PAS_PARCELLE