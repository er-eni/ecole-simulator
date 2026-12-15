// Les circuits automobiles : leur identifiant, le temps de tour en dessous duquel un score n'est pas crédible,
// et le tableau des meilleurs temps (voir records dans les stockages). Les tracés eux-mêmes sont dans le jeu
// (data/circuits.gd) ; les identifiants et les temps minimaux doivent rester les mêmes (un test le vérifie).

export const CIRCUITS = {
  piste: { tempsMinTourMs: 3_000 },
  grand: { tempsMinTourMs: 6_000 },
  // La course aérienne (portes autour de l'aéroport) : pas un tracé de voiture, seulement un classement des meilleurs temps.
  ciel: { tempsMinTourMs: 9_000, aerien: true },
};
export const RECORDS_AFFICHES = 4;
export const TEMPS_MAX_S = 600;

export function circuitValide(id) {
  return typeof id === "string" && Object.hasOwn(CIRCUITS, id);
}

// Un temps de tour (en secondes) crédible pour ce circuit.
export function tempsCredible(circuit, secondes) {
  return circuitValide(circuit) && typeof secondes === "number" && Number.isFinite(secondes)
    && secondes * 1000 >= CIRCUITS[circuit].tempsMinTourMs && secondes <= TEMPS_MAX_S;
}