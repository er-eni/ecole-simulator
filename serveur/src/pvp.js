// Joueur contre joueur : un joueur écrasé par une voiture, ou touché par une balle, est assommé quelques secondes.
// Le jeu de l'attaquant signale le coup ; le serveur vérifie qu'il est plausible (les deux sont en ligne, assez
// proches d'après leurs positions, la cible n'est pas dans une école ni déjà assommée) puis prévient la cible.
// Logique pure : voir test/pvp.test.js.

export const ASSOMME_MS = 5_000;
// Après le réveil : un joueur ne peut pas être rassommé tout de suite.
export const GRACE_MS = 2_000;
export const PORTEE_VOITURE_M = 9;
export const PORTEE_BALLE_M = 320;
export const INTERVALLE_MIN_MS = 400;
// Même valeur que Balistique.rayon_libre() : au-delà de la route circulaire, ce sont les écoles, à l'abri de tout.
export const RAYON_LIBRE_M = 151;
export const MODES = ["voiture", "balle"];

export class Pvp {
  constructor() {
    this.finAssomme = new Map(); // id du compte -> fin de l'assommage
    this.dernier = new Map(); // id de l'attaquant -> date de son dernier coup signalé
  }

  assomme(id, maintenant) {
    return (this.finAssomme.get(id) ?? 0) > maintenant;
  }

  // Un coup de « attaquant » sur « cible » ; posA et posC : positions {x, z} connues du serveur (ou undefined).
  // Renvoie { ok: true, finMs } ou { ok: false, raison }.
  toucher({ attaquant, cible, mode, posA, posC, maintenant = Date.now() }) {
    if (!MODES.includes(mode)) return { ok: false, raison: "format" };
    if (attaquant === cible) return { ok: false, raison: "format" };
    if (!posA || !posC) return { ok: false, raison: "position" };
    if (maintenant - (this.dernier.get(attaquant) ?? 0) < INTERVALLE_MIN_MS) return { ok: false, raison: "trop_rapide" };
    this.dernier.set(attaquant, maintenant);
    if (this.assomme(attaquant, maintenant)) return { ok: false, raison: "assomme" };
    const distance = Math.hypot(posA.x - posC.x, posA.z - posC.z);
    if (distance > (mode === "voiture" ? PORTEE_VOITURE_M : PORTEE_BALLE_M)) return { ok: false, raison: "loin" };
    if (Math.hypot(posC.x, posC.z) > RAYON_LIBRE_M) return { ok: false, raison: "ecole" };
    const fin = this.finAssomme.get(cible);
    if (fin !== undefined && maintenant < fin + GRACE_MS) return { ok: false, raison: "deja" };
    this.finAssomme.set(cible, maintenant + ASSOMME_MS);
    return { ok: true, finMs: maintenant + ASSOMME_MS };
  }

  oublier(id) {
    this.finAssomme.delete(id);
    this.dernier.delete(id);
  }
}