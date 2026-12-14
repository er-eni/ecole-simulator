class_name TelephoneUI
extends CanvasLayer
## Le téléphone [A] : Messages (écrire à un joueur en ligne, il reçoit une notification) et Appels (blocus, tueur à gages, pizzas,
## faux contrôleur, paparazzi, dépanneur, et la brigade anti-émeute pour lever un blocus chez soi).
## Le jeu continue pendant que le téléphone est ouvert ; seuls les déplacements sont suspendus.

static var ouvert: bool = false

var joueur: Joueur
var contrats: ContratsRecus

var _racine: Control
var _telephone: PanelContainer
var _contenu: VBoxContainer
var _titre: Label
var _retour: Button
var _info: Label
var _vue: String = "accueil"
var _contact: String = ""
var _type_appel: String = ""
var _champ: LineEdit
var _pile_vues: Array[String] = []
var _sms_en_attente: Array[String] = []
var _sms_destinataires: Array[String] = []
var _contrats_en_attente: Array[String] = []


func _ready() -> void:
	layer = 31
	_construire()
	visible = false
	Compte.tel_reponse.connect(_sur_reponse)
	EtatJeu.telephone.change.connect(_rafraichir_si_ouvert)


func _exit_tree() -> void:
	if Compte.tel_reponse.is_connected(_sur_reponse):
		Compte.tel_reponse.disconnect(_sur_reponse)
	if ouvert:
		ouvert = false


func _construire() -> void:
	_racine = Control.new()
	_racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.theme = StyleJeu.theme
	add_child(_racine)
	var fond := ColorRect.new()
	fond.color = Color(0.03, 0.04, 0.08, 0.5)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(fond)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.add_child(centre)
	_telephone = PanelContainer.new()
	_telephone.custom_minimum_size = Vector2(470, 760)
	var coque := StyleJeu.boite(Color(0.05, 0.06, 0.1), 52, 20, Color(0.32, 0.36, 0.5))
	coque.border_width_left = 8
	coque.border_width_right = 8
	coque.border_width_top = 8
	coque.border_width_bottom = 8
	_telephone.add_theme_stylebox_override("panel", coque)
	centre.add_child(_telephone)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	_telephone.add_child(colonne)
	var barre := HBoxContainer.new()
	colonne.add_child(barre)
	_retour = Button.new()
	_retour.text = "‹"
	_retour.focus_mode = Control.FOCUS_NONE
	_retour.custom_minimum_size = Vector2(54, 44)
	_retour.pressed.connect(_revenir)
	barre.add_child(_retour)
	_titre = StyleJeu.label("", 30, Palette.ACCENT, true)
	_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	barre.add_child(_titre)
	barre.add_child(StyleJeu.label(Textes.t("tel.fermer", {"touche": Parametres.nom_touche("telephone")}), 18, Palette.TEXTE_DOUX))
	var defilement := ScrollContainer.new()
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defilement.custom_minimum_size = Vector2(400, 0)
	colonne.add_child(defilement)
	_contenu = VBoxContainer.new()
	_contenu.add_theme_constant_override("separation", 10)
	_contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defilement.add_child(_contenu)
	_info = StyleJeu.label(" ", 22, Palette.ACCENT_2, true)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(_info)


# ----- Ouverture -----

func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		# Comme la tablette : Échap revient en arrière ; dans un navigateur il ne ferme pas (la vue serait perdue).
		if _vue != "accueil":
			_revenir()
		elif OS.has_feature("web"):
			_info.text = Textes.t("tablette.fermer_avec", {"touche": Parametres.nom_touche("telephone")})
		else:
			fermer()


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or Aeronef.actif != null or not event.is_action_pressed("telephone"):   # aux commandes, la touche est un palonnier
		return
	get_viewport().set_input_as_handled()
	if visible:
		fermer()
	elif (joueur == null or joueur.controles_actifs) and not Tablette.ouverte and Voiture.en_cours() == null and Aeronef.actif == null:
		ouvrir()


## « vue » : écran d'arrivée (l'outil de capture s'en sert : "messages", "appels", "conversation", "cible").
func ouvrir(vue: String = "accueil", contact: String = "", type: String = "") -> void:
	visible = true
	ouvert = true
	_info.text = " "
	_pile_vues.clear()
	_contact = contact
	_type_appel = type
	if vue != "accueil":
		_pile_vues.append("accueil")
	_aller(vue)
	if joueur != null:
		joueur.controles_actifs = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_telephone.pivot_offset = _telephone.size * 0.5
	_telephone.scale = Vector2(0.85, 0.85)
	_telephone.create_tween().tween_property(_telephone, "scale", Vector2.ONE, 0.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func fermer() -> void:
	visible = false
	ouvert = false
	if joueur != null:
		joueur.controles_actifs = true
	Input.mouse_mode = Parametres.mode_souris_jeu()


func _rafraichir_si_ouvert() -> void:
	if visible and _vue == "messages":
		_dessiner()


# ----- Navigation -----

func _aller(vue: String, empiler: bool = false) -> void:
	if empiler:
		_pile_vues.append(_vue)
	_vue = vue
	_dessiner()


func _revenir() -> void:
	if _pile_vues.is_empty():
		_vue = "accueil"
	else:
		_vue = _pile_vues.pop_back()
	_dessiner()


func _vider() -> void:
	for n in _contenu.get_children():
		n.queue_free()
	_champ = null


func _dessiner() -> void:
	_vider()
	_retour.visible = _vue != "accueil"
	match _vue:
		"accueil":
			_titre.text = Textes.t("tel.titre")
			_dessiner_accueil()
		"messages":
			_titre.text = Textes.t("tel.messages")
			EtatJeu.telephone.marquer_lus()
			_dessiner_messages()
		"nouveau":
			_titre.text = Textes.t("tel.nouveau")
			_dessiner_joueurs(func(nom: String) -> void:
				_contact = nom
				_aller("conversation", true))
		"conversation":
			_titre.text = _contact
			_dessiner_conversation()
		"appels":
			_titre.text = Textes.t("tel.appels")
			_dessiner_appels()
		"cible":
			_titre.text = Textes.t("contrat.%s.titre" % _type_appel)
			_dessiner_cible()


func _bouton(texte: String, action: Callable, actif: bool = true, taille: int = 26) -> Button:
	var b := Button.new()
	b.text = texte
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 62)
	b.disabled = not actif
	b.add_theme_font_size_override("font_size", taille)
	b.pressed.connect(action)
	_contenu.add_child(b)
	return b


func _dessiner_accueil() -> void:
	var heure := Time.get_time_dict_from_system()
	_contenu.add_child(StyleJeu.label("%02d:%02d" % [heure["hour"], heure["minute"]], 64, Palette.TEXTE, true))
	var non_lus := EtatJeu.telephone.non_lus
	_bouton(Textes.t("tel.messages") + ("  (%d)" % non_lus if non_lus > 0 else ""), func() -> void: _aller("messages", true))
	_bouton(Textes.t("tel.appels"), func() -> void: _aller("appels", true))
	if not Compte.en_ligne_actif():
		var l := StyleJeu.label(Textes.t("tel.hors_ligne"), 22, Palette.TEXTE_DOUX)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_contenu.add_child(l)


# ----- Messages -----

func _joueurs_en_ligne() -> Array[String]:
	var noms: Array[String] = []
	for e: Dictionary in Compte.parcelles:
		var nom := str(e.get("nom", ""))
		if nom != "" and nom != Compte.nom and bool(e.get("en_ligne", false)) and not noms.has(nom):
			noms.append(nom)
	noms.sort()
	return noms


func _dessiner_joueurs(choix: Callable) -> void:
	if not Compte.en_ligne_actif():
		_contenu.add_child(StyleJeu.label(Textes.t("tel.hors_ligne"), 22, Palette.TEXTE_DOUX))
		return
	var noms := _joueurs_en_ligne()
	if noms.is_empty():
		_contenu.add_child(StyleJeu.label(Textes.t("tel.personne"), 24, Palette.TEXTE_DOUX))
	for nom in noms:
		_bouton(nom, choix.bind(nom))


func _dessiner_messages() -> void:
	_bouton(Textes.t("tel.nouveau"), func() -> void: _aller("nouveau", true), Compte.en_ligne_actif())
	var noms := EtatJeu.telephone.interlocuteurs()
	if noms.is_empty():
		_contenu.add_child(StyleJeu.label(Textes.t("tel.aucun_message"), 22, Palette.TEXTE_DOUX))
	for nom in noms:
		var conv := EtatJeu.telephone.conversation(nom)
		var dernier := str(conv[conv.size() - 1]["texte"]).left(26)
		_bouton("%s  —  %s" % [nom, dernier], func() -> void:
			_contact = nom
			_aller("conversation", true), true, 22)


func _dessiner_conversation() -> void:
	for m in EtatJeu.telephone.conversation(_contact):
		var moi := bool(m["moi"])
		var ligne := HBoxContainer.new()
		ligne.alignment = BoxContainer.ALIGNMENT_END if moi else BoxContainer.ALIGNMENT_BEGIN
		var bulle := PanelContainer.new()
		bulle.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.ACCENT_2.darkened(0.55) if moi else Palette.PANNEAU_CLAIR, 18, 10))
		var t := StyleJeu.label(str(m["texte"]), 22, Palette.TEXTE)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 250
		bulle.add_child(t)
		ligne.add_child(bulle)
		_contenu.add_child(ligne)
	_champ = LineEdit.new()
	_champ.max_length = TelephoneJeu.SMS_MAX
	_champ.placeholder_text = Textes.t("tel.ecrire")
	_champ.custom_minimum_size = Vector2(0, 52)
	_champ.add_theme_font_size_override("font_size", 22)
	_champ.text_submitted.connect(func(_t: String) -> void: _envoyer_sms())
	_contenu.add_child(_champ)
	_bouton(Textes.t("tel.envoyer"), _envoyer_sms, Compte.en_ligne_actif())
	_champ.grab_focus.call_deferred()


func _envoyer_sms() -> void:
	if _champ == null:
		return
	var texte := TelephoneJeu.nettoyer(_champ.text)
	if texte == "":
		return
	if not Compte.envoyer_sms(_contact, texte):
		_info.text = Textes.t("tel.hors_ligne")
		return
	_sms_en_attente.append(texte)
	_sms_destinataires.append(_contact)
	_champ.text = ""
	_info.text = " "


# ----- Appels -----

func _dessiner_appels() -> void:
	var en_ligne := Compte.en_ligne_actif()
	for type in Equilibrage.TELEPHONE_ORDRE:
		var libelle := "%s — %s" % [Textes.t("contrat.%s.titre" % type), Textes.t("tel.prix", {"prix": FormatNombres.argent(TelephoneJeu.prix(type))})]
		_bouton(libelle, func() -> void:
			_type_appel = type
			_aller("cible", true), en_ligne, 22)
	_contenu.add_child(HSeparator.new())
	var blocus := contrats != null and contrats.blocus_actif()
	var texte := Textes.t("tel.brigade", {"prix": FormatNombres.argent(Equilibrage.BRIGADE_PRIX)}) if blocus else Textes.t("tel.brigade_inutile")
	_bouton(texte, _appeler_brigade, blocus and not contrats.brigade_appelee(), 22)


func _dessiner_cible() -> void:
	var l := StyleJeu.label(Textes.t("contrat.%s.aide" % _type_appel), 20, Palette.TEXTE_DOUX)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contenu.add_child(l)
	_dessiner_joueurs(func(nom: String) -> void: _commander(_type_appel, nom))


func _commander(type: String, nom: String) -> void:
	var refus := EtatJeu.telephone.refus(type)
	if refus != "":
		_info.text = Textes.t("tel.pas_assez")
		return
	if not EtatJeu.telephone.payer(type):
		return
	if not Compte.envoyer_contrat(nom, type):
		EtatJeu.telephone.rembourser(type)
		_info.text = Textes.t("tel.hors_ligne")
		return
	_contrats_en_attente.append(type)
	_info.text = Textes.t("tel.contrat_envoye", {"nom": nom})
	_revenir()
	_info.text = Textes.t("tel.contrat_envoye", {"nom": nom})


func _appeler_brigade() -> void:
	if contrats == null or not contrats.blocus_actif() or contrats.brigade_appelee():
		return
	if EtatJeu.telephone.refus_brigade() != "":
		_info.text = Textes.t("tel.pas_assez")
		return
	if not EtatJeu.telephone.payer_brigade():
		return
	contrats.appeler_brigade()
	_info.text = Textes.t("tel.brigade_en_route")
	_dessiner()


# ----- Réponses du serveur -----

func _sur_reponse(ok: bool, genre: String, type: String, raison: String, a: String) -> void:
	if genre == "sms":
		var texte: String = _sms_en_attente.pop_front() if not _sms_en_attente.is_empty() else ""
		var dest: String = _sms_destinataires.pop_front() if not _sms_destinataires.is_empty() else a
		if ok and texte != "":
			EtatJeu.telephone.noter_envoi(dest, texte)
		elif not ok:
			_dire("tel.refus_sms.%s" % raison, "tel.refus_sms.autre")
		return
	var index := _contrats_en_attente.find(type)
	if index >= 0:
		_contrats_en_attente.remove_at(index)
	if ok:
		return
	# Refusé par le serveur : on rend l'argent.
	EtatJeu.telephone.rembourser(type)
	_dire("tel.refus_contrat.%s" % raison, "tel.refus_contrat.autre")


func _dire(cle: String, secours: String) -> void:
	var texte := Textes.t(cle) if Textes.TEXTES.has(cle) else Textes.t(secours)
	if visible:
		_info.text = texte
	else:
		Bandeau.afficher(self, Textes.t("tel.titre"), texte, Palette.DANGER)
