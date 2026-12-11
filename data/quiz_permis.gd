class_name QuizPermis
extends RefCounted
## Questions du code de la route. Les textes sont dans textes_fr.gd (quiz.<n>.q, .a, .b, .c) ;
## ici, la lettre de la bonne réponse de chaque question (0 = a, 1 = b, 2 = c).

const BONNES: Array[int] = [1, 0, 2, 1, 0, 2, 0, 1, 2, 0, 1, 2, 0, 1]
