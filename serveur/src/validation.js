// Règles sur les noms et mots de passe (le client applique les mêmes, le serveur a le dernier mot).

export const NOM_MIN = 3;
export const NOM_MAX = 16;
export const MDP_MIN = 6;
export const MDP_MAX = 64;

// Lettres sans accent, chiffres, tiret et tiret bas.
const MOTIF_NOM = /^[A-Za-z0-9_-]+$/;

export function nomValide(nom) {
  return typeof nom === "string" && nom.length >= NOM_MIN && nom.length <= NOM_MAX && MOTIF_NOM.test(nom);
}

export function mdpValide(mdp) {
  return typeof mdp === "string" && mdp.length >= MDP_MIN && mdp.length <= MDP_MAX;
}

// Clé d'unicité : « Marie » et « marie » désignent le même compte.
export function cleNom(nom) {
  return nom.toLowerCase();
}
