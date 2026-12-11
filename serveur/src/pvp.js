// Joueur contre joueur : un joueur écrasé par une voiture, ou touché par une balle, est assommé quelques secondes.
// Le jeu de l'attaquant signale le coup ; le serveur vérifie qu'il est plausible (les deux sont en ligne, assez
// proches d'après leurs positions, la cible n'est pas dans une école ni déjà assommée) puis prévient la cible.
// Logique pure : voir test/pvp.test.js.

export const ASSOMME_MS = 5_000;
// Protection : à l'arrivée dans le monde et après chaque assommage (à partir du réveil), le joueur est invincible.
// Elle s'arrête dès qu'il attaque un autre joueur, pour ne pas servir de bouclier.
export const PROTECTION_MS = 10_000;
export const PORTEE_VOITURE_M = 9;
export const PORTEE_BALLE_M = 320;
export const INTERVALLE_MIN_MS = 400;
// Même valeur que Balistique.rayon_libre() : au-delà de la route circulaire, ce sont les écoles, à l'abri de tout.
export const RAYON_LIBRE_M = 151;
// En dessous de ce délai, un retour est une reprise après une coupure : pas de nouvelle protection.
export const REPRISE_MS = 60_000;
export const MODES = ["voiture", "balle"];

export class Pvp {
  constructor(protectionMs = PROTECTION_MS) {
    this.protectionMs = protectionMs;
    this.finAssomme = new Map(); // id du compte -> fin de l'assommage
    this.dernier = new Map(); // id de l'attaquant -> date de son dernier coup signalé
    this.finProtege = new Map(); // id du compte -> fin de la protection
    this.departs = new Map(); // id du compte -> date de son dernier départ
  }

  // Un joueur arrive dans le monde : protégé, sauf s'il vient juste de partir (reconnexion après une coupure) ;
  // il ne peut pas non plus renouveler sa protection en quittant puis en revenant. Renvoie vrai s'il est protégé.
  arrivee(id, maintenant = Date.now()) {
    const parti = this.departs.get(id);
    if (parti !== undefined && maintenant - parti < REPRISE_MS) return this.protege(id, maintenant);
    this.proteger(id, maintenant);
    return true;
  }

  protege(id, maintenant) {
    return (this.finProtege.get(id) ?? 0) > maintenant;
  }

  // Protège un joueur pour « duree » ms (à son arrivée). Sans effet s'il est déjà protégé plus longtemps.
  proteger(id, maintenant = Date.now(), duree = this.protectionMs) {
    this.finProtege.set(id, Math.max(this.finProtege.get(id) ?? 0, maintenant + duree));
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
    if (this.assomme(cible, maintenant)) return { ok: false, raison: "deja" };
    if (this.protege(cible, maintenant)) return { ok: false, raison: "protege" };
    this.finAssomme.set(cible, maintenant + ASSOMME_MS);
    // Protégé pendant l'assommage puis pendant PROTECTION_MS après le réveil.
    this.finProtege.set(cible, maintenant + ASSOMME_MS + this.protectionMs);
    this.finProtege.delete(attaquant);   // celui qui attaque perd sa propre protection
    return { ok: true, finMs: maintenant + ASSOMME_MS, protegeMs: ASSOMME_MS + this.protectionMs };
  }

  // Un joueur qui part : on garde sa protection pour qu'il ne se reconnecte pas pour la renouveler.
  oublier(id, maintenant = Date.now()) {
    this.departs.set(id, maintenant);
    this.finAssomme.delete(id);
    this.dernier.delete(id);
  }
}