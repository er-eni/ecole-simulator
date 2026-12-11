class_name FenetreCasino
extends MiniJeu
## Une table du casino : la fenêtre s'ouvre sur UN jeu (crash, mines, plinko, sous ou roulette), avec la caisse de
## l'école. Échap ou « Quitter la table » la ferme ; quitter en pleine partie fait perdre la mise (voir CasinoSite).

## Le jeu de la table.
var jeu: String = "roulette"
var site: CasinoSite


func construire() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree_exiting.connect(func() -> void: Input.mouse_mode = Parametres.mode_souris_jeu())
	panneau.custom_minimum_size = Vector2(1000, 0)
	var fenetre := PanelContainer.new()
	fenetre.add_theme_stylebox_override("panel", StyleJeu.boite(CasinoSite.FOND, 8, 14))
	contenu.add_child(fenetre)
	# Première visite : la fiche d'aide du casino, avant la table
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
			vb.queue_free()
			_ouvrir_table(fenetre))
		vb.add_child(compris)
		return
	EtatJeu.aides.marquer("casino")
	_ouvrir_table(fenetre)


func _ouvrir_table(fenetre: Control) -> void:
	site = CasinoSite.new()
	site.casino = EtatJeu.casino
	site.jeu_unique = jeu
	site.ferme.connect(annuler)
	fenetre.add_child(site)