// Stockage Postgres (Neon). Même interface que stockage_memoire.js.
// Les dates sont des millisecondes depuis 1970 (bigint, renvoyé en texte par pg : on convertit).

import pg from "pg";

function versCompte(ligne) {
  if (!ligne) return null;
  return {
    id: Number(ligne.id),
    cle: ligne.cle,
    nom: ligne.nom,
    mdpHash: ligne.mdp_hash,
    jetonHash: ligne.jeton_hash,
    estAdmin: ligne.est_admin,
    cree: Number(ligne.cree),
    activite: Number(ligne.activite),
    parcelle: ligne.parcelle ?? null,
    ecole: ligne.ecole ?? null,
  };
}

export class StockagePg {
  constructor(urlBase) {
    // Neon impose TLS ; l'URL fournie contient déjà sslmode=require.
    this.pool = new pg.Pool({ connectionString: urlBase, max: 4 });
  }

  async initialiser() {
    await this.pool.query(`
      CREATE TABLE IF NOT EXISTS comptes (
        id          SERIAL PRIMARY KEY,
        cle         TEXT NOT NULL UNIQUE,
        nom         TEXT NOT NULL,
        mdp_hash    TEXT NOT NULL,
        jeton_hash  TEXT,
        est_admin   BOOLEAN NOT NULL DEFAULT FALSE,
        cree        BIGINT NOT NULL,
        activite    BIGINT NOT NULL
      );
      ALTER TABLE comptes ADD COLUMN IF NOT EXISTS parcelle INTEGER;
      ALTER TABLE comptes ADD COLUMN IF NOT EXISTS ecole TEXT;
      ALTER TABLE comptes ADD COLUMN IF NOT EXISTS ordres TEXT NOT NULL DEFAULT '[]';
      CREATE UNIQUE INDEX IF NOT EXISTS comptes_parcelle ON comptes (parcelle) WHERE parcelle IS NOT NULL;
      CREATE INDEX IF NOT EXISTS comptes_jeton ON comptes (jeton_hash);
      CREATE TABLE IF NOT EXISTS sauvegardes (
        compte_id   INTEGER PRIMARY KEY REFERENCES comptes(id) ON DELETE CASCADE,
        donnees     TEXT NOT NULL,
        maj         BIGINT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS records (
        circuit     TEXT NOT NULL,
        compte_id   INTEGER NOT NULL REFERENCES comptes(id) ON DELETE CASCADE,
        nom         TEXT NOT NULL,
        temps       DOUBLE PRECISION NOT NULL,
        PRIMARY KEY (circuit, compte_id)
      );
      CREATE TABLE IF NOT EXISTS maisons (
        parcelle    INTEGER PRIMARY KEY,
        compte_id   INTEGER NOT NULL UNIQUE REFERENCES comptes(id) ON DELETE CASCADE,
        nom         TEXT NOT NULL,
        maison      TEXT,
        cible       TEXT,
        fin         BIGINT NOT NULL DEFAULT 0
      );
      CREATE TABLE IF NOT EXISTS etages (
        etage       INTEGER PRIMARY KEY,
        compte_id   INTEGER NOT NULL REFERENCES comptes(id) ON DELETE CASCADE,
        nom         TEXT NOT NULL,
        paye        BIGINT NOT NULL
      );
    `);
  }

  async compter() {
    const r = await this.pool.query("SELECT COUNT(*) AS n FROM comptes WHERE NOT est_admin");
    return Number(r.rows[0].n);
  }

  async trouverParCle(cle) {
    const r = await this.pool.query("SELECT * FROM comptes WHERE cle = $1", [cle]);
    return versCompte(r.rows[0]);
  }

  async trouverParJeton(empreinte) {
    const r = await this.pool.query("SELECT * FROM comptes WHERE jeton_hash = $1", [empreinte]);
    return versCompte(r.rows[0]);
  }

  async creer({ cle, nom, mdpHash, jetonHash, estAdmin, maintenant, parcelle = null }) {
    const r = await this.pool.query(
      `INSERT INTO comptes (cle, nom, mdp_hash, jeton_hash, est_admin, cree, activite, parcelle)
       VALUES ($1, $2, $3, $4, $5, $6, $6, $7) RETURNING *`,
      [cle, nom, mdpHash, jetonHash, !!estAdmin, maintenant, parcelle],
    );
    return versCompte(r.rows[0]);
  }

  async lister() {
    const r = await this.pool.query("SELECT * FROM comptes ORDER BY id");
    return r.rows.map(versCompte);
  }

  async majParcelle(id, parcelle) {
    await this.pool.query("UPDATE comptes SET parcelle = $2 WHERE id = $1", [id, parcelle]);
  }

  async majEcole(id, ecole) {
    await this.pool.query("UPDATE comptes SET ecole = $2 WHERE id = $1", [id, ecole]);
  }

  async majAdmin(id, estAdmin) {
    await this.pool.query("UPDATE comptes SET est_admin = $2 WHERE id = $1", [id, !!estAdmin]);
  }

  // Ordres de l'administrateur (argent, école) en attente de livraison à un joueur absent.
  async ajouterOrdre(id, ordre) {
    await this.pool.query(
      "UPDATE comptes SET ordres = (ordres::jsonb || $2::jsonb)::text WHERE id = $1",
      [id, JSON.stringify([ordre])],
    );
  }

  // Renvoie les ordres en attente et les efface (ils ne sont livrés qu'une fois).
  async prendreOrdres(id) {
    const r = await this.pool.query(
      `WITH ancien AS (SELECT ordres FROM comptes WHERE id = $1 FOR UPDATE)
       UPDATE comptes SET ordres = '[]' FROM ancien WHERE comptes.id = $1 RETURNING ancien.ordres AS ordres`,
      [id],
    );
    try {
      const ordres = JSON.parse(r.rows[0]?.ordres ?? "[]");
      return Array.isArray(ordres) ? ordres : [];
    } catch {
      return [];
    }
  }

  async majJeton(id, jetonHash) {
    await this.pool.query("UPDATE comptes SET jeton_hash = $2 WHERE id = $1", [id, jetonHash]);
  }

  async majActivite(id, t) {
    await this.pool.query("UPDATE comptes SET activite = $2 WHERE id = $1", [id, t]);
  }

  async lireSauvegarde(id) {
    const r = await this.pool.query("SELECT donnees, maj FROM sauvegardes WHERE compte_id = $1", [id]);
    return r.rows[0] ? { donnees: r.rows[0].donnees, maj: Number(r.rows[0].maj) } : null;
  }

  async ecrireSauvegarde(id, donnees, t) {
    await this.pool.query(
      `INSERT INTO sauvegardes (compte_id, donnees, maj) VALUES ($1, $2, $3)
       ON CONFLICT (compte_id) DO UPDATE SET donnees = EXCLUDED.donnees, maj = EXCLUDED.maj`,
      [id, donnees, t],
    );
  }

  async supprimerInactifs(avantT) {
    const r = await this.pool.query("DELETE FROM comptes WHERE NOT est_admin AND activite < $1 RETURNING nom", [avantT]);
    return r.rows.map((l) => l.nom);
  }

  async supprimer(id) {
    await this.pool.query("DELETE FROM comptes WHERE id = $1", [id]);
  }

  // Meilleur tour d'un joueur sur un circuit : ne garde que le meilleur. Renvoie vrai si c'est un nouveau record personnel.
  async ameliorerRecord(circuit, idCompte, nom, temps) {
    const r = await this.pool.query(
      `INSERT INTO records (circuit, compte_id, nom, temps) VALUES ($1, $2, $3, $4)
       ON CONFLICT (circuit, compte_id) DO UPDATE SET temps = EXCLUDED.temps, nom = EXCLUDED.nom WHERE records.temps > EXCLUDED.temps
       RETURNING 1`,
      [circuit, idCompte, nom, temps],
    );
    return r.rowCount > 0;
  }

  // Les n meilleurs temps d'un circuit : [{ nom, temps }], du plus rapide au plus lent.
  async meilleursTemps(circuit, n) {
    const r = await this.pool.query("SELECT nom, temps FROM records WHERE circuit = $1 ORDER BY temps ASC LIMIT $2", [circuit, n]);
    return r.rows.map((l) => ({ nom: l.nom, temps: Number(l.temps) }));
  }

  // Les parcelles de maison achetées.
  async listerMaisons() {
    const r = await this.pool.query("SELECT parcelle, compte_id, nom, maison, cible, fin FROM maisons ORDER BY parcelle");
    return r.rows.map((l) => ({ parcelle: l.parcelle, compteId: l.compte_id, nom: l.nom, maison: l.maison, cible: l.cible, fin: Number(l.fin) }));
  }

  // Achète une parcelle libre pour un compte qui n'en a pas (les contraintes de la table refusent le reste).
  async acheterParcelle(parcelle, compteId, nom) {
    const r = await this.pool.query(
      "INSERT INTO maisons (parcelle, compte_id, nom) VALUES ($1, $2, $3) ON CONFLICT DO NOTHING RETURNING 1",
      [parcelle, compteId, nom],
    );
    return r.rowCount > 0;
  }

  // Démolit la maison du compte et lance le chantier de « cible » (terminé à « fin »).
  async lancerChantier(compteId, cible, fin) {
    await this.pool.query("UPDATE maisons SET maison = NULL, cible = $2, fin = $3 WHERE compte_id = $1", [compteId, cible, fin]);
  }

  // Les étages occupés de la tour du casino.
  async listerEtages() {
    const r = await this.pool.query("SELECT etage, compte_id, nom, paye FROM etages ORDER BY etage");
    return r.rows.map((l) => ({ etage: l.etage, compteId: l.compte_id, nom: l.nom, paye: Number(l.paye) }));
  }

  // Change le propriétaire d'un étage, seulement si « ancienPaye » est toujours le bon (0 = libre).
  async acheterEtage(etage, compteId, nom, ancienPaye, paye) {
    const r = ancienPaye > 0
      ? await this.pool.query("UPDATE etages SET compte_id = $2, nom = $3, paye = $4 WHERE etage = $1 AND paye = $5 RETURNING 1", [etage, compteId, nom, paye, ancienPaye])
      : await this.pool.query("INSERT INTO etages (etage, compte_id, nom, paye) VALUES ($1, $2, $3, $4) ON CONFLICT DO NOTHING RETURNING 1", [etage, compteId, nom, paye]);
    return r.rowCount > 0;
  }

  async fermer() {
    await this.pool.end();
  }
}
