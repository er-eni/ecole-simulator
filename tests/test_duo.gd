extends "res://tests/cas_de_test.gd"
## Pétanque à deux : graine commune, état des boules, messages du serveur.


func test_meme_graine_memes_cochonnets() -> void:
	var a := Petanque.new()
	var b := Petanque.new()
	a.regler_graine(4242)
	b.regler_graine(4242)
	verifier(a.cochonnet() == b.cochonnet(), "même cochonnet à la première mène")
	a.nouvelle_mene()
	b.nouvelle_mene()
	verifier(a.cochonnet() == b.cochonnet(), "et à la suivante")
	verifier_egal(a.engage, Petanque.JOUEUR, "l'équipe 0 engage")


func test_deux_joueurs_rejouent_le_meme_coup() -> void:
	var a := Petanque.new()
	var b := Petanque.new()
	a.regler_graine(7)
	b.regler_graine(7)
	var v := Petanque.viser(a.cochonnet(), false)
	verifier(a.lancer(v.x, v.y, false) and b.lancer(v.x, v.y, false), "le coup part chez les deux")
	a.avancer(10.0)
	b.avancer(10.0)
	verifier(not a.en_mouvement() and not b.en_mouvement(), "tout s'arrête")
	# Après avoir adopté l'état de a, b est identique à a, et la suite de la partie est la même.
	verifier(b.appliquer_etat(a.etat()), "l'état est accepté")
	verifier(a.etat() == b.etat(), "mêmes boules")
	var ra := a.suite()
	var rb := b.suite()
	verifier_egal(a.tour, b.tour, "même joueur ensuite")
	verifier_egal(ra.size(), rb.size(), "même verdict de mène")


func test_etat_refuse_s_il_ne_colle_pas() -> void:
	var a := Petanque.new()
	var b := Petanque.new()
	a.regler_graine(1)
	b.regler_graine(1)
	a.lancer(0.0, 0.5, false)
	verifier(not b.appliquer_etat(a.etat()), "pas le même nombre de boules")
	b.lancer(0.0, 0.5, false)
	var faux := a.etat()
	faux[1][0] = 1
	verifier(not b.appliquer_etat(faux), "pas les mêmes équipes")
	verifier(b.appliquer_etat(a.etat()), "le bon état passe")


func test_lecture_des_messages_du_serveur() -> void:
	verifier(Protocole.lire_coup({"angle": 0.2, "puissance": 0.7, "tir": true}) == {"angle": 0.2, "puissance": 0.7, "tir": true}, "coup valide")
	for mauvais: Dictionary in [{}, {"angle": "a", "puissance": 0.5, "tir": true}, {"angle": 0.0, "puissance": 0.5, "tir": 1}, {"angle": INF, "puissance": 0.5, "tir": true}]:
		verifier(Protocole.lire_coup(mauvais).is_empty(), "coup refusé : %s" % str(mauvais))
	verifier_egal(Protocole.lire_coup({"angle": 0.0, "puissance": 7.0, "tir": false})["puissance"], 1.0, "puissance bornée")
	verifier_egal(Protocole.lire_etat_boules({"boules": [[-1, 0.5, 7.0, 0], [0, 1, 2, 1]]}).size(), 2, "état valide")
	verifier(Protocole.lire_etat_boules({"boules": [[0, 1, 2]]}).is_empty(), "boule incomplète")
	verifier(Protocole.lire_etat_boules({"boules": "x"}).is_empty(), "pas une liste")
	var debut := Protocole.lire_debut_petanque({"adversaire": "Bob", "equipe": 1, "graine": 12, "mise": 250})
	verifier(debut["adversaire"] == "Bob" and debut["equipe"] == 1 and debut["mise"] == 250.0, "début valide")
	verifier(Protocole.lire_debut_petanque({"adversaire": "Bob", "equipe": 5, "graine": 12, "mise": 0}).is_empty(), "équipe invalide")
	verifier(Protocole.lire_debut_petanque({"adversaire": "Bob", "equipe": 0, "graine": 12, "mise": -3}).is_empty(), "mise négative")
	var fin := Protocole.lire_fin_petanque({"gagnant": 1, "mise": 100, "abandon": true})
	verifier(fin["gagnant"] == 1 and fin["abandon"] and not fin["annule"], "verdict lu")
	verifier_egal(Protocole.lire_fin_petanque({})["gagnant"], -1, "verdict absent : pas de gagnant")
	verifier_egal(Protocole.message_defi("Bob", 99.6)["mise"], 100, "mise arrondie")


func test_lieux_ouverts_en_ligne() -> void:
	MondeJeu.regler_solo()
	verifier(not DonneesQuartier.present("petanque", "nantes"), "solo : pas de pétanque à Nantes")
	MondeJeu.regler_en_ligne(0)
	verifier(DonneesQuartier.present("petanque", "nantes") and DonneesQuartier.present("salon", "nantes"), "en ligne : tout est ouvert")
	MondeJeu.regler_solo()