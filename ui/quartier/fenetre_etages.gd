class_name FenetreEtages
extends MiniJeu
## Les appartements de la tour : les dix étages, leur propriétaire, et un bouton pour acheter, racheter ou monter. Le
## serveur décide (Compte.acheter_etage) : le jeu ne débite que quand il confirme.

## Pour monter chez soi (null : fenêtre ouverte sans tour, dans les tests).
var tour: TourHotel

var _caisse: Label
var _message: Label
var _noms: Array[Label] = []
var _boutons: Array[Button] = []
var _attente_s: float = 0.0
var _depuis: float = 0.0


func construire() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree_exiting.connect(func() -> void: Input.mouse_mode = Parametres.mode_souris_jeu())
	panneau.custom_minimum_size = Vector2(1000, 0)
	contenu.add_theme_constant_override("separation", 6)
	titre(Textes.t("tour.titre"))
	_caisse = ligne("", 24, Palette.ARGENT)
	_noms.resize(ReglesTour.ETAGES)
	_boutons.resize(ReglesTour.ETAGES)
	for i in ReglesTour.ETAGES:
		var e := ReglesTour.ETAGES - 1 - i   # le dernier étage en haut
		var rang := HBoxContainer.new()
		rang.add_theme_constant_override("separation", 18)
		contenu.add_child(rang)
		var numero := StyleJeu.label(Textes.t("tour.etage", {"etage": e + 1}), 22, Palette.ACCENT_2, true)
		numero.custom_minimum_size = Vector2(130, 0)
		rang.add_child(numero)
		var occupant := StyleJeu.label("", 22, Palette.TEXTE)
		occupant.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rang.add_child(occupant)
		_noms[e] = occupant
		var bouton := Button.new()
		bouton.custom_minimum_size = Vector2(330, 40)
		bouton.add_theme_font_size_override("font_size", 20)
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.pressed.connect(_choisir.bind(e))
		rang.add_child(bouton)
		_boutons[e] = bouton
	ligne(Textes.t("tour.regle", {"max": Equilibrage.TOUR_ETAGES_MAX}), 18, Palette.TEXTE_DOUX)
	_message = ligne(" ", 22, Palette.ACCENT_2)
	var fermer := Button.new()
	fermer.text = Textes.t("tour.fermer")
	fermer.focus_mode = Control.FOCUS_NONE
	fermer.add_theme_font_size_override("font_size", 20)
	fermer.pressed.connect(annuler)
	contenu.add_child(fermer)
	Compte.etages_changes.connect(_actualiser)
	Compte.etage_message.connect(_sur_reponse)
	_actualiser()


func _process(delta: float) -> void:
	_depuis += delta
	_attente_s = maxf(_attente_s - delta, 0.0)
	if _depuis >= 0.5:
		_depuis = 0.0
		_actualiser()


func _actualiser() -> void:
	_caisse.text = Textes.t("tour.caisse", {"montant": FormatNombres.argent(EtatJeu.argent)})
	for e in ReglesTour.ETAGES:
		var occupant := ReglesTour.entree(Compte.etages, e)
		var paye := float(occupant.get("paye", 0.0))
		var a_moi := not occupant.is_empty() and str(occupant["nom"]) == Compte.nom
		var prix := ReglesTour.prix_achat(paye)
		var bouton := _boutons[e]
		if occupant.is_empty():
			_noms[e].text = Textes.t("tour.libre")
			_noms[e].add_theme_color_override("font_color", Palette.TEXTE_DOUX)
		elif a_moi:
			_noms[e].text = Textes.t("tour.a_moi", {"prix": FormatNombres.argent(paye)})
			_noms[e].add_theme_color_override("font_color", Palette.ARGENT)
		else:
			_noms[e].text = Textes.t("tour.a_lui", {"nom": str(occupant["nom"]), "prix": FormatNombres.argent(paye)})
			_noms[e].add_theme_color_override("font_color", Palette.TEXTE)
		if a_moi:
			bouton.text = Textes.t("tour.monter")
			bouton.disabled = tour == null or tour.a_terre()
		else:
			bouton.text = Textes.t("tour.acheter" if occupant.is_empty() else "tour.racheter", {"prix": FormatNombres.argent(prix)})
			var plein := Compte.mes_etages().size() >= Equilibrage.TOUR_ETAGES_MAX
			if plein:
				bouton.text = Textes.t("tour.plein", {"max": Equilibrage.TOUR_ETAGES_MAX})
			bouton.disabled = plein or EtatJeu.argent < prix or _attente_s > 0.0


func _choisir(e: int) -> void:
	if e in Compte.mes_etages():
		if tour != null and not tour.a_terre():
			tour.monter(joueur, e)
			annuler()
		return
	if _attente_s > 0.0:
		return
	_attente_s = 1.5
	_message.text = Textes.t("tour.attente")
	var refus := Compte.acheter_etage(e)
	if refus != "":
		_attente_s = 0.0
		_message.text = Textes.t(refus, {"montant": FormatNombres.argent(ReglesTour.prix_achat(float(ReglesTour.entree(Compte.etages, e).get("paye", 0.0))) - EtatJeu.argent)})
		secouer()
	_actualiser()


func _sur_reponse(message: Dictionary) -> void:
	_attente_s = 0.0
	if str(message["t"]) == "etage_ok":
		_message.text = Textes.t("tour.achete", {"etage": int(message["e"]) + 1})
	else:
		_message.text = Protocole.texte_erreur(str(message["code"]))
		secouer()
	_actualiser()