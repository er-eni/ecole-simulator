class_name Hud
extends CanvasLayer
## Interface en jeu : argent (compteur qui défile), revenu/s, élèves, réticule,
## info-bulle de l'objet visé, notifications (sauvegarde…).

var joueur: Joueur

var _racine: Control
var _lbl_argent: Label
var _lbl_revenu: Label
var _lbl_eleves: Label
var _reticule: Reticule
var _infobulle: PanelContainer
var _lbl_infobulle: Label
var _notification: PanelContainer
var _lbl_notification: Label
var _lbl_satisfaction: Label
var _barre_satisfaction: ProgressBar
var _style_satisfaction: StyleBoxFlat
var _lbl_reputation: Label
var _objectif: PanelContainer
var _lbl_objectif: Label
var _alertes: VBoxContainer
var _lbl_alertes: Array[Label] = []
var _argent_affiche: float = 0.0
var _minuteur_infos: float = 0.0
var _tween_notification: Tween
var _effets: VBoxContainer
var _lbl_effets: Dictionary = {}
var _barre_rush: ProgressBar
var _voile_nausee: ColorRect


func _ready() -> void:
	layer = 10
	_racine = Control.new()
	_racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_racine.theme = StyleJeu.theme
	add_child(_racine)
	_voile_nausee = ColorRect.new()
	_voile_nausee.set_anchors_preset(Control.PRESET_FULL_RECT)
	_voile_nausee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_voile_nausee.color = Color(0.35, 0.65, 0.1, 0.0)
	_racine.add_child(_voile_nausee)
	_construire_effets()
	EtatJeu.boulangerie.fournee.connect(_sur_fournee)
	_construire_panneau_ressources()
	_construire_centre()
	_construire_notification()

	_construire_objectif()
	_construire_alertes()

	_argent_affiche = EtatJeu.argent
	EtatJeu.argent_change.connect(_sur_argent_change)
	Sauvegarde.sauvegarde_effectuee.connect(_sur_sauvegarde)
	Compte.etage_perdu.connect(_sur_etage_perdu)
	if joueur != null:
		joueur.interaction_refusee.connect(_sur_interaction_refusee)
	var m := EtatJeu.ecole()
	m.eleve_inscrit.connect(_sur_eleve_inscrit)
	m.eleve_diplome.connect(_sur_eleve_diplome)
	m.palier_debloque.connect(_sur_palier_debloque)
	m.evenements.evenement.connect(_sur_evenement)
	m.greve_change.connect(_sur_greve)
	_actualiser_infos()
	if EtatJeu.source_chargement == "bak":
		notifier(Textes.t("hud.restauree_bak"), Palette.DANGER)


func _sur_palier_debloque(palier: int) -> void:
	notifier(Textes.t("hud.palier_debloque", {"nom": Textes.t("contrat.palier_%d" % palier)}), Palette.ARGENT)


func _sur_greve(en_greve: bool) -> void:
	_actualiser_infos()
	if not en_greve:
		notifier(Textes.t("hud.greve_finie"), Palette.ARGENT)


func _construire_panneau_ressources() -> void:
	var panneau := PanelContainer.new()
	panneau.position = Vector2(28, 24)
	panneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_racine.add_child(panneau)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	panneau.add_child(vb)
	_lbl_argent = StyleJeu.label("0 €", 54, Palette.ARGENT, true)
	_lbl_argent.add_theme_font_override("font", StyleJeu.police_noire)
	vb.add_child(_lbl_argent)
	_lbl_revenu = StyleJeu.label("", 26, Palette.TEXTE_DOUX)
	vb.add_child(_lbl_revenu)
	_lbl_eleves = StyleJeu.label("", 30, Palette.ELEVE, true)
	vb.add_child(_lbl_eleves)
	_lbl_satisfaction = StyleJeu.label("", 24, Palette.TEXTE)
	vb.add_child(_lbl_satisfaction)
	_barre_satisfaction = ProgressBar.new()
	_barre_satisfaction.show_percentage = false
	_barre_satisfaction.custom_minimum_size = Vector2(300, 14)
	_barre_satisfaction.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barre_satisfaction.add_theme_stylebox_override("background", StyleJeu.boite(Palette.FOND_SOMBRE, 7, 0))
	_style_satisfaction = StyleJeu.boite(Palette.ARGENT, 7, 0)
	_barre_satisfaction.add_theme_stylebox_override("fill", _style_satisfaction)
	vb.add_child(_barre_satisfaction)
	_lbl_reputation = StyleJeu.label("", 22, Palette.ACCENT)
	vb.add_child(_lbl_reputation)


func _sur_fournee() -> void:
	if DonneesQuartier.present("boulangerie", EtatJeu.ecole_actuelle):
		notifier(Textes.t("boulangerie.sort_du_four"), Palette.ACCENT)


## Effets en cours, en bas à gauche, avec leur compte à rebours.
func _construire_effets() -> void:
	_effets = VBoxContainer.new()
	_effets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_effets.add_theme_constant_override("separation", 8)
	_racine.add_child(_effets)
	var couleurs := {"dore": Palette.ACCENT, "folie": Palette.ACCENT, "rush": Palette.DANGER,
		"clope": Palette.ACCENT_2, "nausee": Color(0.6, 0.85, 0.2), "cafe": Palette.ARGENT,
		"flan": Color(1.0, 0.85, 0.45), "eclair": Color(0.85, 0.65, 0.4), "cookie": Palette.ACCENT, "menu": Color(1.0, 0.35, 0.3)}
	for cle: String in couleurs:
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", StyleJeu.boite(Color(Palette.FOND_SOMBRE, 0.88), 14, 8, couleurs[cle]))
		var vb := VBoxContainer.new()
		p.add_child(vb)
		var l := StyleJeu.label("", 34 if cle == "rush" or cle == "folie" else 24, couleurs[cle], true)
		vb.add_child(l)
		if cle == "rush":
			_barre_rush = ProgressBar.new()
			_barre_rush.show_percentage = false
			_barre_rush.custom_minimum_size = Vector2(320, 12)
			_barre_rush.max_value = 1.0
			_barre_rush.step = 0.001
			_barre_rush.add_theme_stylebox_override("background", StyleJeu.boite(Palette.FOND_SOMBRE, 6, 0))
			_barre_rush.add_theme_stylebox_override("fill", StyleJeu.boite(Palette.DANGER, 6, 0))
			vb.add_child(_barre_rush)
		_effets.add_child(p)
		_lbl_effets[cle] = l


func _actualiser_effets() -> void:
	var rush := EtatJeu.rush
	var pauses := EtatJeu.pauses
	var m := EtatJeu.ecole()
	var textes := {"dore": "", "folie": "", "rush": "", "clope": "", "nausee": "", "cafe": "", "flan": "", "eclair": "", "cookie": "", "menu": ""}
	if EtatJeu.fast_food.menu_s > 0.0:
		textes["menu"] = Textes.t("hud.menu", {"secondes": ceili(EtatJeu.fast_food.menu_s)})
	for cle: String in ["flan", "eclair", "cookie"]:
		var duree := float(EtatJeu.boulangerie.get(cle + "_s"))
		if duree > 0.0:
			textes[cle] = Textes.t("hud." + cle, {"secondes": ceili(duree)})
	if m.dore_restant > 0.0:
		textes["dore"] = Textes.t("hud.dore", {"secondes": ceili(m.dore_restant)})
	if rush.folie_s > 0.0:
		textes["folie"] = Textes.t("hud.folie", {"facteur": int(Equilibrage.DORE_FOLIE_FACTEUR), "secondes": ceili(rush.folie_s)})
	if rush.enchainees > 0:
		textes["rush"] = Textes.t("hud.rush", {"facteur": int(rush.multiplicateur_combo())}) if rush.palier() > 0 \
			else Textes.t("hud.rush_compte", {"nombre": rush.enchainees})
		_barre_rush.value = rush.reste_s / rush.fenetre_s()
	for cle: String in ["clope", "nausee", "cafe"]:
		var reste := float(pauses.get(cle + "_s"))
		if reste > 0.0:
			textes[cle] = Textes.t("hud." + cle, {"secondes": ceili(reste)})
	for cle: String in textes:
		var l: Label = _lbl_effets[cle]
		l.text = textes[cle]
		(l.get_parent().get_parent() as Control).visible = textes[cle] != ""
	_voile_nausee.color.a = 0.28 * pauses.intensite_nausee()
	_effets.reset_size()
	_effets.position = Vector2(28, _racine.size.y - _effets.size.y - 28)


func _construire_objectif() -> void:
	_objectif = PanelContainer.new()
	_objectif.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objectif.add_theme_stylebox_override("panel", StyleJeu.boite(Color(Palette.FOND_SOMBRE, 0.85), 18, 12, Palette.ACCENT))
	_racine.add_child(_objectif)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	_objectif.add_child(vb)
	var t := StyleJeu.label(Textes.t("hud.objectif").to_upper(), 20, Palette.ACCENT, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	_lbl_objectif = StyleJeu.label("", 28, Palette.TEXTE, true)
	_lbl_objectif.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_lbl_objectif)


func _construire_alertes() -> void:
	_alertes = VBoxContainer.new()
	_alertes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alertes.alignment = BoxContainer.ALIGNMENT_BEGIN
	_alertes.add_theme_constant_override("separation", 8)
	_racine.add_child(_alertes)
	for couleur: Color in [Palette.DANGER, Palette.DANGER, Palette.ACCENT, Palette.ELEVE, Palette.DANGER, Palette.ACCENT_2, Palette.ACCENT, Palette.TEXTE]:
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", StyleJeu.boite(Color(Palette.FOND_SOMBRE, 0.85), 14, 8, couleur))
		var l := StyleJeu.label("", 24, couleur, true)
		p.add_child(l)
		_alertes.add_child(p)
		_lbl_alertes.append(l)


func _construire_centre() -> void:
	_reticule = Reticule.new()
	_reticule.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(_reticule)

	_infobulle = PanelContainer.new()
	_infobulle.add_theme_stylebox_override("panel", StyleJeu.boite(Color(Palette.FOND_SOMBRE, 0.85), 14, 8))
	_infobulle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_infobulle.set_anchors_preset(Control.PRESET_CENTER)
	_racine.add_child(_infobulle)
	_lbl_infobulle = StyleJeu.label("", 28, Palette.TEXTE, true)
	_lbl_infobulle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_infobulle.add_child(_lbl_infobulle)
	_infobulle.visible = false


func _construire_notification() -> void:
	_notification = PanelContainer.new()
	_notification.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notification.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_racine.add_child(_notification)
	_lbl_notification = StyleJeu.label("", 24, Palette.TEXTE)
	_notification.add_child(_lbl_notification)
	_notification.modulate.a = 0.0


func _process(delta: float) -> void:
	# Compteur d'argent qui défile vers la vraie valeur.
	_argent_affiche = lerpf(_argent_affiche, EtatJeu.argent, 1.0 - exp(-8.0 * delta))
	if absf(_argent_affiche - EtatJeu.argent) < 0.5:
		_argent_affiche = EtatJeu.argent
	_lbl_argent.text = FormatNombres.argent(_argent_affiche)
	_lbl_revenu.text = Textes.t("hud.revenu", {"montant": FormatNombres.revenu(Economie.revenu_par_seconde())})
	if Parametres.afficher_ips:
		_lbl_revenu.text += " · %d IPS" % Engine.get_frames_per_second()
	_mettre_a_jour_cible()
	_actualiser_effets()
	_minuteur_infos -= delta
	if _minuteur_infos <= 0.0:
		_minuteur_infos = 0.2
		_actualiser_infos()
	var taille_ecran := _racine.size
	_notification.position = taille_ecran - _notification.size - Vector2(28, 28)
	_objectif.reset_size()
	_objectif.position = Vector2((taille_ecran.x - _objectif.size.x) * 0.5, 20)
	_alertes.reset_size()
	_alertes.position = Vector2(taille_ecran.x - _alertes.size.x - 28, 24)


func _aide_conduite(ecole: Node) -> String:
	if ecole == null or not (ecole.get("route") is RouteEcole) or not (ecole.get("route") as RouteEcole).conduit():
		return ""
	return Textes.t("hud.conduite", {"avancer": Parametres.nom_touche("avancer"), "reculer": Parametres.nom_touche("reculer"),
		"gauche": Parametres.nom_touche("gauche"), "droite": Parametres.nom_touche("droite"), "touche": Parametres.nom_touche("interagir"), "vue": Parametres.nom_touche("vue")})


## Infos de l'école : élèves, satisfaction, réputation, objectif, alertes.
func _actualiser_infos() -> void:
	var m := EtatJeu.ecole()
	_lbl_eleves.text = Textes.t("hud.eleves", {"inscrits": m.nb_eleves(), "places": m.places_totales()})
	_lbl_satisfaction.text = Textes.t("hud.satisfaction", {"valeur": roundi(m.satisfaction)})
	_barre_satisfaction.value = m.satisfaction
	var couleur := Palette.DANGER.lerp(Palette.ACCENT, clampf(m.satisfaction / 60.0, 0.0, 1.0))
	if m.satisfaction > 60.0:
		couleur = Palette.ACCENT.lerp(Palette.ARGENT, clampf((m.satisfaction - 60.0) / 30.0, 0.0, 1.0))
	_style_satisfaction.bg_color = couleur
	_lbl_reputation.text = Textes.t("hud.reputation", {"reputation": FormatNombres.compact(m.reputation), "diplomes": m.diplomes})
	# Objectif courant (petit « pop » quand il change)
	var objectif := Objectifs.texte(EtatJeu.statistiques)
	if objectif != _lbl_objectif.text:
		var premier := _lbl_objectif.text == ""
		_lbl_objectif.text = objectif
		if not premier:
			_pop(_objectif)
	# Alertes
	var porte := false
	var ecole := get_tree().get_first_node_in_group("ecole_active")
	if ecole != null and ecole.has_method("porte_carton"):
		porte = ecole.porte_carton()
	var textes := [
		Textes.t("hud.greve") if m.greve else "",
		Textes.t("hud.greve_eleves", {"seuil": int(Equilibrage.GREVE_ELEVES_FIN)}) if m.greve_eleves else "",
		Textes.t("hud.agent_dort") if m.agent_endormi else "",
		Textes.t("hud.file", {"nombre": m.file_prospects.size()}) if not m.file_prospects.is_empty() else "",
		Textes.t("hud.alertes_pannes", {"nombre": m.pannes.size()}) if not m.pannes.is_empty() else "",
		Textes.t("hud.alertes_dechets", {"nombre": m.dechets.size()}) if m.dechets.size() >= 3 else "",
		Textes.t("hud.porte_carton") if porte else "",
		_aide_conduite(ecole),
	]
	for i in _lbl_alertes.size():
		_lbl_alertes[i].text = textes[i]
		(_lbl_alertes[i].get_parent() as Control).visible = textes[i] != ""


func _sur_eleve_inscrit(_id: int, _poste: int) -> void:
	_actualiser_infos()
	_pop(_lbl_eleves)


func _sur_eleve_diplome(_id: int, _poste: int, _prime: float) -> void:
	_actualiser_infos()
	_pop(_lbl_reputation)


func _pop(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(1.15, 1.15), 0.07)
	tw.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _mettre_a_jour_cible() -> void:
	var cible: Interactif = joueur.cible if joueur != null else null
	_reticule.survol = cible != null
	# En voiture ou dans un mini-jeu, le point de visée du joueur n'a rien à dire.
	_reticule.visible = joueur != null and joueur.controles_actifs
	_reticule.progression = joueur.progression_maintien if joueur != null else -1.0
	if cible == null:
		_infobulle.visible = false
		_reticule.bloque = false
		return
	var raison := cible.raison_blocage()
	_reticule.bloque = raison != ""
	if raison != "" and raison != "-":
		_lbl_infobulle.text = raison
		_lbl_infobulle.add_theme_color_override("font_color", Palette.DANGER)
	else:
		_lbl_infobulle.text = Textes.t("hud.infobulle", {"touche": Parametres.nom_touche("interagir"), "action": cible.texte_action})
		_lbl_infobulle.add_theme_color_override("font_color", Palette.TEXTE)
	_infobulle.visible = true
	_infobulle.reset_size()
	_infobulle.position = _racine.size * 0.5 + Vector2(-_infobulle.size.x * 0.5, 52.0)


func _sur_argent_change(_argent: float, delta: float) -> void:
	# Petit « pop » du compteur pour les gains ponctuels (pas pour le revenu continu).
	if delta >= 1.0:
		_lbl_argent.pivot_offset = _lbl_argent.size * 0.5
		var tw := _lbl_argent.create_tween()
		tw.tween_property(_lbl_argent, "scale", Vector2(1.15, 1.15), 0.06)
		tw.tween_property(_lbl_argent, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _sur_interaction_refusee(_cible: Interactif, _raison: String) -> void:
	_reticule.secouer()


func _sur_sauvegarde(_emplacement: int, reussi: bool) -> void:
	if reussi:
		notifier(Textes.t("hud.sauvegarde"), Palette.ACCENT_2)
	else:
		notifier(Textes.t("hud.sauvegarde_echec"), Palette.DANGER)


## Petite notification en bas à droite, qui s'efface seule.
## Portes ouvertes, salon étudiant, inspecteur.
func _sur_evenement(type: String, details: Dictionary) -> void:
	var cle := "evenement.%s_%s" % [type, str(details.get("etat", ""))]
	var couleur := Palette.DANGER if str(details.get("etat", "")) == "amende" else Palette.ACCENT_2
	notifier(Textes.t(cle, {"prospects": int(details.get("prospects", 0)), "montant": FormatNombres.argent(float(details.get("montant", 0.0)))}), couleur)


func _sur_etage_perdu(etage: int, par: String) -> void:
	notifier(Textes.t("tour.perdu", {"nom": par, "etage": etage + 1}), Palette.DANGER)


func notifier(texte: String, couleur: Color = Palette.TEXTE) -> void:
	_lbl_notification.text = texte
	_lbl_notification.add_theme_color_override("font_color", couleur)
	_notification.reset_size()
	if _tween_notification != null and _tween_notification.is_valid():
		_tween_notification.kill()
	_tween_notification = _notification.create_tween()
	_tween_notification.tween_property(_notification, "modulate:a", 1.0, 0.2)
	_tween_notification.tween_interval(2.2)
	_tween_notification.tween_property(_notification, "modulate:a", 0.0, 0.5)
