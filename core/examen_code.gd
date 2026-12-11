class_name ExamenCode
extends RefCounted
## Une session du code de la route : questions tirées au hasard, réponses mélangées, note.

## Numéros de question (1..n) dans l'ordre posé.
var questions: Array[int] = []
## Pour chaque question posée, ordre d'affichage des réponses (0, 1, 2 mélangés).
var ordres: Array = []
var rang: int = 0
var note: int = 0


func _init(graine: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	if graine >= 0:
		rng.seed = graine
	var tous: Array[int] = []
	for i in QuizPermis.BONNES.size():
		tous.append(i + 1)
	while questions.size() < Equilibrage.QUIZ_NB_QUESTIONS and not tous.is_empty():
		var k := rng.randi_range(0, tous.size() - 1)
		questions.append(tous[k])
		tous.remove_at(k)
		var restant: Array[int] = [0, 1, 2]
		var ordre: Array[int] = []
		while not restant.is_empty():
			var j := rng.randi_range(0, restant.size() - 1)
			ordre.append(restant[j])
			restant.remove_at(j)
		ordres.append(ordre)


func fini() -> bool:
	return rang >= questions.size()


func reussi() -> bool:
	return fini() and note >= Equilibrage.QUIZ_NOTE_MINIMALE


## Position (0..2) de la bonne réponse telle qu'affichée pour la question en cours.
func position_bonne() -> int:
	return (ordres[rang] as Array).find(QuizPermis.BONNES[questions[rang] - 1])


## Répond à la question en cours par la position choisie. Renvoie true si c'est juste.
func repondre(position: int) -> bool:
	if fini():
		return false
	var juste := position == position_bonne()
	if juste:
		note += 1
	rang += 1
	return juste
