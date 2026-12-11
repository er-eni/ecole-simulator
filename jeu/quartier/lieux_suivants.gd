class_name LieuxSuivants
extends RefCounted
## Les décors des lieux ouverts à Bordeaux (Burger Bazar, basket) et Lyon (salon de l'auto). Les zones d'interaction sont rangées dans le quartier.

const BURGER_BAZAR := Vector3(22.0, 0.0, 28.0)
## Pied du panier : le joueur se place du côté de la route.
const PANIER := Vector3(0.0, 0.0, 41.0)
const SALON := Vector3(44.0, 0.0, 37.0)
const BORNE_ESSAIS := Vector3(33.0, 0.0, 25.0)


static func burger_bazar(q: Quartier, pos: Vector3 = BURGER_BAZAR, lacet: float = 0.0) -> void:
	var b := q._poser_lieu("fastfood", pos, lacet)
	var rouge := Color(0.8, 0.07, 0.1)
	Construction.boite_solide(b, Vector3(9.0, 3.4, 0.2), Vector3(0, 1.7, 2.6), Color.WHITE)
	for x: float in [-4.4, 4.4]:
		Construction.boite_solide(b, Vector3(0.2, 3.4, 4.8), Vector3(x, 1.7, 0.2), Color.WHITE)
	for i in 18:   # damier rouge et blanc
		for k in 2:
			Construction.boite(b, Vector3(0.5, 0.5, 0.04), Vector3(-4.25 + i * 0.5, 0.25 + k * 0.5, 2.48), rouge if (i + k) % 2 == 0 else Color.WHITE)
	Construction.boite(b, Vector3(9.4, 0.3, 5.4), Vector3(0, 3.55, 0.2), rouge)
	Construction.boite(b, Vector3(6.0, 1.0, 0.12), Vector3(0, 3.3, -2.65), rouge)
	q.texte_3d(b, Textes.t("burger.enseigne"), Vector3(0, 3.3, -2.73), 130, Color.WHITE, PI)
	var comptoir := Node3D.new()
	comptoir.position = Vector3(0, 0, -1.4)
	b.add_child(comptoir)
	Construction.boite(comptoir, Vector3(5.0, 1.0, 0.8), Vector3(0, 0.5, 0), rouge)
	Construction.boite(comptoir, Vector3(5.1, 0.08, 0.9), Vector3(0, 1.04, 0), Palette.METAL)
	Construction.collision_boite(comptoir, Vector3(5.1, 1.2, 0.9), Vector3(0, 0.6, 0))
	# Le sachet qui déborde et le tonneau de cacahuètes
	Construction.boite(comptoir, Vector3(0.45, 0.5, 0.35), Vector3(-1.6, 1.33, 0), Color(0.65, 0.45, 0.25))
	for i in 40:
		var frite := Construction.boite(comptoir, Vector3(0.04, 0.3, 0.04),
			Vector3(-1.6 + randf_range(-0.35, 0.35), 1.6 + randf_range(-0.45, 0.15), randf_range(-0.3, 0.3)), Color(1.0, 0.82, 0.3))
		frite.rotation = Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
	Construction.cylindre(b, 0.5, 0.9, Vector3(3.2, 0.45, -2.0), Palette.BOIS)
	for i in 30:
		Construction.sphere(b, 0.06, Vector3(3.2 + randf_range(-0.4, 0.4), 0.93, -2.0 + randf_range(-0.4, 0.4)), Color(0.85, 0.68, 0.42))
	var cuisinier := Personnage.creer(b, Vector3(0.6, 0, -0.4), "character-male-d", b)
	cuisinier.rotation.y = PI
	var zone := Construction.zone_interaction(comptoir, Vector3(5.1, 1.5, 1.0), Vector3(0, 0.75, 0),
		Textes.t("action.burger"), 0.0, comptoir)
	zone.verificateur = func() -> String:
		return "" if EtatJeu.fast_food.pret() else Textes.t("bloque.burger", {"secondes": ceili(EtatJeu.fast_food.recharge_s)})
	zone.interaction_terminee.connect(func(_j: Node) -> void: q.ouvrir_burger())
	q.zones["fastfood"] = zone


static func basket(q: Quartier, pos: Vector3 = PANIER, lacet: float = 0.0) -> void:
	var t := q._poser_lieu("basket", pos, lacet)
	Construction.boite(t, Vector3(8.0, 0.03, 10.0), Vector3(0, 0.015, -4.0), Color(0.25, 0.45, 0.65))
	Construction.boite(t, Vector3(3.0, 0.035, 4.6), Vector3(0, 0.018, -2.0), Color(0.75, 0.35, 0.2))
	var poteau := Node3D.new()
	t.add_child(poteau)
	Construction.cylindre(poteau, 0.1, 3.3, Vector3(0, 1.65, 0.65), Palette.METAL)
	Construction.boite(poteau, Vector3(1.8, 1.1, 0.07), Vector3(0, 3.45, 0.35), Color.WHITE)
	Construction.boite(poteau, Vector3(0.6, 0.45, 0.02), Vector3(0, 3.28, 0.3), Palette.DANGER)
	Construction.boite(poteau, Vector3(0.5, 0.37, 0.03), Vector3(0, 3.28, 0.3), Color.WHITE)
	for i in 14:   # le cercle
		var a := TAU * i / 14.0
		Construction.boite(poteau, Vector3(0.11, 0.035, 0.035), Vector3(cos(a) * 0.23, PartieBasket.HAUTEUR_PANIER, sin(a) * 0.23),
			Color(1.0, 0.4, 0.05)).rotation.y = -a + PI * 0.5
	Construction.collision_boite(poteau, Vector3(0.25, 3.0, 0.25), Vector3(0, 1.5, 0.65))
	var borne := Node3D.new()
	borne.position = Vector3(3.4, 0, -8.6)
	t.add_child(borne)
	Construction.cylindre(borne, 0.12, 0.9, Vector3(0, 0.45, 0), Palette.METAL)
	Construction.sphere(borne, 0.22, Vector3(0, 1.1, 0), Color(0.95, 0.5, 0.1))
	q.texte_3d(borne, Textes.t("basket.enseigne"), Vector3(0, 1.8, 0), 64, Palette.ACCENT, PI)
	var zone := Construction.zone_interaction(borne, Vector3(0.9, 1.4, 0.9), Vector3(0, 0.7, 0),
		Textes.t("action.basket"), 0.0, borne)
	zone.interaction_terminee.connect(func(_j: Node) -> void: q.ouvrir_basket())
	q.zones["basket"] = zone


## Le grand hangar : les voitures tournent sur leurs plateaux, et se choisissent comme à la
## concession. Devant, la borne des essais.
static func salon(q: Quartier, pos: Vector3 = SALON, lacet: float = 0.0) -> void:
	var h := q._poser_lieu("salon", pos, lacet)
	var tole := Color(0.62, 0.66, 0.72)
	Construction.boite(h, Vector3(30.0, 0.03, 22.0), Vector3(0, 0.015, 0), Color(0.22, 0.23, 0.27))
	for x: float in [-15.0, 15.0]:
		Construction.boite_solide(h, Vector3(0.3, 6.0, 22.0), Vector3(x, 3.0, 0), tole)
	Construction.boite_solide(h, Vector3(30.0, 6.0, 0.3), Vector3(0, 3.0, 11.0), tole)
	for i in 6:   # charpente : des travées de toit, le jour passe entre elles
		Construction.boite(h, Vector3(30.4, 0.25, 1.6), Vector3(0, 6.1, -10.0 + i * 4.2), tole.darkened(0.2))
	Construction.boite(h, Vector3(18.0, 1.6, 0.2), Vector3(0, 6.2, -11.0), Color(0.1, 0.12, 0.2))
	q.texte_3d(h, Textes.t("salon.enseigne"), Vector3(0, 6.2, -11.12), 180, Palette.ACCENT, PI)
	var route: RouteEcole = q.ecole.get("route")
	var i := 0
	for id: String in Equilibrage.VOITURES:
		if not Equilibrage.VOITURES[id].has("salon"):
			continue
		var colonne := i % 5
		var rangee := i / 5
		var place := Vector3(-11.2 + colonne * 5.6, 0.0, -5.0 + rangee * 9.0)
		Construction.cylindre(h, 2.2, 0.12, place + Vector3(0, 0.06, 0), Color(0.82, 0.84, 0.9))
		var expo := route.modele_expose(id, place + Vector3(0, 0.12, 0), h)
		var visuel: Node3D = expo["visuel"]
		visuel.create_tween().set_loops().tween_property(visuel, "rotation:y", TAU, 14.0).from(0.0)
		q.zones["voiture_" + id] = expo["zone"]
		i += 1


## Le petit poteau à damier : de là on part rouler (piste d'essai ou rond-point d'Armor).
static func borne_essais(q: Quartier, pos: Vector3 = BORNE_ESSAIS, lacet: float = 0.0) -> void:
	var b := q._poser_lieu("essais", pos, lacet)
	var visuel := Node3D.new()
	b.add_child(visuel)
	for x: float in [-0.9, 0.9]:
		Construction.cylindre(visuel, 0.08, 2.4, Vector3(x, 1.2, 0), Palette.METAL)
	for i in 8:
		for k in 3:
			Construction.boite(visuel, Vector3(0.25, 0.25, 0.08), Vector3(-0.875 + i * 0.25, 1.6 + k * 0.25, 0),
				Color.WHITE if (i + k) % 2 == 0 else Color(0.1, 0.1, 0.12))
	Construction.collision_boite(b, Vector3(2.0, 2.4, 0.2), Vector3(0, 1.2, 0))
	q.texte_3d(b, Textes.t("circuits.enseigne"), Vector3(0, 2.75, -0.1), 76, Palette.ACCENT, PI)
	var zone := Construction.zone_interaction(b, Vector3(2.2, 2.2, 0.8), Vector3(0, 1.1, 0), Textes.t("action.circuits"), 0.0, visuel)
	zone.interaction_terminee.connect(func(_j: Node) -> void: q.ouvrir_circuits())
	q.zones["essais"] = zone
