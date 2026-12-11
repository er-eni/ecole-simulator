class_name Choc
extends RefCounted
## La voiture touche-t-elle un piéton ? Logique pure.


## « avant » : direction de la voiture. Le piéton est touché s'il est dans son emprise au sol.
static func touche(voiture: Vector3, avant: Vector3, pieton: Vector3) -> bool:
	var ecart := Vector2(pieton.x - voiture.x, pieton.z - voiture.z)
	var f := Vector2(avant.x, avant.z).normalized()
	return absf(ecart.dot(f)) <= Equilibrage.ECRASE_DEMI_LONGUEUR and absf(ecart.dot(f.orthogonal())) <= Equilibrage.ECRASE_DEMI_LARGEUR
