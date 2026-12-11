extends RefCounted
## Classe de base minimale pour les tests : chaque méthode « test_* » est exécutée.

var echecs: Array[String] = []
var assertions: int = 0
var tests_executes: int = 0
var _test_courant: String = ""


func executer() -> void:
	for methode: Dictionary in get_method_list():
		var nom: String = methode["name"]
		if not nom.begins_with("test_"):
			continue
		_test_courant = nom
		tests_executes += 1
		avant_chaque()
		call(nom)
		apres_chaque()


func avant_chaque() -> void:
	pass


func apres_chaque() -> void:
	pass


func verifier(condition: bool, message: String = "") -> void:
	assertions += 1
	if not condition:
		echecs.append("%s : %s" % [_test_courant, message])


func verifier_egal(obtenu: Variant, attendu: Variant, message: String = "") -> void:
	verifier(obtenu == attendu, "%s (obtenu « %s », attendu « %s »)" % [message, str(obtenu), str(attendu)])


func verifier_proche(obtenu: float, attendu: float, tolerance: float = 0.0001, message: String = "") -> void:
	verifier(absf(obtenu - attendu) <= tolerance, "%s (obtenu %f, attendu %f)" % [message, obtenu, attendu])
