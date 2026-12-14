// Stockage en mémoire : pour les tests et l'essai en local. Rien n'est conservé à l'arrêt.
// Même interface que stockage_pg.js (toutes les méthodes sont asynchrones).

export class StockageMemoire {
  constructor() {
    this.comptes = new Map(); // id -> compte
    this.sauvegardes = new Map(); // id -> { donnees, maj }
    this.prochainId = 1;
    this.records = new Map(); // circuit -> Map(id de compte -> { nom, temps })
    this.maisons = new Map(); // parcelle -> { parcelle, compteId, nom, maison, cible, fin }
    this.etages = new Map(); // étage de la tour -> { etage, compteId, nom, paye }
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
    for (const ligne of this.records.values()) ligne.delete(id);
    for (const [p, m] of [...this.maisons]) if (m.compteId === id) this.maisons.delete(p);
    for (const [e, l] of [...this.etages]) if (l.compteId === id) this.etages.delete(e);
  }

  // Les étages occupés de la tour du casino.
  async listerEtages() {
    return [...this.etages.values()].map((l) => ({ ...l })).sort((a, b) => a.etage - b.etage);
  }

  // Change le propriétaire d'un étage, seulement si « ancienPaye » est toujours le bon (0 = libre).
  async acheterEtage(etage, compteId, nom, ancienPaye, paye) {
    if ((this.etages.get(etage)?.paye ?? 0) !== ancienPaye) return false;
    this.etages.set(etage, { etage, compteId, nom, paye });
    return true;
  }

  // Les parcelles de maison achetées.
  async listerMaisons() {
    return [...this.maisons.values()].map((m) => ({ ...m })).sort((a, b) => a.parcelle - b.parcelle);
  }

  // Achète une parcelle libre pour un compte qui n'en a pas. Renvoie faux si elle est prise ou si le compte en a déjà une.
  async acheterParcelle(parcelle, compteId, nom) {
    if (this.maisons.has(parcelle)) return false;
    if ([...this.maisons.values()].some((m) => m.compteId === compteId)) return false;
    this.maisons.set(parcelle, { parcelle, compteId, nom, maison: null, cible: null, fin: 0 });
    return true;
  }

  // Démolit la maison du compte et lance le chantier de « cible » (terminé à « fin »).
  async lancerChantier(compteId, cible, fin) {
    const m = [...this.maisons.values()].find((e) => e.compteId === compteId);
    if (m) Object.assign(m, { maison: null, cible, fin });
  }

  // Meilleur tour d'un joueur sur un circuit : ne garde que le meilleur. Renvoie vrai si c'est un nouveau record personnel.
  async ameliorerRecord(circuit, idCompte, nom, temps) {
    if (!this.records.has(circuit)) this.records.set(circuit, new Map());
    const ligne = this.records.get(circuit);
    const ancien = ligne.get(idCompte);
    if (ancien && ancien.temps <= temps) return false;
    ligne.set(idCompte, { nom, temps });
    return true;
  }

  // Les n meilleurs temps d'un circuit : [{ nom, temps }], du plus rapide au plus lent.
  async meilleursTemps(circuit, n) {
    return [...(this.records.get(circuit)?.values() ?? [])].sort((a, b) => a.temps - b.temps).slice(0, n).map((l) => ({ ...l }));
  }

  async fermer() {}
}
