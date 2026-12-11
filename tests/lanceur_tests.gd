extends Node
## Lanceur des tests automatisés (headless) :
##   godot --headless --path . res://tests/lanceur_tests.tscn
## Exécute tous les fichiers tests/test_*.gd. Code de sortie 0 = succès, 1 = échec.


func _ready() -> void:
	var fichiers := Array(DirAccess.get_files_at("res://tests"))
	fichiers.sort()
	var total_tests := 0
	var total_assertions := 0
	var echecs: Array[String] = []
	print("=== Tests ECOLE-BUSINESS Simulator ===")
	for f: String in fichiers:
		if not (f.begins_with("test_") and f.ends_with(".gd")):
			continue
		var script: GDScript = load("res://tests/" + f)
		var suite: RefCounted = script.new()
		suite.executer()
		var echecs_suite: Array[String] = suite.echecs
		total_tests += int(suite.tests_executes)
		total_assertions += int(suite.assertions)
		var statut := "OK " if echecs_suite.is_empty() else "ÉCHEC"
		print("[%s] %s (%d tests, %d vérifications)" % [statut, f, suite.tests_executes, suite.assertions])
		for e in echecs_suite:
			print("      ✗ ", e)
			echecs.append(f + " / " + e)
	print("---")
	print("%d tests, %d vérifications, %d échec(s)" % [total_tests, total_assertions, echecs.size()])
	get_tree().quit(1 if not echecs.is_empty() else 0)
