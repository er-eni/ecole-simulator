class_name ParcoursPnj
extends RefCounted
## Le parcours des passants partagés de la carte ronde. Logique pure : la position d'un passant ne dépend que de
## son numéro et de l'heure (celle du serveur), donc tous les joueurs voient les mêmes passants au même endroit
## sans que le serveur ait à les déplacer. Les positions sont dans le repère « monde » (centre en (0, 0)) ;
## le jeu les convertit avec MondeJeu.vers_local.


## Nombre pseudo-aléatoire stable entre 0 et 1 pour (numéro, graine).
static func alea(numero: int, graine: int) -> float:
	return fposmod(sin(float(numero) * 127.1 + float(graine) * 311.7) * 43758.5453, 1.0)


## Position au sol du passant « numero » à l'heure « t » (secondes) : il fait le tour de la route circulaire dans un sens
## ou dans l'autre, en passant d'un trottoir à l'autre de temps en temps.
static func position(numero: int, t: float) -> Vector3:
	var sens := 1.0 if alea(numero, 1) < 0.5 else -1.0
	var vitesse := lerpf(Equilibrage.PNJ_VITESSE_MARCHE * 0.5, Equilibrage.PNJ_VITESSE_MARCHE * 0.9, alea(numero, 2))
	var phase := alea(numero, 3) * TAU
	var periode := lerpf(90.0, 220.0, alea(numero, 4))
	var decalage_phase := alea(numero, 5) * TAU
	var angle := phase + sens * vitesse * t / DonneesReseau.RAYON_ROUTE
	# Reste surtout sur un trottoir (le sinus est écrêté), et traverse la route aux changements de trottoir.
	var cote := clampf(1.8 * sin(TAU * t / periode + decalage_phase), -1.0, 1.0)
	var rayon := DonneesReseau.RAYON_ROUTE + cote * DonneesReseau.PNJ_BALANCEMENT_M
	return Vector3(rayon * sin(angle), 0.0, rayon * cos(angle))


## Modèle de personnage du passant (même pour tous les joueurs).
static func modele(numero: int) -> String:
	var modeles := Modeles.PERSONNAGES
	return modeles[int(alea(numero, 6) * modeles.size()) % modeles.size()]