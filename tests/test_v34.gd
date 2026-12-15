extends "res://tests/cas_de_test.gd"
## v0.34 : qualité automatique, construction par étapes des écoles visitées, collisions des aéronefs, précision au parachute,
## fret, météo, course aérienne.


func avant_chaque() -> void:
	EtatJeu.demarrer_partie_temporaire()
	MondeJeu.regler_solo()


func _hote() -> Node3D:
	var n := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(n)
	return n


# ----- Qualité automatique -----

func _images(q: QualiteAuto, ips: float, secondes: float) -> void:
	for i in int(secondes * ips):
		q.echantillon(1.0 / ips)


## Temps (s) à 70 images/s avant que le niveau remonte.
func _jusqu_a_la_remontee(q: QualiteAuto) -> float:
	var niveau := q.niveau
	var t := 0.0
	while q.niveau == niveau and t < 400.0:
		q.echantillon(1.0 / 70.0)
		t += 1.0 / 70.0
	return t


func test_qualite_baisse_quand_ca_rame_et_remonte_lentement() -> void:
	var q := QualiteAuto.new()
	_images(q, 20.0, Equilibrage.QUALITE_ECHANTILLON_S + 0.2)
	verifier_egal(q.niveau, 1, "20 images/s : un niveau de moins")
	var attente := _jusqu_a_la_remontee(q)
	verifier(attente >= Equilibrage.QUALITE_ATTENTE_REMONTEE_S and attente < Equilibrage.QUALITE_ATTENTE_REMONTEE_S + 4.0,
		"remontée après l'attente (%.1f s)" % attente)
	verifier_egal(q.niveau, 0)
	_images(q, 20.0, Equilibrage.QUALITE_ECHANTILLON_S + 0.2)
	verifier_egal(q.niveau, 1, "le niveau d'avant ne tenait pas")
	attente = _jusqu_a_la_remontee(q)
	verifier(attente >= Equilibrage.QUALITE_ATTENTE_REMONTEE_S * 2.0, "l'attente avant de réessayer a doublé (%.1f s)" % attente)
	verifier_egal(q.niveau, 0, "mais il finit par remonter")


func test_qualite_ne_depasse_pas_le_dernier_niveau_et_ignore_les_a_coups() -> void:
	var q := QualiteAuto.new()
	_images(q, 10.0, 60.0)
	verifier_egal(q.niveau, QualiteAuto.NIVEAU_MAX, "au plus le dernier niveau")
	var r := QualiteAuto.new()
	r.echantillon(2.0)   # un chargement : une seule image très longue
	_images(r, 60.0, Equilibrage.QUALITE_ECHANTILLON_S * 2.0)
	verifier_egal(r.niveau, 0, "un à-coup isolé ne fait pas baisser la qualité")


func test_qualite_a_un_effet_pour_chaque_niveau() -> void:
	for tableau: Array in [Equilibrage.QUALITE_ECHELLE_3D, Equilibrage.QUALITE_PORTEE_OMBRES, Equilibrage.QUALITE_FACTEUR_LOD]:
		verifier_egal(tableau.size(), QualiteAuto.NIVEAU_MAX + 1, "une valeur par niveau")
		verifier_egal(float(tableau[0]), 1.0, "le niveau 0 est la pleine qualité")
		for i in range(1, tableau.size()):
			verifier(float(tableau[i]) <= float(tableau[i - 1]), "de moins en moins de détail")


# ----- Distance des petits décors, fusion par morceaux -----

func test_distance_decor_ne_limite_que_les_petites_pieces() -> void:
	var racine := _hote()
	var petit := MeshInstance3D.new()
	petit.mesh = BoxMesh.new()
	racine.add_child(petit)
	var grand := MeshInstance3D.new()
	var boite := BoxMesh.new()
	boite.size = Vector3(10, 10, 10)
	grand.mesh = boite
	racine.add_child(grand)
	var agrandi := MeshInstance3D.new()
	agrandi.mesh = BoxMesh.new()
	agrandi.scale = Vector3.ONE * 6.0
	racine.add_child(agrandi)
	var n := DistanceDecor.limiter(racine, 150.0, 3.5)
	verifier_egal(n, 1, "une seule pièce est assez petite")
	verifier_egal(petit.visibility_range_end, 150.0, "la petite pièce a une portée")
	verifier_egal(grand.visibility_range_end, 0.0, "la grande est toujours dessinée")
	verifier_egal(agrandi.visibility_range_end, 0.0, "l'échelle compte")
	racine.free()


func test_fusion_par_morceaux_donne_le_meme_decor() -> void:
	var a := _hote()
	var b := _hote()
	for racine: Node3D in [a, b]:
		for i in 12:
			Construction.boite(racine, Vector3(1, 1, 1), Vector3(i * 2.0, 0, 0), Color(0.8, 0.2, 0.2) if i % 3 == 0 else Color(0.2, 0.2, 0.8))
	FusionDecor.fusionner(a)
	var chantier := FusionDecor.Chantier.new(b)
	var pas := 0
	while not chantier.avancer(5):
		pas += 1
		verifier_egal(b.get_child_count(), 12, "rien ne change tant que ce n'est pas fini")
	verifier(pas >= 1, "il a fallu plusieurs pas (%d)" % pas)
	verifier_egal(b.get_child_count(), a.get_child_count(), "autant de blocs fusionnés")
	verifier_egal(a.get_child_count(), 2, "un bloc par couleur")
	a.free()
	b.free()


# ----- École visitée construite par étapes -----

func test_ecole_visitee_se_construit_en_plusieurs_images_sans_toucher_mon_plan() -> void:
	MondeJeu.regler_en_ligne(0)
	PlanNantes.configurer(DonneesEcoles.definition("nantes")["salles"], bool(DonneesEcoles.definition("nantes")["bureau"]))
	var salles_chez_moi := PlanNantes.SALLES.size()
	var hote := _hote()
	var e := EcoleVisitee.new()
	e.preparer({"ecole": "lyon", "theme": "classique", "etat": {"postes_installes": [true, true, true], "profs": 1,
		"salles_debloquees": [true], "eleves": [{"id": 1, "poste": 0, "xp": 10.0}, {"id": 2, "poste": 1, "xp": 1.0}, {"id": 3, "poste": 2, "xp": 5.0}]}})
	hote.add_child(e)
	var prete := [false]
	e.prete.connect(func() -> void: prete[0] = true)
	verifier(not e.pret and not e.visible, "pas montrée avant la fin")
	var images := 0
	while not e.pret and images < 5000:
		e._process(0.016)
		images += 1
		verifier_egal(PlanNantes.SALLES.size(), salles_chez_moi, "mon plan est rétabli entre deux images")
	verifier(e.pret and e.visible and prete[0], "construite, visible, signal émis")
	verifier(images > 3, "construite sur plusieurs images (%d)" % images)
	verifier(e.pire_etape_ms < 1500.0, "aucune étape ne dépasse une seconde (%.0f ms)" % e.pire_etape_ms)
	var actives := 0
	for z: Node in e.find_children("*", "Area3D", true, false):
		if z is Interactif and (z as Interactif).actif:
			actives += 1
	verifier_egal(actives, 0, "rien à actionner chez les autres")
	hote.free()
	MondeJeu.regler_solo()


# ----- Collisions -----

func test_choc_sol_arret_ou_ecrasement() -> void:
	verifier_egal(Aviation.choc(Vector3.UP, 30.0), "", "un sol n'est pas un obstacle")
	verifier_egal(Aviation.choc(Vector3(0, 0.5, 0.86), 20.0), "ecrasement", "un mur, vite")
	verifier_egal(Aviation.choc(Vector3(0, 0, 1), 4.0), "arret", "un mur, doucement")
	verifier_egal(Aviation.choc(Vector3(0, 0, 1), -3.0), "", "on s'en éloigne")
	verifier_egal(Aviation.choc(Vector3(0, 0, 1), Equilibrage.VOL_COLLISION_VITESSE + 0.1), "ecrasement", "juste au-dessus du seuil")


func test_aeronef_a_des_points_de_choc_et_ignore_ses_propres_corps() -> void:
	var racine := _hote()
	for id: String in ["avion", "avion_gros", "helico"]:
		var a := Aeronef.creer(racine, id, null)
		verifier_egal(a._points_choc.size(), 4, "nez, queue et deux bouts d'ailes (%s)" % id)
		verifier(not a._corps_propres.is_empty(), "ses corps sont ignorés (%s)" % id)
	racine.free()


# ----- Précision au parachute -----

func test_precision_anneaux_et_prime() -> void:
	verifier_egal(PrecisionParachute.anneau(0.0), 0)
	verifier_egal(PrecisionParachute.anneau(2.5), 0)
	verifier_egal(PrecisionParachute.anneau(2.6), 1)
	verifier_egal(PrecisionParachute.anneau(39.0), 3)
	verifier_egal(PrecisionParachute.anneau(41.0), -1)
	verifier_egal(PrecisionParachute.prime(1.0), Equilibrage.PRECISION_PRIME_MAX)
	verifier(PrecisionParachute.prime(10.0) < PrecisionParachute.prime(5.0) + 1.0 and PrecisionParachute.prime(10.0) > 0.0, "de moins en moins")
	verifier_egal(PrecisionParachute.prime(100.0), 0.0, "hors cible : rien")


func test_precision_la_cible_doit_etre_a_la_meme_hauteur() -> void:
	var centres: Array[Vector3] = [Vector3(0, 0, 0), Vector3(100, 10, 0)]
	verifier_proche(PrecisionParachute.distance_a_la_cible(Vector3(3, 0.5, 4), centres), 5.0, 0.01)
	verifier_proche(PrecisionParachute.distance_a_la_cible(Vector3(100, 10.2, 3), centres), 3.0, 0.01, "sur le toit : la cible du toit")
	verifier_proche(PrecisionParachute.distance_a_la_cible(Vector3(100, 0, 3), centres), Vector2(100, 3).length(), 0.01, "au sol sous le toit : pas la cible du toit")
	verifier_egal(PrecisionParachute.distance_a_la_cible(Vector3.ZERO, [] as Array[Vector3]), -1.0, "sans cible")


func test_cible_largage_et_heliport_du_palace() -> void:
	var racine := _hote()
	CibleLargage.construire(racine, Vector3(10, 0, 20))
	ModelesMaisons.construire(racine, "palace", true)
	var dans := 0
	for n: Node in racine.get_tree().get_nodes_in_group("cible_largage"):
		if racine.is_ancestor_of(n):
			dans += 1
	verifier_egal(dans, 2, "la cible au sol et l'héliport du palace sont des cibles")
	racine.free()


# ----- Fret -----

func test_fret_prime_et_balises() -> void:
	verifier_egal(Fret.prime("avion_gros", 500.0), 500.0 * 8.0 * 90.0)
	verifier_egal(Fret.prime("chasseur", 500.0), 0.0, "pas de soute")
	verifier(Fret.prime("gros_porteur", 500.0) > Fret.prime("avion_gros", 500.0) * 10.0, "le gros porteur paie bien plus")
	for id: String in Equilibrage.AERONEFS:
		verifier(Equilibrage.FRET_CAISSES.has(id) and Equilibrage.FRET_TARIF_M.has(id), "fret défini pour " + id)
	for precedente in range(-1, Fret.BALISES.size()):
		var vues: Dictionary = {}
		for k in 40:
			var i := Fret.tirer(precedente, float(k) / 40.0)
			verifier(i >= 0 and i < Fret.BALISES.size() and i != precedente, "balise valide et différente")
			vues[i] = true
		verifier(vues.size() >= Fret.BALISES.size() - (1 if precedente >= 0 else 0), "toutes les autres balises sortent")


func test_fret_livraison_il_faut_etre_pose_dans_le_cercle() -> void:
	var b := Fret.BALISES[1]
	verifier(Fret.livre(b + Vector2(3, 3), 1, true, 2.0), "posé dans le cercle")
	verifier(not Fret.livre(b + Vector2(3, 3), 1, true, 9.0), "trop vite")
	verifier(not Fret.livre(b + Vector2(3, 3), 1, false, 0.0), "pas au sol")
	verifier(not Fret.livre(b + Vector2(40, 0), 1, true, 0.0), "hors du cercle")
	verifier(not Fret.livre(b, -1, true, 0.0), "pas de livraison en cours")


func test_balises_loin_des_ecoles_et_de_l_aeroport() -> void:
	for b in Fret.BALISES:
		verifier(b.length() > DonneesReseau.RAYON_PARCELLES + 60.0, "loin des écoles")
		verifier(b.length() < DonneesReseau.RAYON_MONDE - 60.0, "dans la carte")
		var aeroport := Vector2(DonneesAeroport.ORIGINE.x, DonneesAeroport.ORIGINE.y)
		verifier(b.distance_to(aeroport) > 300.0, "loin de l'aéroport")


# ----- Météo -----

func test_meteo_est_la_meme_pour_tous() -> void:
	for t in [0.0, 1234.5, 1.7e9, 1.7e9 + 599.0]:
		verifier_egal(Meteo.a(t), Meteo.a(t), "déterministe")
	verifier_egal(Meteo.bloc(42), Meteo.bloc(42))


func test_meteo_repartition_et_continuite() -> void:
	var vus: Dictionary = {}
	var clairs := 0
	var vent_max := 0.0
	for n in range(2000, 5000):
		var b := Meteo.bloc(n)
		vus[b["ciel"]] = true
		if int(b["ciel"]) == 0:
			clairs += 1
		vent_max = maxf(vent_max, (b["vent"] as Vector2).length())
	verifier_egal(vus.size(), Meteo.CIELS.size(), "tous les temps arrivent")
	verifier(clairs > 900 and clairs < 1700, "le beau temps domine (%d / 3000)" % clairs)
	verifier(vent_max < 20.0, "vent raisonnable (%.1f m/s)" % vent_max)
	var duree := Equilibrage.METEO_BLOC_S
	for n in range(1000, 1300):
		var avant := Meteo.a(n * duree - 1.0)
		var apres := Meteo.a(n * duree + 1.0)
		verifier(absf(float(avant["pluie"]) - float(apres["pluie"])) < 0.15, "pas de saut de pluie au changement de bloc")
		verifier(((avant["vent"] as Vector2) - (apres["vent"] as Vector2)).length() < 1.5, "ni de vent")


func test_meteo_texte_et_ciel_impose() -> void:
	var m := Meteo.bloc_ciel(2, 7)
	verifier(float(m["pluie"]) > 0.3, "ciel de pluie")
	verifier("Pluie" in Meteo.texte(m) and "m/s" in Meteo.texte(m), "phrase lisible : " + Meteo.texte(m))
	verifier(float(Meteo.bloc_ciel(3, 7)["brouillard"]) > 0.5, "ciel de brouillard")


# ----- Course aérienne -----

func test_course_traversee_d_une_porte() -> void:
	var c := Vector3(0, 50, 0)
	var n := Vector3(0, 0, 1)
	verifier(CourseAerienne.traverse(c + Vector3(0, 0, -5), c + Vector3(0, 0, 5), c, n), "par le milieu")
	verifier(CourseAerienne.traverse(c + Vector3(15, 0, 5), c + Vector3(15, 0, -5), c, n), "dans l'autre sens, près du bord")
	verifier(not CourseAerienne.traverse(c + Vector3(25, 0, -5), c + Vector3(25, 0, 5), c, n), "à côté de la porte")
	verifier(not CourseAerienne.traverse(c + Vector3(0, 0, 5), c + Vector3(0, 0, 9), c, n), "sans la traverser")
	verifier(not CourseAerienne.traverse(c + Vector3(-5, 0, 1), c + Vector3(5, 0, 1), c, n), "parallèle au plan")
	for i in CourseAerienne.PORTES.size():
		verifier_proche(CourseAerienne.normale(i).length(), 1.0, 0.001, "normale unitaire")


func test_course_un_tour_complet() -> void:
	var course := CourseAerienne.new()
	verifier_egal(course.avancer(1.0, false), -1, "rien avant la première porte")
	verifier_egal(course.avancer(0.0, true), CourseAerienne.Etat.EN_COURS, "la première porte lance le chrono")
	verifier_egal(course.suivante, 1)
	for i in 6:
		course.avancer(10.0, false)
		verifier_egal(course.avancer(0.0, true), CourseAerienne.Etat.EN_COURS, "porte %d" % (i + 2))
	verifier_egal(course.suivante, 0, "reste l'arrivée")
	verifier_proche(course.temps, 60.0, 0.001)
	verifier_egal(course.avancer(4.0, true), CourseAerienne.Etat.TERMINEE, "l'arrivée termine le tour")
	verifier_proche(course.temps, 64.0, 0.001, "temps final")
	verifier_egal(course.franchies, CourseAerienne.PORTES.size(), "toutes les portes")
	verifier_egal(course.avancer(1.0, true), -1, "terminée : plus rien ne bouge")


func test_course_abandon_par_le_temps_ou_a_la_main() -> void:
	var course := CourseAerienne.new()
	course.avancer(0.0, true)
	verifier_egal(course.avancer(Equilibrage.COURSE_CIEL_TEMPS_MAX_S + 1.0, false), CourseAerienne.Etat.ABANDON, "trop long")
	course.demarrer()
	verifier_egal(course.etat, CourseAerienne.Etat.ATTENTE)
	course.avancer(0.0, true)
	course.abandonner()
	verifier_egal(course.etat, CourseAerienne.Etat.ABANDON, "abandon à la main")


func test_portes_dans_la_carte_et_hors_des_batiments() -> void:
	for p in CourseAerienne.PORTES:
		var monde := Vector2(DonneesAeroport.ORIGINE.x + p.x, DonneesAeroport.ORIGINE.y + p.z)
		verifier(monde.length() < DonneesReseau.RAYON_MONDE - Equilibrage.VOL_MARGE_BORD - Equilibrage.COURSE_CIEL_RAYON_M, "dans la carte : " + str(monde))
		verifier(p.y > Equilibrage.COURSE_CIEL_RAYON_M + 5.0 or p.y >= 25.0, "assez haut pour passer sans toucher le sol")
		verifier(p.y < Equilibrage.VOL_PLAFOND - 30.0, "sous le plafond")


func test_record_du_ciel_est_accepte_par_le_protocole() -> void:
	verifier(not Protocole.lire_records({"circuit": "ciel", "liste": [{"nom": "A", "temps": 41.5}]}).is_empty(), "classement aérien lu")
	verifier(Protocole.lire_records({"circuit": "inconnu", "liste": []}).is_empty(), "circuit inconnu refusé")
	verifier_egal(Protocole.message_record("ciel", 41.504)["temps"], 41.5)


# ----- Intérieurs des maisons ordinaires -----

func test_chaque_maison_ordinaire_a_ses_pieces_cloisons_et_meubles() -> void:
	for id: String in InterieurMaison.PLANS:
		if InterieurNoble.est_noble(id):
			continue
		var racine := _hote()
		var res := InterieurMaison.construire(racine, id, true)
		var maison: Node3D = res["racine"]
		var cloisons := maison.get_node("Cloisons") as Node3D
		var meubles := maison.get_node("Meubles") as Node3D
		var niveaux := InterieurMaison.etages(id)
		verifier(cloisons.get_child_count() >= 3 * niveaux, "des cloisons à chaque niveau (%s)" % id)
		verifier(meubles.get_child_count() >= 4 * niveaux, "des meubles à chaque niveau (%s)" % id)
		racine.free()


func test_pieces_du_fond_selon_la_largeur_et_l_etage() -> void:
	verifier_egal(InterieurStandard._pieces("petite", 0, 1, 8.0), ["chambre", "bain"] as Array[String], "petite maison : une chambre et une salle de bain")
	verifier_egal(InterieurStandard._pieces("longere", 0, 1, 17.0).size(), 3, "longère : trois pièces")
	verifier_egal(InterieurStandard._pieces("piscine", 0, 2, 15.0)[2], "spa", "la maison à piscine a un spa en bas")
	verifier_egal(InterieurStandard._pieces("moderne", 1, 2, 15.0)[0], "chambre", "chambres à l'étage")


func test_le_chateau_a_un_heliport_dans_son_jardin() -> void:
	var racine := _hote()
	ModelesMaisons.construire(racine, "chateau", false)
	var dans := 0
	for n: Node in racine.get_tree().get_nodes_in_group("cible_largage"):
		if racine.is_ancestor_of(n):
			dans += 1
	verifier_egal(dans, 1, "une aire d'atterrissage au sol")
	racine.free()
