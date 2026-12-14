class_name Tablette
extends CanvasLayer
## Tablette de gestion [Tab] : un écran d'accueil à six tuiles (comme un téléphone), chacune ouvrant sa page
## avec un bouton « Retour ». Le jeu continue pendant que la tablette est ouverte ; seuls les déplacements sont suspendus.

## Les tuiles de l'accueil, dans l'ordre (l'indice sert de numéro de page).
const PAGES: Array[String] = ["acheter", "equipe", "ameliorer", "decor", "renaissance", "infos"]
const ACCUEIL := -1
const TAILLE_TUILE := Vector2(352, 236)

static var ouverte: bool = false

var joueur: Joueur

var _racine: Control
var _panneau: PanelContainer
var _tuiles: Array[Button] = []
var _sous_titres: Array[Label] = []
var _pages: Array[Control] = []
var _lignes: Array = []          # par page : boutons d'achat (pour « 2 achats possibles »)
var _accueil: Control
var _page: int = ACCUEIL
var _titre: Label
var _retour: Button
var _maj: Array[Callable] = []     # fonctions de rafraîchissement des lignes
var _lbl_info: Label
var _minuteur: float = 0.0


func _ready() -> void:
	layer = 30
	ouverte = false
	_racine = Control.new()
	_racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.theme = StyleJeu.theme
	add_child(_racine)
	var fond := ColorRect.new()
	fond.color = Color(0.05, 0.06, 0.1, 0.45)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(centre)
	_panneau = PanelContainer.new()
	_panneau.custom_minimum_size = Vector2(1180, 760)
	_panneau.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.FOND_SOMBRE, 36, 30, Palette.PANNEAU_SURVOL))
	centre.add_child(_panneau)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	_panneau.add_child(vb)

	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 20)
	vb.add_child(entete)
	_retour = Button.new()
	_retour.text = Textes.t("tablette.retour")
	_retour.focus_mode = Control.FOCUS_NONE
	_retour.custom_minimum_size = Vector2(170, 56)
	_retour.pressed.connect(func() -> void: _afficher_page(ACCUEIL))
	entete.add_child(_retour)
	_titre = StyleJeu.label("", 42, Palette.ACCENT, true)
	_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entete.add_child(_titre)
	entete.add_child(StyleJeu.label(Textes.t("tablette.fermer", {"touche": Parametres.nom_touche("tablette")}), 24, Palette.TEXTE_DOUX))

	var zone_pages := MarginContainer.new()
	zone_pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(zone_pages)
	_construire_accueil(zone_pages)
	for i in PAGES.size():
		# Chaque page défile (molette) quand ses lignes dépassent la hauteur de la tablette.
		var defilement := ScrollContainer.new()
		defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		zone_pages.add_child(defilement)
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 14)
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		defilement.add_child(page)
		_pages.append(page)
		_lignes.append([])
	_lbl_info = StyleJeu.label(" ", 26, Palette.ACCENT_2, true)
	_lbl_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_lbl_info)

	_construire_achats(_pages[0])
	_construire_portes_ouvertes(_pages[0])
	_construire_personnel(_pages[1])
	_construire_ameliorations(_pages[2])
	_construire_decor(_pages[3])
	_construire_renaissance(_pages[4])
	_section(_pages[4], Textes.t("tablette.boosts"))
	_construire_boosts(_pages[4])
	_construire_stats(_pages[5])
	_construire_aide(_pages[5])
	_afficher_page(ACCUEIL)
	visible = false


## L'accueil : six grandes tuiles, sur deux rangées.
func _construire_accueil(zone: Control) -> void:
	var centre := CenterContainer.new()
	zone.add_child(centre)
	_accueil = centre
	var grille := GridContainer.new()
	grille.columns = 3
	grille.add_theme_constant_override("h_separation", 18)
	grille.add_theme_constant_override("v_separation", 18)
	centre.add_child(grille)
	for i in PAGES.size():
		var tuile := Button.new()
		tuile.name = "Tuile_" + PAGES[i]
		tuile.focus_mode = Control.FOCUS_NONE
		tuile.custom_minimum_size = TAILLE_TUILE
		tuile.add_theme_stylebox_override("normal", StyleJeu.boite(Palette.PANNEAU_CLAIR, 24, 16))
		tuile.add_theme_stylebox_override("hover", StyleJeu.boite(Palette.PANNEAU_SURVOL, 24, 16))
		tuile.add_theme_stylebox_override("pressed", StyleJeu.boite(Palette.PANNEAU_SURVOL, 24, 16))
		tuile.add_theme_stylebox_override("disabled", StyleJeu.boite(Color(Palette.PANNEAU_CLAIR, 0.35), 24, 16))
		var index := i
		tuile.pressed.connect(func() -> void: _afficher_page(index))
		grille.add_child(tuile)
		var contenu := VBoxContainer.new()
		contenu.set_anchors_preset(Control.PRESET_FULL_RECT)
		contenu.alignment = BoxContainer.ALIGNMENT_CENTER
		contenu.add_theme_constant_override("separation", 10)
		contenu.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tuile.add_child(contenu)
		contenu.add_child(IconeTuile.new(PAGES[i]))
		var nom := StyleJeu.label(Textes.t("tuile." + PAGES[i]), 36, Palette.TEXTE, true)
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		contenu.add_child(nom)
		var sous_titre := StyleJeu.label("", 24, Palette.TEXTE_DOUX)
		sous_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		contenu.add_child(sous_titre)
		_tuiles.append(tuile)
		_sous_titres.append(sous_titre)

func _exit_tree() -> void:
	ouverte = false


func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event.is_action_pressed("tablette"):
		get_viewport().set_input_as_handled()
		if visible:
			fermer()
		elif joueur == null or joueur.controles_actifs:
			ouvrir()
	elif visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		# Échap revient d'abord à l'accueil, puis ferme. Dans un navigateur, une fermeture par Échap ne rend pas la
		# souris au jeu (seule une autre touche ou un clic le peut) : on demande alors la touche de la tablette.
		if _page != ACCUEIL:
			_afficher_page(ACCUEIL)
		elif OS.has_feature("web"):
			_lbl_info.text = Textes.t("tablette.fermer_avec", {"touche": Parametres.nom_touche("tablette")})
		else:
			fermer()


func ouvrir() -> void:
	visible = true
	ouverte = true
	_afficher_page(ACCUEIL)
	if joueur != null:
		joueur.controles_actifs = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rafraichir()
	_panneau.pivot_offset = _panneau.size * 0.5
	_panneau.scale = Vector2(0.85, 0.85)
	_panneau.create_tween().tween_property(_panneau, "scale", Vector2.ONE, 0.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func fermer() -> void:
	visible = false
	ouverte = false
	if joueur != null:
		joueur.controles_actifs = true
	Input.mouse_mode = Parametres.mode_souris_jeu()


func _process(delta: float) -> void:
	if not visible:
		return
	_minuteur -= delta
	if _minuteur <= 0.0:
		_minuteur = 0.2
		_rafraichir()


func _rafraichir() -> void:
	for f in _maj:
		f.call()
	# Les rubriques s'ouvrent au fil de la progression : une tuile fermée dit comment l'ouvrir.
	_regler_tuile(0, "", _texte_possibles(0))
	_regler_tuile(1, "" if Deblocages.personnel(EtatJeu.statistiques) else Textes.t("tuile.apres_diplome"), _texte_possibles(1))
	_regler_tuile(2, "" if Deblocages.ameliorations(EtatJeu.statistiques) else Textes.t("tuile.apres_eleve"), _texte_possibles(2))
	_regler_tuile(3, "", Textes.t("decor.%s.nom" % EtatJeu.perso.theme))
	_regler_tuile(4, "", _texte_renaissance())
	_regler_tuile(5, "", Textes.t("tuile.satisfaction", {"valeur": roundi(EtatJeu.ecole().satisfaction)}))


func _regler_tuile(index: int, verrou: String, texte: String) -> void:
	var tuile := _tuiles[index]
	tuile.disabled = verrou != ""
	tuile.modulate = Color(1, 1, 1, 0.6) if tuile.disabled else Color.WHITE
	_sous_titres[index].text = verrou if tuile.disabled else texte
	var achats := not tuile.disabled and index <= 2 and _nb_possibles(index) > 0
	_sous_titres[index].add_theme_color_override("font_color", Palette.ACCENT_2 if achats else Palette.TEXTE_DOUX)


## Nombre d'achats que le joueur peut faire tout de suite sur cette page.
func _nb_possibles(index: int) -> int:
	var n := 0
	for l: Dictionary in _lignes[index]:
		var b: Button = l["bouton"]
		if (l["cadre"] as Control).visible and not b.disabled and not b.has_meta("hors_compte"):
			n += 1
	return n


func _texte_possibles(index: int) -> String:
	var n := _nb_possibles(index)
	if n == 0:
		return Textes.t("tuile.rien")
	return Textes.t("tuile.possible") if n == 1 else Textes.t("tuile.possibles", {"n": n})


func _texte_renaissance() -> String:
	var gain := EtatJeu.points_renaissance()
	if gain >= 1:
		return Textes.t("tuile.points_gagner", {"points": gain})
	if EtatJeu.renaissance.points >= 1:
		return Textes.t("tuile.points_depenser", {"points": EtatJeu.renaissance.points})
	return Textes.t("tuile.seuil", {"seuil": FormatNombres.argent(Renaissance.seuil(EtatJeu.renaissance.nombre))})


## Montre une page (ACCUEIL pour les tuiles).
func _afficher_page(index: int) -> void:
	_page = index
	_accueil.visible = index == ACCUEIL
	for i in _pages.size():
		(_pages[i].get_parent() as ScrollContainer).visible = i == index
	if index != ACCUEIL:
		(_pages[index].get_parent() as ScrollContainer).scroll_vertical = 0
	_retour.visible = index != ACCUEIL
	_titre.text = Textes.t("tablette.titre") if index == ACCUEIL else Textes.t("tuile." + PAGES[index])
	_lbl_info.text = " "


## Un intertitre dans une page.
func _section(page: VBoxContainer, titre: String) -> void:
	page.add_child(StyleJeu.label(titre, 32, Palette.ACCENT, true))

# ------------------------------------------------------------------
# Pages
# ------------------------------------------------------------------

func _construire_achats(page: VBoxContainer) -> void:
	var m := EtatJeu.ecole()
	# Poste informatique
	var l_poste := _ligne(page, Textes.t("tablette.poste"), Textes.t("tablette.poste_desc"))
	l_poste["bouton"].pressed.connect(func() -> void:
		if EtatJeu.ecole().commander_poste():
			_succes(l_poste["bouton"], Textes.t("tablette.commande_ok")))
	_maj.append(func() -> void:
		var e := EtatJeu.ecole()
		var b: Button = l_poste["bouton"]
		(l_poste["etat"] as Label).text = Textes.t("tablette.poste_etat", {"livraison": e.livraisons.size(),
			"cartons": e.cartons, "libres": maxi(e.postes_commandables(), 0)})
		if e.postes_commandables() <= 0:
			b.text = Textes.t("tablette.complet")
			b.disabled = true
		else:
			b.text = Textes.t("tablette.commander", {"prix": FormatNombres.argent(e.prix_poste())})
			b.disabled = not EtatJeu.portefeuille.peut_payer(e.prix_poste()))
	# Salles à ouvrir
	for s in m.nb_salles():
		if m.prix_salle(s) <= 0.0:
			continue
		var salle := s
		var l_salle := _ligne(page, m.nom_salle(s), Textes.t("tablette.salle_desc",
			{"postes": int(m.definition["salles"][s]["postes"]),
			"gain": int(round((m.rentabilite_salle(s) - 1.0) * 100.0))}))
		l_salle["bouton"].pressed.connect(func() -> void:
			if EtatJeu.ecole().debloquer_salle(salle):
				_succes(l_salle["bouton"], Textes.t("flottant.salle_ouverte")))
		_maj.append(func() -> void:
			var e := EtatJeu.ecole()
			var b: Button = l_salle["bouton"]
			# Une seule salle à ouvrir proposée à la fois, après le premier diplômé.
			_montrer(l_salle, Deblocages.personnel(EtatJeu.statistiques) and e.salles_debloquees[salle - 1])
			if e.salles_debloquees[salle]:
				b.text = Textes.t("tablette.ouverte")
				b.disabled = true
			else:
				b.text = Textes.t("tablette.ouvrir", {"prix": FormatNombres.argent(e.prix_salle(salle))})
				b.disabled = not EtatJeu.portefeuille.peut_payer(e.prix_salle(salle)))


## Améliorations du joueur lui-même, valables dans toutes les villes.
func _construire_personnage(page: VBoxContainer) -> void:
	for type in ProfilJoueur.TYPES:
		var t := type
		var l := _ligne(page, Textes.t("perso." + t), Textes.t("perso.%s_desc" % t))
		l["bouton"].pressed.connect(func() -> void:
			if EtatJeu.profil.ameliorer(t):
				_succes(l["bouton"], Textes.t("perso." + t)))
		_maj.append(func() -> void:
			var pj := EtatJeu.profil
			var b: Button = l["bouton"]
			var prix := pj.prix(t)
			var valeur := pj.capacite_cartons() if t == "cartons" \
				else int(round((Equilibrage.MAINTIEN_FACTEURS[0] / pj.facteur_maintien() - 1.0) * 100.0))
			if t == "prime":
				valeur = int(round(EtatJeu.ecole().delai_livraison()))
			(l["etat"] as Label).text = Textes.t("perso.%s_etat" % t, {"valeur": valeur})
			b.text = Textes.t("amelioration.max") if prix < 0.0 else Textes.t("amelioration.ameliorer", {"prix": FormatNombres.argent(prix)})
			b.disabled = prix < 0.0 or not EtatJeu.portefeuille.peut_payer(prix))


func _construire_ameliorations(page: VBoxContainer) -> void:
	_section(page, Textes.t("tuile.toi"))
	_construire_personnage(page)
	_section(page, Textes.t("tuile.ton_ecole"))
	var l_cours := _ligne(page, Textes.t("amelioration.cours"), Textes.t("amelioration.cours_desc"))
	l_cours["bouton"].pressed.connect(func() -> void:
		if EtatJeu.ecole().ameliorer_cours():
			_succes(l_cours["bouton"], Textes.t("flottant.amelioration")))
	_maj.append(func() -> void:
		var e := EtatJeu.ecole()
		var b: Button = l_cours["bouton"]
		var prix := e.prix_amelioration_cours()
		var niveaux := Equilibrage.SESSION_DUREES_S.size() - 1
		var variables := {"niveau": e.niveau_cours, "max": niveaux, "duree": int(e.duree_session())}
		if prix < 0.0:
			(l_cours["etat"] as Label).text = Textes.t("amelioration.cours_etat", variables)
			b.text = Textes.t("amelioration.max")
			b.disabled = true
		else:
			variables["suivante"] = int(Equilibrage.SESSION_DUREES_S[e.niveau_cours + 1])
			(l_cours["etat"] as Label).text = Textes.t("amelioration.cours_suivant", variables)
			b.text = Textes.t("amelioration.ameliorer", {"prix": FormatNombres.argent(prix)})
			b.disabled = not EtatJeu.portefeuille.peut_payer(prix))
	for id_confort: String in Equilibrage.CONFORT:
		var c := id_confort
		var l := _ligne(page, Textes.t("confort." + c), Textes.t("confort.%s_desc" % c))
		(l["etat"] as Label).text = Textes.t("confort.bonus", {"bonus": int(Equilibrage.CONFORT[c]["bonus"])})
		l["bouton"].pressed.connect(func() -> void:
			if EtatJeu.ecole().acheter_confort(c):
				_succes(l["bouton"], Textes.t("confort." + c)))
		var rang := Equilibrage.CONFORT.keys().find(c)
		_maj.append(func() -> void:
			var b: Button = l["bouton"]
			var prix := EtatJeu.ecole().prix_confort(c)
			_montrer(l, rang < Deblocages.nb_conforts_visibles(EtatJeu.ecole().confort.size()) or EtatJeu.ecole().a_confort(c))
			if EtatJeu.ecole().a_confort(c):
				b.text = Textes.t("amelioration.achete")
				b.disabled = true
			else:
				b.text = Textes.t("amelioration.acheter", {"prix": FormatNombres.argent(prix)})
				b.disabled = not EtatJeu.portefeuille.peut_payer(prix))


## Un prof par salle, embauchés dans l'ordre.
func _construire_profs(page: VBoxContainer) -> void:
	var m := EtatJeu.ecole()
	for s in m.nb_salles():
		var salle := s
		var l := _ligne(page, Textes.t("tablette.prof", {"salle": m.nom_salle(s)}), Textes.t("tablette.prof_desc"))
		l["bouton"].pressed.connect(func() -> void:
			if EtatJeu.ecole().profs == salle and EtatJeu.ecole().embaucher_prof():
				_succes(l["bouton"], Textes.t("tablette.en_poste")))
		_maj.append(func() -> void:
			var e := EtatJeu.ecole()
			var b: Button = l["bouton"]
			# Progressif : seulement les profs en poste et le prochain à embaucher.
			_montrer(l, Deblocages.profs(EtatJeu.statistiques) and salle <= e.profs)
			b.disabled = true
			if e.profs > salle:
				b.text = Textes.t("tablette.en_poste")
			elif not e.salles_debloquees[salle]:
				b.text = Textes.t("tablette.prof_salle_fermee")
			elif e.profs < salle:
				b.text = Textes.t("tablette.prof_ordre")
			else:
				b.text = Textes.t("tablette.embaucher", {"prix": FormatNombres.argent(e.prix_prof())})
				b.disabled = not EtatJeu.portefeuille.peut_payer(e.prix_prof()))


func _construire_agent(page: VBoxContainer) -> void:
	var l := _ligne(page, Textes.t("employe.agent"), Textes.t("employe.agent_desc"))
	l["bouton"].pressed.connect(func() -> void:
		if EtatJeu.ecole().ameliorer_agent():
			_succes(l["bouton"], Textes.t("employe.agent")))
	_maj.append(func() -> void:
		var e := EtatJeu.ecole()
		var b: Button = l["bouton"]
		var prix := e.prix_agent()
		_montrer(l, Deblocages.agent(EtatJeu.statistiques))
		(l["etat"] as Label).text = "" if e.agent_niveau == 0 else Textes.t("tablette.agent_etat",
			{"niveau": e.agent_niveau, "duree": int(Equilibrage.AGENT_DUREES_TACHE_S[e.agent_niveau - 1])})
		if prix < 0.0:
			b.text = Textes.t("amelioration.max")
		elif e.agent_niveau == 0:
			b.text = Textes.t("tablette.embaucher", {"prix": FormatNombres.argent(prix)})
		else:
			b.text = Textes.t("tablette.former", {"niveau": e.agent_niveau + 1, "prix": FormatNombres.argent(prix)})
		b.disabled = prix < 0.0 or not EtatJeu.portefeuille.peut_payer(prix))


## Affiche ou masque toute la ligne d'un achat (découverte progressive).
func _montrer(l: Dictionary, visible_ligne: bool) -> void:
	(l["cadre"] as Control).visible = visible_ligne


func _construire_personnel(page: VBoxContainer) -> void:
	for type: String in Equilibrage.EMPLOYES:
		var t := type
		var l := _ligne(page, Textes.t("employe." + type), Textes.t("employe.%s_desc" % type))
		l["bouton"].pressed.connect(func() -> void:
			var e := EtatJeu.ecole()
			if e.a_employe(t):
				if e.former_employe(t):
					_succes(l["bouton"], Textes.t("tablette.employe_forme", {"nom": Textes.t("employe." + t)}))
			elif e.embaucher(t):
				_succes(l["bouton"], Textes.t("employe." + t)))
		_maj.append(func() -> void:
			var e := EtatJeu.ecole()
			var b: Button = l["bouton"]
			(l["etat"] as Label).text = ""
			if e.a_employe(t):
				var prix_f := e.prix_formation_employe(t)
				(l["etat"] as Label).text = Textes.t("tablette.employe_niveau", {"niveau": e.niveau_employe(t),
					"vitesse": "%.1f" % e.vitesse_employe(t)})
				if prix_f < 0.0:
					b.text = Textes.t("amelioration.max")
					b.disabled = true
				else:
					b.text = Textes.t("tablette.former", {"niveau": e.niveau_employe(t) + 1, "prix": FormatNombres.argent(prix_f)})
					b.disabled = not EtatJeu.portefeuille.peut_payer(prix_f)
			else:
				b.text = Textes.t("tablette.embaucher", {"prix": FormatNombres.argent(e.prix_employe(t))})
				b.disabled = not EtatJeu.portefeuille.peut_payer(e.prix_employe(t)))
	_construire_agent(page)
	_construire_profs(page)


func _construire_stats(page: VBoxContainer) -> void:
	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 60)
	grille.add_theme_constant_override("v_separation", 14)
	page.add_child(grille)
	var lignes := ["tablette.stat_eleves", "tablette.stat_places", "tablette.stat_revenu", "tablette.stat_satisfaction",
		"tablette.stat_multiplicateur", "tablette.stat_reputation", "tablette.stat_diplomes", "tablette.stat_contrats",
		"tablette.stat_total", "tablette.stat_cours", "tablette.stat_palier"]
	var valeurs: Array[Label] = []
	for cle: String in lignes:
		grille.add_child(StyleJeu.label(Textes.t(cle), 30, Palette.TEXTE_DOUX))
		var v := StyleJeu.label("", 30, Palette.TEXTE, true)
		grille.add_child(v)
		valeurs.append(v)
	_maj.append(func() -> void:
		var e := EtatJeu.ecole()
		var textes := [
			str(e.nb_eleves()),
			"%d / %d" % [e.places_totales(), e.nb_postes_total()],
			Textes.t("hud.revenu", {"montant": FormatNombres.revenu(e.revenu_par_seconde())}),
			"%d %%" % roundi(e.satisfaction),
			"x%.2f" % e.multiplicateur_satisfaction(),
			FormatNombres.compact(e.reputation),
			str(e.diplomes),
			str(int(EtatJeu.statistiques.get("contrats_signes", 0.0))),
			FormatNombres.argent(EtatJeu.argent_total_gagne),
			"%d s" % int(e.duree_session()),
			Textes.t("contrat.palier_%d" % e.palier_max),
		]
		for i in valeurs.size():
			valeurs[i].text = textes[i])


## Portes ouvertes : on missionne des élèves (leur formation est suspendue) pour attirer de nouveaux prospects.
func _construire_portes_ouvertes(page: VBoxContainer) -> void:
	var l := _ligne(page, Textes.t("evenement.po_titre"), Textes.t("evenement.po_desc",
		{"guides": Equilibrage.PO_GUIDES_MAX, "secondes": int(Equilibrage.PO_DUREE_S)}))
	(l["bouton"] as Button).set_meta("hors_compte", true)
	l["bouton"].pressed.connect(func() -> void:
		var r := EtatJeu.ecole().evenements.lancer_portes_ouvertes()
		if r == "ok":
			_succes(l["bouton"], Textes.t("evenement.po_titre")))
	_maj.append(func() -> void:
		var ev := EtatJeu.ecole().evenements
		var b: Button = l["bouton"]
		(l["etat"] as Label).text = ""
		if ev.portes_ouvertes_en_cours():
			b.text = Textes.t("evenement.po_en_cours", {"secondes": ceili(ev.po_restant)})
			b.disabled = true
		elif ev.po_recharge > 0.0:
			b.text = Textes.t("evenement.recharge", {"secondes": ceili(ev.po_recharge)})
			b.disabled = true
		else:
			b.text = Textes.t("evenement.po_lancer")
			b.disabled = EtatJeu.ecole().nb_eleves() == 0)


## Thèmes de décoration de l'école (personnalisation).
func _construire_decor(page: VBoxContainer) -> void:
	for id: String in DonneesDecor.ORDRE:
		var theme := id
		var l := _ligne(page, Textes.t("decor.%s.nom" % id), Textes.t("decor.desc"))
		l["bouton"].pressed.connect(func() -> void:
			var prix := EtatJeu.ecole().prix_local(float(DonneesDecor.THEMES[theme]["prix"]))
			if EtatJeu.perso.choisir(theme, prix):
				_succes(l["bouton"], Textes.t("decor.%s.nom" % theme)))
		_maj.append(func() -> void:
			var p := EtatJeu.perso
			var prix := EtatJeu.ecole().prix_local(float(DonneesDecor.THEMES[theme]["prix"]))
			var b: Button = l["bouton"]
			if p.theme == theme:
				b.text = Textes.t("decor.actuel")
				b.disabled = true
			elif p.possedes.has(theme):
				b.text = Textes.t("decor.choisir")
				b.disabled = false
			else:
				b.text = Textes.t("decor.acheter", {"prix": FormatNombres.argent(prix)})
				b.disabled = not EtatJeu.portefeuille.peut_payer(prix))


## Renaissance : points à gagner, bouton (confirmation en deux temps) et boosts permanents.
func _construire_renaissance(page: VBoxContainer) -> void:
	var l := _ligne(page, Textes.t("renaissance.titre"), Textes.t("renaissance.desc"))
	var etat := {"confirme": false}
	l["bouton"].pressed.connect(func() -> void:
		if EtatJeu.points_renaissance() < 1:
			return
		if not etat["confirme"]:
			etat["confirme"] = true
			get_tree().create_timer(4.0).timeout.connect(func() -> void: etat["confirme"] = false)
			_rafraichir()
			return
		etat["confirme"] = false
		var gain := EtatJeu.renaitre()
		if gain > 0:
			Sauvegarde.sauvegarder()
			fermer()
			EcranChargement.changer_scene(get_tree(), "res://jeu/jeu.tscn", "chargement.ecole"))
	_maj.append(func() -> void:
		var points := EtatJeu.points_renaissance()
		_montrer(l, points >= 1 or EtatJeu.renaissance.nombre > 0)
		var b: Button = l["bouton"]
		(l["etat"] as Label).text = Textes.t("renaissance.etat", {"points": EtatJeu.renaissance.points,
			"nombre": EtatJeu.renaissance.nombre, "bonus": int(roundf((EtatJeu.renaissance.multiplicateur() - 1.0) * 100.0))})
		b.disabled = points < 1
		if points < 1:
			b.text = Textes.t("renaissance.rien", {"seuil": FormatNombres.argent(Renaissance.seuil(EtatJeu.renaissance.nombre))})
		elif etat["confirme"]:
			b.text = Textes.t("renaissance.confirmer")
		else:
			b.text = Textes.t("renaissance.bouton", {"points": points}))
	for id: String in DonneesRenaissance.ORDRE:
		var boost := id
		var lb := _ligne(page, Textes.t("renaissance.%s.nom" % id), Textes.t("renaissance.%s.desc" % id))
		lb["bouton"].pressed.connect(func() -> void:
			if EtatJeu.renaissance.acheter(boost):
				Sauvegarde.sauvegarder()
				_succes(lb["bouton"], Textes.t("renaissance.%s.nom" % boost)))
		_maj.append(func() -> void:
			var r := EtatJeu.renaissance
			# Visibles dès qu'on peut renaître, pour savoir ce qu'on y gagnera.
			_montrer(lb, r.nombre > 0 or EtatJeu.points_renaissance() > 0)
			var prix := r.prix(boost)
			var ferme := prix >= 0 and r.niveau(boost) >= r.niveau_ouvert(boost)
			(lb["etat"] as Label).text = Textes.t("renaissance.niveau", {"niveau": r.niveau(boost),
				"max": int(DonneesRenaissance.BOOSTS[boost]["niveau_max"])})
			var b: Button = lb["bouton"]
			if prix < 0:
				b.text = Textes.t("amelioration.max")
			elif ferme:
				b.text = Textes.t("renaissance.verrou", {"numero": r.renaissance_requise(boost)})
			else:
				b.text = Textes.t("renaissance.acheter", {"prix": prix})
			b.disabled = prix < 0 or ferme or prix > r.points)


## Tous les bonus en cours, rangés par origine.
func _construire_boosts(page: VBoxContainer) -> void:
	var total := StyleJeu.label("", 34, Palette.ARGENT, true)
	page.add_child(total)
	var liste := VBoxContainer.new()
	liste.add_theme_constant_override("separation", 8)
	page.add_child(liste)
	var etat := {"signature": "?"}
	_maj.append(func() -> void:
		total.text = Textes.t("boosts.total", {"facteur": "%.2f" % BilanBoosts.revenus_permanents()})
		var sections := BilanBoosts.sections()
		var signature := str(sections)
		if signature == etat["signature"]:
			return
		etat["signature"] = signature
		for enfant in liste.get_children():
			liste.remove_child(enfant)
			enfant.queue_free()
		for s: Dictionary in sections:
			liste.add_child(StyleJeu.label(str(s["titre"]), 30, Palette.ACCENT, true))
			for texte: String in s["lignes"]:
				var l := StyleJeu.label(texte, 24, Palette.TEXTE)
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				liste.add_child(l))


## Collection de cartes et fiches déjà découvertes (reconstruites quand elles changent).
func _construire_aide(page: VBoxContainer) -> void:
	var bascule := Button.new()
	bascule.focus_mode = Control.FOCUS_NONE
	bascule.pressed.connect(func() -> void:
		EtatJeu.aides.actives = not EtatJeu.aides.actives
		_rafraichir())
	page.add_child(bascule)
	var liste := VBoxContainer.new()
	liste.add_theme_constant_override("separation", 12)
	page.add_child(liste)
	var etat := {"signature": "?"}
	_maj.append(func() -> void:
		bascule.text = Textes.t("aide.fiches_actives" if EtatJeu.aides.actives else "aide.fiches_coupees")
		var cartes := EtatJeu.cartes
		var signature := str(cartes.possedees, cartes.diplomes(), EtatJeu.aides.vues)
		if signature == etat["signature"]:
			return
		etat["signature"] = signature
		for enfant in liste.get_children():
			liste.remove_child(enfant)
			enfant.queue_free()
		liste.add_child(StyleJeu.label(Textes.t("aide.cartes"), 32, Palette.ACCENT, true))
		liste.add_child(StyleJeu.label(Textes.t("aide.prochaine_carte",
			{"diplomes": mini(cartes.diplomes(), Cartes.seuil(cartes.choisies)), "seuil": Cartes.seuil(cartes.choisies)}), 24, Palette.ACCENT_2))
		if cartes.possedees.is_empty():
			liste.add_child(StyleJeu.label(Textes.t("aide.aucune_carte"), 24, Palette.TEXTE_DOUX))
		for id: String in cartes.possedees:
			liste.add_child(StyleJeu.label("%s ×%d : %s" % [Textes.t("carte.%s.nom" % id), int(cartes.possedees[id]),
				Textes.t("carte.%s.desc" % id)], 26, Palette.TEXTE))
		liste.add_child(StyleJeu.label(Textes.t("aide.fiches"), 32, Palette.ACCENT, true))
		if EtatJeu.aides.vues.is_empty():
			liste.add_child(StyleJeu.label(Textes.t("aide.aucune_fiche"), 24, Palette.TEXTE_DOUX))
		for id: String in EtatJeu.aides.vues:
			liste.add_child(StyleJeu.label(Textes.t("fiche.%s.titre" % id), 28, Palette.ACCENT_2, true))
			var corps := StyleJeu.label(Textes.t("fiche.%s.texte" % id), 22, Palette.TEXTE_DOUX)
			corps.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			liste.add_child(corps))


## Ligne d'achat : titre, description, état, bouton. Renvoie {"bouton", "etat"}.
func _ligne(page: VBoxContainer, titre: String, description: String) -> Dictionary:
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.PANNEAU_CLAIR, 18, 16))
	page.add_child(cadre)
	var rang := _pages.find(page)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 24)
	cadre.add_child(hb)
	var textes := VBoxContainer.new()
	textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(textes)
	textes.add_child(StyleJeu.label(titre, 32, Palette.TEXTE, true))
	var desc := StyleJeu.label(description, 24, Palette.TEXTE_DOUX)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textes.add_child(desc)
	var etat := StyleJeu.label("", 22, Palette.ACCENT_2)
	textes.add_child(etat)
	var b := Button.new()
	b.custom_minimum_size = Vector2(300, 70)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", StyleJeu.boite(Palette.ACCENT_2.darkened(0.25), 14, 12))
	b.add_theme_stylebox_override("hover", StyleJeu.boite(Palette.ACCENT_2, 14, 12))
	b.add_theme_stylebox_override("disabled", StyleJeu.boite(Color(Palette.FOND_SOMBRE, 0.6), 14, 12))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(b)
	var ligne := {"bouton": b, "etat": etat, "cadre": cadre}
	if rang >= 0:
		_lignes[rang].append(ligne)
	return ligne


func _succes(b: Button, message: String) -> void:
	_lbl_info.text = message
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(1.12, 1.12), 0.06)
	tw.tween_property(b, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_rafraichir()
