// Le marché des étages de la tour du casino : 10 étages. Un étage libre se vend au prix de base ; un étage occupé peut
// être racheté à son propriétaire pour 1,2 fois ce qu'il a payé, et l'ancien propriétaire ne touche rien.
// Les valeurs doivent rester celles du jeu (data/equilibrage.gd) : un test le vérifie.

export const NB_ETAGES = 10;
export const PRIX_BASE = 10_000_000;
export const SURENCHERE = 1.2;
// Cadence minimale entre deux achats d'un même joueur.
export const INTERVALLE_MIN_MS = 500;

export function etageValide(e) {
  return Number.isInteger(e) && e >= 0 && e < NB_ETAGES;
}

// Ce qu'il faut payer pour un étage : « paye » est ce que son propriétaire actuel a payé (0 s'il est libre).
export function prixAchat(paye) {
  return paye > 0 ? Math.round(paye * SURENCHERE) : PRIX_BASE;
}

export class Etages {
  constructor(stockage) {
    this.stockage = stockage;
    this.dernier = new Map(); // id du compte -> date de son dernier achat
  }

  // Les étages occupés : [{ e, nom, paye }].
  async etat() {
    return (await this.stockage.listerEtages()).map((l) => ({ e: l.etage, nom: l.nom, paye: l.paye }));
  }

  // Achète ou rachète l'étage « e » au prix que le joueur a vu à l'écran.
  // Refus : « format », « trop_rapide », « deja » (il est déjà à lui), « prix » (le prix a changé entre-temps).
  async acheter(compte, e, prix, maintenant = Date.now()) {
    if (!etageValide(e) || !Number.isFinite(prix)) return { ok: false, raison: "format" };
    if (maintenant - (this.dernier.get(compte.id) ?? 0) < INTERVALLE_MIN_MS) return { ok: false, raison: "trop_rapide" };
    this.dernier.set(compte.id, maintenant);
    const entree = (await this.stockage.listerEtages()).find((l) => l.etage === e);
    if (entree?.compteId === compte.id) return { ok: false, raison: "deja" };
    const paye = entree?.paye ?? 0;
    const du = prixAchat(paye);
    if (prix !== du) return { ok: false, raison: "prix" };
    // Le stockage ne valide que si personne n'a acheté entre la lecture et l'écriture.
    if (!(await this.stockage.acheterEtage(e, compte.id, compte.nom, paye, du))) return { ok: false, raison: "prix" };
    return { ok: true, e, prix: du, ancien: entree?.nom ?? "" };
  }
}
