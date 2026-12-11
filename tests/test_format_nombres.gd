extends "res://tests/cas_de_test.gd"
## Formatage français des grands nombres (GDD §6.3).


## Remplace les espaces normales par l'espace insécable utilisée par le jeu.
func _n(texte: String) -> String:
	return texte.replace(" ", FormatNombres.ESPACE)


func test_entiers_avec_separateurs() -> void:
	verifier_egal(FormatNombres.formater(0), "0")
	verifier_egal(FormatNombres.formater(7), "7")
	verifier_egal(FormatNombres.formater(999), "999")
	verifier_egal(FormatNombres.formater(1000), _n("1 000"))
	verifier_egal(FormatNombres.formater(12450), _n("12 450"))
	verifier_egal(FormatNombres.formater(12450.99), _n("12 450"), "arrondi vers le bas")
	verifier_egal(FormatNombres.formater(99999), _n("99 999"))
	verifier_egal(FormatNombres.formater(-12450), _n("-12 450"))


func test_abreviations() -> void:
	verifier_egal(FormatNombres.formater(100000), _n("100 k"))
	verifier_egal(FormatNombres.formater(999999), _n("999 k"), "pas de « 1 000 k »")
	verifier_egal(FormatNombres.formater(1_234_567), _n("1,2 M"))
	verifier_egal(FormatNombres.formater(3_400_000), _n("3,4 M"))
	verifier_egal(FormatNombres.formater(2_000_000), _n("2 M"), "pas de « ,0 »")
	verifier_egal(FormatNombres.formater(45_670_000), _n("45,6 M"))
	verifier_egal(FormatNombres.formater(5.6e9), _n("5,6 Md"))
	verifier_egal(FormatNombres.formater(1e12), _n("1 000 Md"))
	verifier_egal(FormatNombres.compact(1234), _n("1,2 k"))
	verifier_egal(FormatNombres.compact(999), "999")
	verifier_egal(FormatNombres.compact(1000), _n("1 k"))


func test_notation_scientifique() -> void:
	verifier_egal(FormatNombres.formater(1.2e15), "1,2e15")
	verifier_egal(FormatNombres.formater(1e15), "1e15")
	verifier_egal(FormatNombres.formater(9.87e21), "9,8e21")
	verifier_egal(FormatNombres.formater(1e100), "1e100")


func test_argent() -> void:
	verifier_egal(FormatNombres.argent(12450), _n("12 450 €"))
	verifier_egal(FormatNombres.argent(3_400_000), _n("3,4 M €"))
	verifier_egal(FormatNombres.argent_compact(1234), _n("1,2 k€"))
	verifier_egal(FormatNombres.argent_compact(50), _n("50 €"))


func test_durees() -> void:
	verifier_egal(FormatNombres.duree(45), "45 s")
	verifier_egal(FormatNombres.duree(125), "2 min 05 s")
	verifier_egal(FormatNombres.duree(3725), "1 h 02 min")
	verifier_egal(FormatNombres.duree(-5), "0 s")
