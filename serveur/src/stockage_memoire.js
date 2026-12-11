// Stockage en mémoire : pour les tests et l'essai en local. Rien n'est conservé à l'arrêt.
// Même interface que stockage_pg.js (toutes les méthodes sont asynchrones).

export class StockageMemoire {
  constructor() {
    this.comptes = new Map(); // id -> compte
    this.sauvegardes = new Map(); // id -> { donnees, maj }
    this.prochainId = 1;
  }

  async initialiser() {}

  async compter() {
    return [...this.comptes.values()].filter((c) => !c.estAdmin).length;
  }

  async trouverParCle(cle) {
    return [...this.comptes.values()].find((c) => c.cle === cle) ?? null;
  }

  async trouverParJeton(empreinte) {
    return [...this.comptes.values()].find((c) => c.jetonHash === empreinte) ?? null;
  }

  async creer({ cle, nom, mdpHash, jetonHash, estAdmin, maintenant, parcelle = null }) {
    const compte = {
      id: this.prochainId++, cle, nom, mdpHash, jetonHash, estAdmin: !!estAdmin, cree: maintenant, activite: maintenant,
      parcelle, ecole: null, ordres: [],
    };
    this.comptes.set(compte.id, compte);
    return { ...compte };
  }

  // Tous les comptes (pour attribuer les parcelles et afficher les panneaux).
  async lister() {
    return [...this.comptes.values()].map((c) => ({ ...c }));
  }

  async majParcelle(id, parcelle) {
    const c = this.comptes.get(id);
    if (c) c.parcelle = parcelle;
  }

  async majEcole(id, ecole) {
    const c = this.comptes.get(id);
    if (c) c.ecole = ecole;
  }

  async majAdmin(id, estAdmin) {
    const c = this.comptes.get(id);
    if (c) c.estAdmin = !!estAdmin;
  }

  // Ordres de l'administrateur (argent, école) en attente de livraison à un joueur absent.
  async ajouterOrdre(id, ordre) {
    const c = this.comptes.get(id);
    if (c) c.ordres.push(ordre);
  }

  // Renvoie les ordres en attente et les efface (ils ne sont livrés qu'une fois).
  async prendreOrdres(id) {
    const c = this.comptes.get(id);
    if (!c) return [];
    const ordres = c.ordres;
    c.ordres = [];
    return ordres;
  }

  async majJeton(id, jetonHash) {
    const c = this.comptes.get(id);
    if (c) c.jetonHash = jetonHash;
  }

  async majActivite(id, t) {
    const c = this.comptes.get(id);
    if (c) c.activite = t;
  }

  async lireSauvegarde(id) {
    return this.sauvegardes.get(id) ?? null;
  }

  async ecrireSauvegarde(id, donnees, t) {
    this.sauvegardes.set(id, { donnees, maj: t });
  }

  // Supprime les comptes (hors admin) sans activité depuis avantT ; renvoie leurs noms.
  async supprimerInactifs(avantT) {
    const noms = [];
    for (const c of [...this.comptes.values()]) {
      if (!c.estAdmin && c.activite < avantT) {
        noms.push(c.nom);
        await this.supprimer(c.id);
      }
    }
    return noms;
  }

  async supprimer(id) {
    this.comptes.delete(id);
    this.sauvegardes.delete(id);
  }

  async fermer() {}
}
