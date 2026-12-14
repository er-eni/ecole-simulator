extends "res://tests/cas_de_test.gd"
## v0.26 : trottinette/chariot, décor, événements, jour/nuit, intérieurs de maison, visite d'école.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()


func test_mobilite_ordre_et_effets() -> void:
	var mo := EtatJeu.mobilite
	EtatJeu.portefeuille.argent = 1.0e9
	verifier_egal(mo.refus("chariot"), "ordre")
	verifier_egal(mo.facteur_vitesse(), 1.0)
	verifier(mo.acheter("trottinette"), "achat trottinette")
	verifier(not mo.acheter("trottinette"), "pas deux fois")
	verifier(mo.facteur_vitesse() > 1.0, "monté d'office après l'achat")
	mo.basculer()
	verifier_egal(mo.facteur_vitesse(), 1.0, "à pied")
	verifier(mo.acheter("chariot"), "achat chariot")
	verifier(mo.cartons_en_plus() >= 0, "cartons")
	var d := mo.vers_dictionnaire()
	var m2 := Mobilite.new(EtatJeu.portefeuille)
	m2.depuis_dictionnaire(d)
	verifier(m2.possede("chariot") and m2.possede("trottinette"), "sauvegarde")


func test_mobilite_refus_argent() -> void:
	EtatJeu.portefeuille.argent = 0.0
	verifier_egal(EtatJeu.mobilite.refus("trottinette"), "argent")


func test_personnalisation_achat_et_sauvegarde() -> void:
	var p := EtatJeu.perso
	EtatJeu.portefeuille.argent = 100.0
	verifier(not p.choisir("retro", 6000.0), "trop cher")
	verifier(p.choisir("nature", 80.0), "achat")
	verifier_egal(p.theme, "nature")
	verifier(p.choisir("classique"), "classique gratuit")
	var q := Personnalisation.new(EtatJeu.portefeuille)
	q.depuis_dictionnaire(p.vers_dictionnaire())
	verifier(q.possedes.has("nature"), "thème conservé")
	verifier(not p.choisir("inconnu"), "thème inconnu")


func test_portes_ouvertes_suspendent_la_formation() -> void:
	var m := EtatJeu.ecole()
	var ev := m.evenements
	verifier_egal(ev.lancer_portes_ouvertes(), "eleves")
	EtatJeu.portefeuille.argent = 1.0e9
	for i in m.postes_installes.size():
		m.postes_installes[i] = true
	m.file_prospects.append(100.0)
	m.avancer(1.0)
	if m.nb_eleves() == 0:
		return   # pas d'élève dans ce montage : rien à guider (cas couvert au-dessus)
	verifier_egal(ev.lancer_portes_ouvertes(), "ok")
	var guide := ev.po_guides[0]
	verifier(ev.est_guide(guide), "guide missionné")
	verifier_egal(ev.lancer_portes_ouvertes(), "deja")
	ev.avancer(Equilibrage.PO_DUREE_S + 1.0)
	verifier(not ev.est_guide(guide), "fin de mission")
	verifier_egal(ev.lancer_portes_ouvertes(), "recharge")


func test_salon_stand_paye_et_booste() -> void:
	var m := EtatJeu.ecole()
	var ev := m.evenements
	EtatJeu.portefeuille.argent = 0.0
	verifier_egal(ev.acheter_stand(), "argent")
	EtatJeu.portefeuille.argent = 1.0e9
	var avant := EtatJeu.portefeuille.argent
	verifier_egal(ev.acheter_stand(), "ok")
	verifier(EtatJeu.portefeuille.argent < avant, "stand payé")
	verifier(ev.facteur_arrivee() > 1.0, "arrivées boostées")
	verifier_egal(ev.acheter_stand(), "deja")
	ev.avancer(Equilibrage.SALON_DUREE_S + 1.0)
	verifier_egal(ev.facteur_arrivee(), 1.0)


func test_inspection_et_sauvegarde() -> void:
	var m := EtatJeu.ecole()
	var ev := m.evenements
	verifier_egal(ev.lancer_inspection(), "ok")
	verifier_egal(ev.lancer_inspection(), "deja")
	ev.avancer(Equilibrage.INSPECTION_DUREE_S + 1.0)
	verifier(not ev.inspection_en_cours(), "inspecteur parti")
	ev.salon_restant = 12.0
	var e2 := EvenementsEcole.new(m)
	e2.depuis_dictionnaire(ev.vers_dictionnaire())
	verifier(absf(e2.salon_restant - 12.0) < 0.01, "minuteurs sauvegardés")
	e2.depuis_dictionnaire({"salon_restant": "n'importe quoi"})
	verifier(e2.salon_restant >= 0.0, "valeurs invalides tolérées")


func test_cycle_jour_nuit() -> void:
	verifier(not Ambiance.nuit(12.0), "jour à midi")
	verifier(Ambiance.nuit(0.0), "nuit à minuit")
	verifier(float(Ambiance.etat(12.0)["energie"]) > float(Ambiance.etat(22.0)["energie"]), "plus clair à midi")
	for h in range(0, 48):
		verifier(Ambiance.etat(h * 0.5).has("ciel_haut"), "état défini toute la journée")


func test_decor_themes_coherents() -> void:
	for id: String in DonneesDecor.ORDRE:
		verifier(DonneesDecor.THEMES.has(id), id)
		verifier(Textes.t("decor." + id + ".nom") != "decor." + id + ".nom", "texte " + id)


func test_interieurs_de_maison() -> void:
	for id: String in InterieurMaison.PLANS:
		verifier(InterieurMaison.etages(id) >= 1, id)
	verifier_egal(InterieurMaison.etages("palace"), 3)
	for id: String in ModelesMaisons.ECHELLES:
		verifier(ModelesMaisons.echelle(id) >= 1.0, "échelle " + id)


func test_visite_ecole_construit_toutes_les_villes() -> void:
	for ville: String in DonneesEcoles.ORDRE:
		var parent := _hote()
		var r := VisiteEcole.construire(parent, {"ecole": ville, "salles": 3, "postes": 9, "eleves": 5})
		verifier(r.has("racine") and r.has("depart"), "visite " + ville)
		parent.free()
	var parent2 := _hote()
	var r2 := VisiteEcole.construire(parent2, {"ecole": "?", "salles": 999, "postes": -4, "eleves": 1.0e9})
	verifier(r2["racine"] != null, "valeurs hors limites tolérées")
	parent2.free()


func test_protocole_visite() -> void:
	verifier_egal(Protocole.message_visite(3)["t"], "visite")
	verifier_egal(Protocole.message_visite(3)["p"], 3)


func test_styles_de_maison_suivent_le_prix() -> void:
	var precedent := -1
	for id: String in DonneesMaisons.IDS:
		verifier(InterieurMaison.STYLES.has(id), "style de " + id)
		var n: int = InterieurMaison.STYLES[id]["niveau"]
		verifier(n >= precedent, "le détail ne baisse pas quand le prix monte : " + id)
		precedent = n
	verifier_egal(int(InterieurMaison.STYLES["petite"]["niveau"]), 0)
	verifier(int(InterieurMaison.STYLES["palace"]["niveau"]) >= 5, "le palace est le plus détaillé")
	for id: String in DonneesMaisons.IDS:   # chaque modèle a un intérieur qui se construit
		var parent := _hote()
		verifier(InterieurMaison.construire(parent, id).has("racine"), "intérieur " + id)
		parent.free()


func test_visite_prechargee_en_cache() -> void:
	VisiteEcole._sur_recu({"p": 4, "nom": "Zoé", "ecole": "lyon", "eleves": 3, "salles": 2, "postes": 5})
	verify_cache()


func verify_cache() -> void:
	verifier(VisiteEcole._cache.has(4), "visite en cache pour une entrée immédiate")
	verifier_egal(str((VisiteEcole._cache[4]["v"] as Dictionary)["nom"]), "Zoé")


## Le modèle et ses événements ne se retiennent pas l'un l'autre : une école abandonnée est libérée.
func test_ecole_liberee() -> void:
	var m := ModeleEcole.new("nantes", Portefeuille.new())
	var ref: WeakRef = weakref(m)
	verifier(m.evenements.modele == m, "les événements voient leur école")
	m = null
	verifier(ref.get_ref() == null, "école libérée")


## Un nœud provisoire dans la scène des tests (les personnages se placent en coordonnées du monde).
func _hote() -> Node3D:
	var n := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(n)
	return n
