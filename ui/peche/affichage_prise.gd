class_name AffichagePrise
extends CanvasLayer
## Ce qu'on vient d'attraper : dessin, nom, rareté, poids. S'efface tout seul.

const DUREE_S := 5.0

var prise: Dictionary


func _init(p_prise: Dictionary) -> void:
	prise = p_prise


func _ready() -> void:
	add_to_group("affichage_prise")
	layer = 20
	var donnees: Dictionary = DonneesPoissons.POISSONS[prise["id"]]
	var rarete := str(donnees["rarete"])
	var couleur: Color = DonneesPoissons.COULEURS_RARETE[rarete]
	var zone := CenterContainer.new()
	zone.set_anchors_preset(Control.PRESET_FULL_RECT)
	zone.theme = StyleJeu.theme
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(zone)
	var panneau := PanelContainer.new()
	panneau.add_theme_stylebox_override("panel", StyleJeu.boite(Palette.PANNEAU, 20, 24, couleur))
	panneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.add_child(panneau)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 6)
	panneau.add_child(boite)
	var lignes: Array = [[Textes.t("peche.rarete." + rarete).to_upper(), 30, couleur]]
	if bool(prise["nouveau"]):
		lignes.append([Textes.t("peche.nouveau"), 24, Palette.ARGENT])
	for l: Array in lignes:
		_ligne(boite, l)
	boite.add_child(DessinPoisson.new(str(prise["id"]), Vector2(320, 170)))
	_ligne(boite, [Textes.t("peche.prise", {"nom": Textes.t("poisson." + str(prise["id"])),
		"kg": CarnetPeche.poids(float(prise["kg"]))}), 36, Palette.TEXTE])
	# La petite phrase du pêcheur, comme dans un jeu de vie tranquille.
	var blague := StyleJeu.label(Textes.t("peche.blague." + str(prise["id"])), 24, Palette.TEXTE_DOUX, false)
	blague.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blague.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blague.custom_minimum_size = Vector2(380, 0)
	boite.add_child(blague)
	panneau.pivot_offset = Vector2(190, 150)
	panneau.scale = Vector2(0.5, 0.5)
	var tw := panneau.create_tween()
	tw.tween_property(panneau, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(DUREE_S)
	tw.tween_property(panneau, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)


func _ligne(boite: VBoxContainer, l: Array) -> void:
	var texte := StyleJeu.label(str(l[0]), int(l[1]), l[2], true)
	texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boite.add_child(texte)