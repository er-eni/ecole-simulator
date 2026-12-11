class_name FenetreMontee
extends FenetrePause
## Proposition de la conseillère du réseau : passer à l'école du niveau suivant, contre de l'argent.

## Le joueur a payé : id de la nouvelle école (EtatJeu a déjà changé d'école ; recharger la scène).
signal acceptee(ville: String)

var offre: Dictionary = {}


func construire() -> void:
	var nom_ville := str(DonneesEcoles.ECOLES[str(offre["ville"])]["nom"])
	var prix := float(offre["prix"])
	texte(Textes.t("montee.titre"), 46, Palette.ACCENT, true)
	var corps := texte(Textes.t("montee.texte", {"ville": nom_ville, "prix": FormatNombres.argent(prix)}), 28)
	corps.custom_minimum_size = Vector2(900, 0)
	corps.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var accepter := Button.new()
	accepter.text = Textes.t("montee.accepter", {"ville": nom_ville, "prix": FormatNombres.argent(prix)})
	accepter.custom_minimum_size = Vector2(560, 70)
	accepter.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var manque := prix - EtatJeu.argent
	if manque > 0.0:
		accepter.disabled = true
		texte(Textes.t("bloque.argent", {"montant": FormatNombres.argent(manque)}), 24, Palette.DANGER)
	accepter.pressed.connect(_accepter)
	contenu.add_child(accepter)
	var refuser := Button.new()
	refuser.text = Textes.t("montee.refuser")
	refuser.flat = true
	refuser.add_theme_font_size_override("font_size", 22)
	refuser.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	refuser.pressed.connect(fermer)
	contenu.add_child(refuser)


func _accepter() -> void:
	var ville := EtatJeu.monter_de_niveau()
	if ville != "":
		acceptee.emit(ville)
	fermer()