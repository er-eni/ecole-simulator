class_name OrdinateurBureau
extends MiniJeu
## Faux bureau Windows de l'ordinateur du directeur : l'icône LinkedIn ouvre la messagerie, un vrai chat partagé
## avec les autres directeurs en ligne ; chaque message publié attire des prospects.

const BLEU_BUREAU := Color(0.0, 0.47, 0.7)
const BLEU_LINKEDIN := Color(0.04, 0.4, 0.76)
const GRIS := Color(0.92, 0.93, 0.95)
const ENCRE := Color(0.1, 0.1, 0.14)

var modele: ModeleEcole
var champ: LineEdit
var bouton_publier: Button
var site: CasinoSite

var _zone: Control
var _defilement: ScrollContainer
var _liste: VBoxContainer
var _publie_texte: String = ""
var _message: Label


func construire() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree_exiting.connect(func() -> void: Input.mouse_mode = Parametres.mode_souris_jeu())
	panneau.custom_minimum_size = Vector2(1100, 0)
	var ecran := PanelContainer.new()
	ecran.custom_minimum_size = Vector2(1040, 560)
	ecran.add_theme_stylebox_override("panel", StyleJeu.boite(BLEU_BUREAU, 6, 16))
	contenu.add_child(ecran)
	_zone = VBoxContainer.new()
	ecran.add_child(_zone)
	# Barre des tâches
	var barre := PanelContainer.new()
	barre.add_theme_stylebox_override("panel", StyleJeu.boite(Color(0.1, 0.11, 0.15), 4, 8))
	contenu.add_child(barre)
	var hb := HBoxContainer.new()
	barre.add_child(hb)
	var demarrer := StyleJeu.label(Textes.t("pc.demarrer"), 24, Color.WHITE, true)
	demarrer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(demarrer)
	hb.add_child(StyleJeu.label(Textes.t("pc.fermer"), 22, Palette.TEXTE_DOUX))
	afficher_bureau()


func _vider() -> void:
	for enfant in _zone.get_children():
		_zone.remove_child(enfant)
		enfant.queue_free()


func afficher_bureau() -> void:
	_vider()
	var grille := GridContainer.new()
	grille.columns = 5
	grille.add_theme_constant_override("h_separation", 30)
	_zone.add_child(grille)
	_icone(grille, "in", Textes.t("pc.icone_linkedin"), BLEU_LINKEDIN, afficher_linkedin)
	_icone(grille, "×", Textes.t("pc.icone_corbeille"), Color(0.45, 0.47, 0.52), _dire.bind("pc.corbeille"))
	_icone(grille, "?", Textes.t("pc.icone_demineur"), Color(0.75, 0.25, 0.25), _dire.bind("pc.demineur"))
	_icone(grille, "W", Textes.t("pc.icone_cv"), Color(0.15, 0.3, 0.6), _dire.bind("pc.cv"))
	_icone(grille, "€", Textes.t("pc.icone_casino"), Color(0.45, 0.2, 0.6), afficher_casino)
	_message = StyleJeu.label("", 26, Color.WHITE)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_zone.add_child(_message)


func _dire(cle: String) -> void:
	_message.text = Textes.t(cle)


func _icone(parent: Control, symbole: String, nom: String, couleur: Color, action: Callable) -> void:
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(180, 0)
	parent.add_child(vb)
	var b := Button.new()
	b.text = symbole
	b.custom_minimum_size = Vector2(110, 110)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_override("font", StyleJeu.police_noire)
	b.add_theme_font_size_override("font_size", 56)
	b.add_theme_color_override("font_color", Color.WHITE)
	for etat: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(etat, StyleJeu.boite(couleur.lightened(0.2) if etat == "hover" else couleur, 14, 4))
	b.pressed.connect(action)
	vb.add_child(b)
	var l := StyleJeu.label(nom, 22, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(l)


## L'icône un peu louche : le casino. Sa fiche s'affiche dans la fenêtre à la première visite.
func afficher_casino() -> void:
	_vider()
	var fenetre := PanelContainer.new()
	fenetre.add_theme_stylebox_override("panel", StyleJeu.boite(CasinoSite.FOND, 8, 14))
	fenetre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_zone.add_child(fenetre)
	if EtatJeu.aides.actives and not EtatJeu.aides.vues.has("casino"):
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 20)
		fenetre.add_child(vb)
		for l: Array in [["fiche.nouveau", 28, Palette.ACCENT_2], ["fiche.casino.titre", 44, Palette.ACCENT],
				["fiche.casino.texte", 26, Color.WHITE]]:
			var lbl := StyleJeu.label(Textes.t(l[0]), l[1], l[2], true)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(lbl)
		var compris := Button.new()
		compris.text = Textes.t("fiche.compris")
		compris.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		compris.pressed.connect(func() -> void:
			EtatJeu.aides.marquer("casino")
			afficher_casino())
		vb.add_child(compris)
		return
	EtatJeu.aides.marquer("casino")
	site = CasinoSite.new()
	site.casino = EtatJeu.casino
	fenetre.add_child(site)
	var quitter := Button.new()
	quitter.text = Textes.t("pc.retour")
	quitter.pressed.connect(afficher_bureau)
	_zone.add_child(quitter)


## La messagerie LinkedIn : le fil des messages de tous les directeurs (les anciens en haut, les nouveaux en bas),
## une barre en bas pour écrire. Chaque message publié amène des prospects, avec le même temps de recharge qu'avant.
func afficher_linkedin() -> void:
	_vider()
	_publie_texte = ""
	var fenetre := PanelContainer.new()
	fenetre.add_theme_stylebox_override("panel", StyleJeu.boite(GRIS, 8, 20))
	_zone.add_child(fenetre)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	fenetre.add_child(vb)
	vb.add_child(StyleJeu.label(Textes.t("pc.linkedin_titre"), 34, BLEU_LINKEDIN, true))
	vb.add_child(StyleJeu.label(Textes.t("pc.linkedin_auteur"), 22, ENCRE))
	_defilement = ScrollContainer.new()
	_defilement.custom_minimum_size = Vector2(0, 290)
	_defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_defilement.add_theme_stylebox_override("panel", StyleJeu.boite(Color(0.86, 0.88, 0.92), 6, 8))
	vb.add_child(_defilement)
	_liste = VBoxContainer.new()
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 8)
	_defilement.add_child(_liste)
	_remplir_fil()
	if not Compte.linkedin_message.is_connected(_sur_message_fil):
		Compte.linkedin_message.connect(_sur_message_fil)
	# La barre du bas : le champ d'écriture, Publier, Retour
	var barre := HBoxContainer.new()
	barre.add_theme_constant_override("separation", 12)
	vb.add_child(barre)
	var retour := Button.new()
	retour.text = Textes.t("pc.retour")
	retour.pressed.connect(afficher_bureau)
	barre.add_child(retour)
	champ = LineEdit.new()
	champ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	champ.custom_minimum_size = Vector2(0, 56)
	champ.max_length = DonneesReseau.LINKEDIN_TEXTE_MAX
	champ.placeholder_text = Textes.t("pc.linkedin_invite")
	champ.add_theme_font_size_override("font_size", 26)
	champ.add_theme_color_override("font_color", ENCRE)
	champ.add_theme_color_override("caret_color", ENCRE)
	champ.add_theme_color_override("font_placeholder_color", Color(0.45, 0.46, 0.5))
	for etat: String in ["normal", "focus", "read_only"]:
		champ.add_theme_stylebox_override(etat, StyleJeu.boite(Color.WHITE, 6, 10, BLEU_LINKEDIN))
	barre.add_child(champ)
	bouton_publier = Button.new()
	bouton_publier.text = Textes.t("pc.publier")
	bouton_publier.pressed.connect(publier)
	barre.add_child(bouton_publier)
	_message = StyleJeu.label("", 24, ENCRE)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_message)
	champ.text_changed.connect(func(_t: String) -> void: _actualiser_publier())
	champ.text_submitted.connect(func(_t: String) -> void: publier())
	_actualiser_publier()
	champ.grab_focus()


func _process(_delta: float) -> void:
	# Le temps de recharge s'écoule pendant que la messagerie est ouverte.
	if bouton_publier != null and is_instance_valid(bouton_publier) and bouton_publier.is_inside_tree() and not _fini:
		_actualiser_publier()


func _remplir_fil() -> void:
	for enfant in _liste.get_children():
		_liste.remove_child(enfant)
		enfant.queue_free()
	if Compte.linkedin_fil.is_empty():
		var vide := StyleJeu.label(Textes.t("pc.linkedin_vide"), 24, Color(0.4, 0.42, 0.47))
		vide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_liste.add_child(vide)
	for m: Dictionary in Compte.linkedin_fil:
		_ajouter_bulle(m)
	_descendre_fil()


func _sur_message_fil(message: Dictionary) -> void:
	if _liste == null or not is_instance_valid(_liste) or not _liste.is_inside_tree():
		return
	if Compte.linkedin_fil.size() == 1:
		_remplir_fil()
		return
	_ajouter_bulle(message)
	# Au-delà de la limite, les plus anciens disparaissent (comme dans l'historique).
	while _liste.get_child_count() > DonneesReseau.LINKEDIN_HISTORIQUE_MAX:
		var ancien := _liste.get_child(0)
		_liste.remove_child(ancien)
		ancien.queue_free()
	_descendre_fil()


func _ajouter_bulle(m: Dictionary) -> void:
	var moi := str(m["nom"]) == Compte.nom and Compte.nom != "" or (not Compte.en_ligne_actif() and str(m["nom"]) == Textes.t("pc.linkedin_moi"))
	var bulle := PanelContainer.new()
	bulle.add_theme_stylebox_override("panel", StyleJeu.boite(Color(0.8, 0.9, 1.0) if moi else Color.WHITE, 10, 10))
	bulle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_child(bulle)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 2)
	bulle.add_child(colonne)
	var auteur := Textes.t("pc.linkedin_toi", {"nom": m["nom"]}) if moi else str(m["nom"])
	colonne.add_child(StyleJeu.label("%s · %s" % [auteur, _heure(float(m["ts"]))], 20, BLEU_LINKEDIN, true))
	var texte := StyleJeu.label(str(m["texte"]), 26, ENCRE)
	texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(texte)


## « 14:05 » à l'heure du joueur (ts en millisecondes Unix).
func _heure(ts_ms: float) -> String:
	var decalage_s := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(int(ts_ms / 1000.0) + decalage_s)
	return "%02d:%02d" % [int(d["hour"]), int(d["minute"])]


## Fait défiler le fil jusqu'au message le plus récent (une fois la mise en page faite).
func _descendre_fil() -> void:
	await get_tree().process_frame
	if _defilement != null and is_instance_valid(_defilement):
		_defilement.scroll_vertical = int(_defilement.get_v_scroll_bar().max_value)


func _actualiser_publier() -> void:
	var attente := modele.recharge_linkedin
	bouton_publier.disabled = champ.text.strip_edges() == "" or attente > 0.0
	var lignes: Array[String] = []
	if _publie_texte != "":
		lignes.append(_publie_texte)
	if attente > 0.0:
		lignes.append(Textes.t("pc.attente", {"secondes": ceili(attente)}))
	_message.text = "\n".join(lignes)


## Publie le message dans le fil et attire des prospects (une fois toutes les 150 s environ).
func publier() -> void:
	if champ == null or champ.text.strip_edges() == "" or modele.recharge_linkedin > 0.0:
		return
	var n := modele.publier_post()
	if n <= 0:
		_message.text = Textes.t("pc.file_pleine")
		return
	Compte.envoyer_linkedin(champ.text)
	EtatJeu.rush.action()
	champ.text = ""
	_publie_texte = Textes.t("pc.publie", {"n": n, "likes": randi_range(12, 480),
		"commentaire": Textes.t("pc.commentaire_%d" % randi_range(1, 4))})
	_actualiser_publier()