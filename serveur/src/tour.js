// La tour de l'hôtel : quand un joueur la percute, elle reste à terre trois minutes pour tout le monde.
// Le serveur ne fait que dater le choc et le relayer ; la chute est dessinée par chaque jeu.

export const RECONSTRUCTION_MS = 180_000; // comme Equilibrage.TOUR_RECONSTRUCTION_S (un test le vérifie)
export const CASSURE_MIN = 14;
export const CASSURE_MAX = 34;

const borne = (v, min, max) => Math.min(Math.max(v, min), max);

export class Tour {
  chute = null;

  // Renvoie vrai si le choc la fait tomber (faux : message invalide, ou elle est déjà à terre).
  percuter(m, maintenant) {
    if (this.etat(maintenant)) return false;
    if (![m.h, m.s, m.px, m.pz].every((v) => typeof v === "number" && Number.isFinite(v))) return false;
    this.chute = { debut: maintenant, h: borne(m.h, CASSURE_MIN, CASSURE_MAX), s: m.s < 0 ? -1 : 1, px: borne(m.px, -8, 8), pz: borne(m.pz, -8, 8) };
    return true;
  }

  // Le message à envoyer tant qu'elle est à terre, sinon null.
  etat(maintenant) {
    if (!this.chute || maintenant - this.chute.debut >= RECONSTRUCTION_MS) return null;
    const { debut, ...reste } = this.chute;
    return { t: "tour", age: maintenant - debut, ...reste };
  }
}
