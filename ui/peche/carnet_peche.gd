class_name CarnetPeche
extends FenetrePause
## Le carnet de pêche : les quinze poissons (en ombre tant qu'on ne les a pas attrapés) et les chances de sa canne.

const COLONNES := 5


## « 1,0 », « 4,8 », « 17 » : un pourcentage lisible à partir d'une chance entre 0 et 1.
static func pourcent(chance: float) -> String:
	var v := chance * 100.0
	return ("%.1f" % v).replace(".", ",") if v < 10.0 else str(roundi(v))


static func poids(kg: float) -> String:
	return ("%.2f" % kg if kg < 1.0 else "%.1f" % kg).replace(".", ",")


func construire() -> void:
	var peche := EtatJeu.peche
	texte(Textes.t("peche.titre_carnet"), 44, Palette.ACCENT, true)
	texte(Textes.t("peche.especes", {"trouves": peche.especes_trouvees(), "total": DonneesPoissons.POISSONS.size()}), 26)
	if peche.possede_canne():
		var n := peche.niveau()
		texte(Textes.t("peche.chances", {"c": pourcent(Peche.chance("commun", n)), "p": pourcent(Peche.chance("peu_commun", n)),
			"r": pourcent(Peche.chance("rare", n)), "l": pourcent(Peche.chance("legendaire", n))}), 22, Palette.TEXTE_DOUX)
	else:
		texte(Textes.t("peche.sans_canne"), 22, Palette.TEXTE_DOUX)
	var grille := GridContainer.new()
	grille.columns = COLONNES
	grille.add_theme_constant_override("h_separation", 10)
	grille.add_theme_constant_override("v_separation", 10)
	contenu.add_child(grille)
	for id: String in DonneesPoissons.ids():
		grille.add_child(_case(id))
	var fermeture := Button.new()
	fermeture.text = Textes.t("peche.fermer")
	fermeture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fermeture.custom_minimum_size = Vector2(260, 52)
	fermeture.pressed.connect(fermer)
	contenu.add_child(fermeture)


func _case(id: String) -> Control:
	var connu := EtatJeu.peche.prises.has(id)
	var rarete := str(DonneesPoissons.POISSONS[id]["rarete"])
	var couleur: Color = DonneesPoissons.COULEURS_RARETE[rarete]
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.FOND_SOMBRE, 12, 8, couleur))
	cadre.custom_minimum_size = Vector2(186, 0)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 0)
	cadre.add_child(boite)
	boite.add_child(DessinPoisson.new(id, Vector2(170, 70), connu))
	var lignes: Array = [[Textes.t("poisson." + id) if connu else Textes.t("peche.inconnu"), 20, Palette.TEXTE],
		[Textes.t("peche.rarete." + rarete), 16, couleur]]
	if connu:
		var prise: Dictionary = EtatJeu.peche.prises[id]
		lignes.append([Textes.t("peche.ligne", {"n": int(prise["n"]), "kg": poids(float(prise["kg"]))}), 15, Palette.TEXTE_DOUX])
	else:
		lignes.append([" ", 15, Palette.TEXTE_DOUX])
	for l: Array in lignes:
		var t := StyleJeu.label(str(l[0]), int(l[1]), l[2])
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boite.add_child(t)
	return cadre


func entree(event: InputEvent) -> void:
	if event.is_action_pressed("interagir") and not event.is_echo():
		get_viewport().set_input_as_handled()
		fermer()