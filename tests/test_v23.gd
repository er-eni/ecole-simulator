extends "res://tests/cas_de_test.gd"
## v0.23 : les maisons du centre (parcelles à vendre, dix modèles, chantiers) et le constructeur.


func test_prix_et_durees() -> void:
	verifier_egal(DonneesMaisons.IDS.size(), 10, "dix modèles")
	verifier_egal(Equilibrage.MAISONS_PRIX.size(), 10, "dix prix")
	verifier_egal(Equilibrage.MAISONS_DUREE_S.size(), 10, "dix durées")
	verifier_egal(Equilibrage.MAISON_PARCELLE_PRIX, 300000.0, "la parcelle coûte 300 k€")
	verifier_egal(Equilibrage.MAISONS_PRIX[0], 400000.0, "la moins chère : 400 k€")
	verifier_egal(Equilibrage.MAISONS_PRIX[9], 5000000000.0, "la plus chère : 5 Md€")
	verifier_egal(Equilibrage.MAISONS_DUREE_S[0], 600.0, "10 minutes pour la première")
	verifier_egal(Equilibrage.MAISONS_DUREE_S[9], 7200.0, "2 heures pour la dernière")
	for i in range(1, 10):
		verifier(Equilibrage.MAISONS_PRIX[i] > Equilibrage.MAISONS_PRIX[i - 1], "les prix montent (%d)" % i)
		verifier(Equilibrage.MAISONS_DUREE_S[i] > Equilibrage.MAISONS_DUREE_S[i - 1], "les durées montent (%d)" % i)
	for id in DonneesMaisons.IDS:
		for cle in ["maison.%s", "maison.%s.desc"]:
			verifier(Textes.TEXTES.has(cle % id), "texte " + (cle % id))
		verifier(ModelesMaisons.GABARITS.has(id), "gabarit de " + id)


func test_serveur_memes_regles() -> void:
	var source := FileAccess.get_file_as_string("res://serveur/src/maisons.js")
	var ids := ", ".join(DonneesMaisons.IDS.map(func(i: String) -> String: return "\"%s\"" % i))
	verifier(source.contains("MAISONS = [%s];" % ids), "mêmes identifiants de maisons")
	var durees := ", ".join(Equilibrage.MAISONS_DUREE_S.map(func(d: float) -> String: return str(int(d))))
	verifier(source.contains("DUREES_S = [%s];" % durees), "mêmes durées de chantier")
	verifier(source.contains("NB_PARCELLES_MAISON = %d;" % DonneesMaisons.nombre()), "même nombre de parcelles")


func test_parcelles_bien_placees() -> void:
	var polygones: Array[PackedVector2Array] = []
	for p in DonneesMaisons.nombre():
		var e: Array = DonneesMaisons.PARCELLES[p]
		var lacet := float(e[2])
		var pts := PackedVector2Array()
		for c: Vector2 in [Vector2(-DonneesMaisons.LARGEUR * 0.5, 0), Vector2(DonneesMaisons.LARGEUR * 0.5, 0), Vector2(DonneesMaisons.LARGEUR * 0.5, DonneesMaisons.PROFONDEUR), Vector2(-DonneesMaisons.LARGEUR * 0.5, DonneesMaisons.PROFONDEUR)]:
			var x := float(e[0]) + c.x * cos(lacet) + c.y * sin(lacet)
			var z := float(e[1]) - c.x * sin(lacet) + c.y * cos(lacet)
			pts.append(Vector2(x, z))
			verifier(maxf(absf(x), absf(z)) >= DonneesCentre.FACADE - 0.01, "parcelle %d : hors des routes" % (p + 1))
			verifier(Vector2(x, z).length() < DonneesReseau.RAYON_ROUTE - 8.0, "parcelle %d : à l'intérieur de la route circulaire" % (p + 1))
			verifier(Vector2(x, z).length() > MondeRond.RAYON_PLACE + 4.0, "parcelle %d : au-delà de la place des commerces" % (p + 1))
		polygones.append(pts)
	for i in polygones.size():
		for j in range(i + 1, polygones.size()):
			verifier(Geometry2D.intersect_polygons(polygones[i], polygones[j]).is_empty(), "parcelles %d et %d ne se chevauchent pas" % [i + 1, j + 1])
	# Aucune parcelle ne mord sur un commerce (qui tient dans 12 m autour de son point, sauf la tour du casino à l'ouest)
	for lieu: String in DonneesCentre.LIEUX:
		var l: Array = DonneesCentre.LIEUX[lieu]
		for pts in polygones:
			verifier(not Geometry2D.is_point_in_polygon(Vector2(float(l[0]), float(l[1])), pts), "%s : pas sur une parcelle" % lieu)


func test_constructeur_au_bord_de_la_route() -> void:
	var e := DonneesCentre.emplacement("constructeur")
	var pos: Vector3 = e["pos"]
	verifier(pos.z - DonneesReseau.CENTRE_QUARTIER.y >= DonneesCentre.FACADE, "hors de la route")
	verifier(Vector2(pos.x - DonneesReseau.CENTRE_QUARTIER.x, pos.z - DonneesReseau.CENTRE_QUARTIER.y).length() <= MondeRond.RAYON_PLACE, "dans la place")
	verifier_egal(e["lacet"], 0.0, "au nord de la route, façade vers le sud")


func test_regles_parcelle() -> void:
	var maisons: Array[Dictionary] = [{"p": 2, "nom": "Alice", "maison": "", "cible": "", "fin": 0.0}]
	var prix := DonneesMaisons.prix_parcelle()
	verifier_egal(ReglesMaisons.refus_parcelle(prix, maisons, "Bob", 4), "", "libre et assez d'argent")
	verifier_egal(ReglesMaisons.refus_parcelle(prix - 1.0, maisons, "Bob", 4), "argent", "pas assez")
	verifier_egal(ReglesMaisons.refus_parcelle(prix, maisons, "Bob", 2), "prise", "déjà prise")
	verifier_egal(ReglesMaisons.refus_parcelle(prix, maisons, "Alice", 5), "deja", "une seule par joueur")
	verifier_egal(ReglesMaisons.refus_parcelle(prix, maisons, "Bob", 10), "format", "n° invalide")
	verifier_egal(ReglesMaisons.refus_parcelle(prix, maisons, "Bob", -1), "format", "n° invalide")


func test_regles_chantier() -> void:
	var heure := 1000.0
	var chantier: Array[Dictionary] = [{"p": 0, "nom": "Alice", "maison": "", "cible": "palace", "fin": heure + 3600.0}]
	var etat := ReglesMaisons.etat_visuel(chantier[0], heure)
	verifier_egal(etat["chantier"], "palace", "en chantier")
	verifier_egal(etat["reste_s"], 3600.0, "reste une heure")
	verifier_proche(etat["progression"], 0.5, 0.0001, "à moitié")
	var fini := ReglesMaisons.etat_visuel(chantier[0], heure + 3600.0)
	verifier_egal(fini["maison"], "palace", "terminé à l'heure dite")
	verifier_egal(fini["chantier"], "", "plus de chantier")
	var argent := 9.0e9
	verifier_egal(ReglesMaisons.refus_construction(argent, chantier, "Alice", "petite", heure), "en_cours", "un chantier à la fois")
	verifier_egal(ReglesMaisons.refus_construction(argent, chantier, "Bob", "petite", heure), "sans_parcelle", "sans parcelle")
	verifier_egal(ReglesMaisons.refus_construction(argent, chantier, "Alice", "château", heure), "format", "modèle inconnu")
	var finie: Array[Dictionary] = [{"p": 0, "nom": "Alice", "maison": "petite", "cible": "", "fin": 0.0}]
	verifier_egal(ReglesMaisons.refus_construction(argent, finie, "Alice", "petite", heure), "deja", "déjà construite")
	verifier_egal(ReglesMaisons.refus_construction(399999.0, finie, "Alice", "pavillon", heure), "argent", "pas assez pour un pavillon")
	verifier_egal(ReglesMaisons.refus_construction(argent, finie, "Alice", "palace", heure), "", "changer de maison est permis")


func test_protocole_maisons() -> void:
	verifier_egal(Protocole.message_maison_parcelle(3), {"t": "maison_parcelle", "p": 3}, "achat de parcelle")
	verifier_egal(Protocole.message_maison_construire("manoir"), {"t": "maison_construire", "maison": "manoir"}, "chantier")
	var liste := Protocole.lire_maisons({"t": "maisons_etat", "liste": [
		{"p": 1, "nom": "Alice", "maison": "petite", "cible": "", "fin": 0},
		{"p": 2, "nom": "Bob", "maison": "", "cible": "palace", "fin": 5000},
		{"p": 99, "nom": "Eve", "maison": "", "cible": "", "fin": 0},
		{"p": 3, "nom": "Eve", "maison": "cabane", "cible": "", "fin": 0},
		{"p": 4, "nom": 5, "maison": "", "cible": "", "fin": 0},
		"n'importe quoi"]})
	verifier_egal(liste.size(), 2, "les entrées invalides sont écartées")
	verifier_egal(liste[1]["cible"], "palace", "chantier lu")
	verifier_egal(liste[1]["fin"], 5.0, "la fin est en secondes")
	verifier_egal(Protocole.lire_maisons({"liste": "x"}).size(), 0, "liste invalide")
	verifier_egal(Protocole.lire_maison_ok({"action": "parcelle", "p": 4}), {"action": "parcelle", "p": 4}, "achat confirmé")
	verifier_egal(Protocole.lire_maison_ok({"action": "construire", "maison": "palace", "fin": 7000})["fin"], 7.0, "chantier confirmé")
	verifier(Protocole.lire_maison_ok({"action": "construire", "maison": "cabane", "fin": 1}).is_empty(), "modèle inconnu refusé")
	verifier(Protocole.lire_maison_ok({"action": "parcelle", "p": 50}).is_empty(), "parcelle invalide refusée")


func test_modeles_se_construisent() -> void:
	for id in DonneesMaisons.IDS:
		var racine := Node3D.new()
		var maison := ModelesMaisons.construire(racine, id)
		verifier(maison.get_child_count() > 5, "%s : la maison a des éléments" % id)
		racine.free()
	# Les prismes de toit sont mis en cache et ont des normales vers l'extérieur
	var m := ModelesMaisons._mesh_prisme(8.0, 6.0, 2.0)
	verifier(m == ModelesMaisons._mesh_prisme(8.0, 6.0, 2.0), "maillage du toit en cache")
	var normales: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	verifier_egal(normales.size(), 24, "8 triangles (pentes, pignons et dessous)")
	verifier(normales[0].y > 0.0 and normales[0].z < 0.0, "pente avant : normale vers le haut et la route")
	var dessous := 0
	for n in normales:
		if n.y < -0.99:
			dessous += 1
	verifier_egal(dessous, 6, "le dessous du toit est fermé (2 triangles)")


func test_paliers_du_chantier() -> void:
	verifier_egal(ChantierMaison.palier(0.0), 0, "début")
	verifier_egal(ChantierMaison.palier(1.0), ChantierMaison.PALIERS, "fin")
	verifier_egal(ChantierMaison.palier(0.5), ChantierMaison.PALIERS / 2, "milieu")
	verifier_egal(ChantierMaison.palier(2.0), ChantierMaison.PALIERS, "borné")

func test_catalogue_et_chargement() -> void:
	for cle in ["chargement.jeu", "chargement.ecole", "chargement.ligne", "chargement.patience", "reseau.reconnexion",
			"maison.catalogue", "maison.confirmer_titre", "maison.confirmer_texte", "maison.confirmer_oui", "maison.confirmer_non"]:
		verifier(Textes.t(cle) != cle, "texte " + cle)
	verifier(Textes.t("maison.confirmer_texte", {"ancienne": "A", "nouvelle": "B", "prix": "1", "duree": "2"}).contains("A"), "la confirmation nomme l'ancienne maison")
	for id in DonneesMaisons.IDS:
		verifier(Textes.t("maison." + id + ".desc") != "maison." + id + ".desc", "description de " + id)
	# Les contrôles d'attente se créent sans scène
	var rouet := EcranChargement.rouet(40.0)
	verifier_egal(rouet.custom_minimum_size, Vector2(40, 40), "rouet")
	rouet.free()
	var barre := EcranChargement.barre(300.0, 10.0)
	verifier_egal(barre.custom_minimum_size, Vector2(300, 10), "barre d'attente")
	barre.free()
	verifier(not EcranChargement.plein_affiche() and not EcranChargement.bandeau_affiche(), "aucun écran d'attente au repos")
	var apercu := ApercuMaison.new()
	verifier_egal(apercu.custom_minimum_size, Vector2(ApercuMaison.TAILLE), "taille de la photo du catalogue")
	apercu.free()
