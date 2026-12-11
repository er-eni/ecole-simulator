// Les maisons du centre : 10 parcelles à vendre (une par joueur au maximum) et 10 modèles de maisons à construire.
// Les identifiants et les durées doivent rester ceux du jeu (data/maisons.gd et data/equilibrage.gd) : un test le vérifie.
// Le serveur garde, pour chaque parcelle achetée : le propriétaire, la maison terminée, la maison en chantier et la fin du chantier.

export const NB_PARCELLES_MAISON = 10;
export const MAISONS = ["petite", "pavillon", "bretonne", "etage", "longere", "moderne", "piscine", "manoir", "chateau", "palace"];
// Durée du chantier de chaque maison, en secondes (10 minutes pour la première, 2 heures pour la dernière).
export const DUREES_S = [600, 800, 1000, 1400, 1800, 2400, 3100, 4100, 5400, 7200];
// Cadence minimale entre deux actions d'un même joueur.
export const INTERVALLE_MIN_MS = 500;

export function maisonValide(id) {
  return typeof id === "string" && MAISONS.includes(id);
}

export function parcelleValide(p) {
  return Number.isInteger(p) && p >= 0 && p < NB_PARCELLES_MAISON;
}

// Ce que voit un joueur d'une entrée du stockage : la maison est « terminée » dès que la fin du chantier est passée.
export function etatEntree(entree, maintenant) {
  let { maison, cible, fin } = entree;
  if (cible && fin <= maintenant) {
    maison = cible;
    cible = null;
  }
  return { p: entree.parcelle, nom: entree.nom, maison: maison ?? "", cible: cible ?? "", fin: cible ? fin : 0 };
}

export class Maisons {
  constructor(stockage) {
    this.stockage = stockage;
    this.dernier = new Map(); // id du compte -> date de sa dernière action
  }

  async etat(maintenant = Date.now()) {
    return (await this.stockage.listerMaisons()).map((e) => etatEntree(e, maintenant));
  }

  _cadence(id, maintenant) {
    if (maintenant - (this.dernier.get(id) ?? 0) < INTERVALLE_MIN_MS) return false;
    this.dernier.set(id, maintenant);
    return true;
  }

  // Achète la parcelle p pour ce compte. Refus : « trop_rapide », « format », « deja » (a déjà une parcelle), « prise ».
  async acheterParcelle(compte, p, maintenant = Date.now()) {
    if (!parcelleValide(p)) return { ok: false, raison: "format" };
    if (!this._cadence(compte.id, maintenant)) return { ok: false, raison: "trop_rapide" };
    const toutes = await this.stockage.listerMaisons();
    if (toutes.some((e) => e.compteId === compte.id)) return { ok: false, raison: "deja" };
    if (toutes.some((e) => e.parcelle === p)) return { ok: false, raison: "prise" };
    if (!(await this.stockage.acheterParcelle(p, compte.id, compte.nom))) return { ok: false, raison: "prise" };
    return { ok: true, p };
  }

  // Lance le chantier de la maison « id » sur la parcelle du compte (l'ancienne maison est démolie).
  // Refus : « trop_rapide », « format », « sans_parcelle », « en_cours », « deja » (c'est déjà cette maison).
  async construire(compte, id, maintenant = Date.now()) {
    if (!maisonValide(id)) return { ok: false, raison: "format" };
    if (!this._cadence(compte.id, maintenant)) return { ok: false, raison: "trop_rapide" };
    const entree = (await this.stockage.listerMaisons()).find((e) => e.compteId === compte.id);
    if (!entree) return { ok: false, raison: "sans_parcelle" };
    const etat = etatEntree(entree, maintenant);
    if (etat.cible) return { ok: false, raison: "en_cours" };
    if (etat.maison === id) return { ok: false, raison: "deja" };
    const fin = maintenant + DUREES_S[MAISONS.indexOf(id)] * 1000;
    await this.stockage.lancerChantier(compte.id, id, fin);
    return { ok: true, maison: id, ancienne: etat.maison, fin };
  }
}