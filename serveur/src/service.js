// Règles des comptes : inscription, connexion, reprise de session, sauvegarde, purge.
// Aucune connaissance du réseau ici : le service est testé directement (voir test/service.test.js).

import { createHash, timingSafeEqual } from "node:crypto";
import { hacher, verifier, nouveauJeton, empreinteJeton } from "./mots_de_passe.js";
import { nomValide, mdpValide, cleNom } from "./validation.js";
import { Limiteur } from "./limiteur.js";

// Erreur « normale » du jeu : le code est envoyé au client, qui affiche le texte en français.
export class ErreurJeu extends Error {
  constructor(code) {
    super(code);
    this.code = code;
  }
}

// Ordre de l'administrateur à un joueur : { type: "argent", montant } ou { type: "ecole", ecole }.
// Renvoie l'ordre nettoyé, ou null s'il est invalide (le client ne se fie jamais à autre chose).
export function normaliserOrdre(ordre) {
  if (ordre === null || typeof ordre !== "object") return null;
  if (ordre.type === "argent") {
    const m = ordre.montant;
    if (typeof m !== "number" || !Number.isFinite(m) || Math.round(m) === 0 || Math.abs(m) > 1e12) return null;
    return { type: "argent", montant: Math.round(m) };
  }
  if (ordre.type === "ecole" && typeof ordre.ecole === "string" && /^[a-z]{1,20}$/.test(ordre.ecole)) {
    return { type: "ecole", ecole: ordre.ecole };
  }
  return null;
}

function memeTexte(a, b) {
  const ha = createHash("sha256").update(String(a)).digest();
  const hb = createHash("sha256").update(String(b)).digest();
  return timingSafeEqual(ha, hb);
}

// Ne garde d'une école sauvegardée que ce qui se voit, en bornant chaque liste (la sauvegarde vient d'un client).
function etatVisible(m) {
  const liste = (v, max) => (Array.isArray(v) ? v.slice(0, max) : []);
  const nombre = (v) => (Number.isFinite(v) ? v : 0);
  const employes = {};
  if (m?.employes?.secretaire) employes.secretaire = { niveau: nombre(m.employes.secretaire.niveau) };
  return {
    postes_installes: liste(m?.postes_installes, 200).map((v) => v === true),
    salles_debloquees: liste(m?.salles_debloquees, 20).map((v) => v === true),
    eleves: liste(m?.eleves, 200).map((e) => ({ id: nombre(e?.id), poste: nombre(e?.poste), xp: nombre(e?.xp) })),
    sessions: liste(m?.sessions, 20).map(nombre),
    confort: liste(m?.confort, 20).filter((v) => typeof v === "string").map((v) => v.slice(0, 32)),
    niveau_cours: nombre(m?.niveau_cours),
    profs: nombre(m?.profs),
    agent_niveau: nombre(m?.agent_niveau),
    employes,
  };
}
// Le lac derrière l'école est débloqué par un boost de renaissance : les voisins doivent le voir.
function aLeLac(etat) {
  return Number(etat?.renaissance?.boosts?.lac) > 0;
}

export class Service {
  constructor(stockage, config, horloge = () => Date.now()) {
    this.stockage = stockage;
    this.config = config;
    this.horloge = horloge;
    this.limiteurIp = new Limiteur(config.tentativesMax, config.fenetreTentativesMs, horloge);
    this.limiteurNom = new Limiteur(config.tentativesMax, config.fenetreTentativesMs, horloge);
    this._verrou = Promise.resolve();
    this._fauxHash = null;
  }

  // Un seul créateur de compte à la fois, pour que la limite de comptes soit exacte.
  _exclusif(travail) {
    const suite = this._verrou.then(travail, travail);
    this._verrou = suite.catch(() => {});
    return suite;
  }

  // Supprime les comptes inactifs depuis trop longtemps (aussi appelée avant chaque connexion :
  // un serveur endormi n'a pas pu faire sa purge horaire).
  async purger() {
    return this.stockage.supprimerInactifs(this.horloge() - this.config.inactiviteMs);
  }

  async inscription({ nom, mdp, code, ip }) {
    if (this.limiteurIp.bloque(ip)) throw new ErreurJeu("trop_de_tentatives");
    if (!nomValide(nom)) throw new ErreurJeu("nom_invalide");
    if (!mdpValide(mdp)) throw new ErreurJeu("mdp_invalide");
    if (!this.config.codeInvitation || typeof code !== "string" || !memeTexte(code, this.config.codeInvitation)) {
      this.limiteurIp.echec(ip);
      throw new ErreurJeu("code_invitation");
    }
    await this.purger();
    const mdpHash = await hacher(mdp);
    const jeton = nouveauJeton();
    return this._exclusif(async () => {
      if ((await this.stockage.compter()) >= this.config.maxComptes) throw new ErreurJeu("complet");
      if (await this.stockage.trouverParCle(cleNom(nom))) throw new ErreurJeu("nom_pris");
      const parcelle = await this._parcelleLibre();
      if (parcelle === null) throw new ErreurJeu("complet");
      let compte;
      try {
        compte = await this.stockage.creer({
          cle: cleNom(nom), nom, mdpHash, jetonHash: empreinteJeton(jeton), estAdmin: this._nomAdmin(cleNom(nom)),
          maintenant: this.horloge(), parcelle,
        });
      } catch (erreur) {
        if (erreur?.code === "23505") throw new ErreurJeu("nom_pris"); // doublon détecté par Postgres
        throw erreur;
      }
      return { compte, jeton, sauvegarde: null, ordres: [] };
    });
  }

  // Le compte dont le nom est ADMIN_NOM est l'administrateur : c'est le seul moyen de l'être.
  _nomAdmin(cle) {
    return this.config.adminNom !== "" && cle === cleNom(this.config.adminNom);
  }

  // Aligne le rôle enregistré sur ADMIN_NOM (promotion ou retrait si la variable a changé).
  async _synchroniserAdmin(compte) {
    const doitEtre = this._nomAdmin(compte.cle);
    if (!!compte.estAdmin !== doitEtre) {
      await this.stockage.majAdmin(compte.id, doitEtre);
      compte.estAdmin = doitEtre;
    }
  }

  async connexion({ nom, mdp, ip }) {
    const cle = typeof nom === "string" ? cleNom(nom) : "";
    if (this.limiteurIp.bloque(ip) || this.limiteurNom.bloque(cle)) throw new ErreurJeu("trop_de_tentatives");
    await this.purger();
    const compte = nomValide(nom) ? await this.stockage.trouverParCle(cle) : null;
    let ok = false;
    if (typeof mdp === "string" && mdp.length <= 256) {
      if (compte) {
        ok = await verifier(mdp, compte.mdpHash);
      } else {
        // Même durée de calcul qu'un vrai compte, pour ne pas révéler quels noms existent.
        this._fauxHash ??= await hacher("faux-mot-de-passe");
        await verifier(mdp, this._fauxHash);
      }
    }
    if (!ok) {
      this.limiteurIp.echec(ip);
      this.limiteurNom.echec(cle);
      throw new ErreurJeu("identifiants");
    }
    this.limiteurIp.succes(ip);
    this.limiteurNom.succes(cle);
    const jeton = nouveauJeton(); // un nouveau jeton coupe les autres sessions de ce compte
    await this.stockage.majJeton(compte.id, empreinteJeton(jeton));
    const maintenant = this.horloge();
    await this.stockage.majActivite(compte.id, maintenant);
    compte.activite = maintenant;
    await this._synchroniserAdmin(compte);
    await this.assurerParcelle(compte);
    return { compte, jeton, sauvegarde: await this.lireSauvegarde(compte.id), ordres: await this.stockage.prendreOrdres(compte.id) };
  }

  async reprise({ jeton, ip }) {
    if (this.limiteurIp.bloque(ip)) throw new ErreurJeu("trop_de_tentatives");
    await this.purger();
    const compte = typeof jeton === "string" && jeton.length <= 128 ? await this.stockage.trouverParJeton(empreinteJeton(jeton)) : null;
    if (!compte) {
      this.limiteurIp.echec(ip);
      throw new ErreurJeu("session_expiree");
    }
    const maintenant = this.horloge();
    await this.stockage.majActivite(compte.id, maintenant);
    compte.activite = maintenant;
    await this._synchroniserAdmin(compte);
    await this.assurerParcelle(compte);
    return { compte, jeton, sauvegarde: await this.lireSauvegarde(compte.id), ordres: await this.stockage.prendreOrdres(compte.id) };
  }

  // Première parcelle libre (0 à maxComptes - 1), ou null s'il n'en reste pas. À appeler sous verrou.
  async _parcelleLibre() {
    const prises = new Set((await this.stockage.lister()).map((c) => c.parcelle));
    for (let p = 0; p < this.config.maxComptes; p++) {
      if (!prises.has(p)) return p;
    }
    return null;
  }

  // Les comptes créés avant les parcelles (v0.14) en reçoivent une à leur prochaine connexion.
  async assurerParcelle(compte) {
    if (compte.parcelle != null) return;
    await this._exclusif(async () => {
      const parcelle = await this._parcelleLibre();
      if (parcelle === null) return;
      await this.stockage.majParcelle(compte.id, parcelle);
      compte.parcelle = parcelle;
    });
  }

  // Un panneau par parcelle occupée : [{ p, nom, ecole, lac }].
  async listerParcelles() {
    const comptes = (await this.stockage.lister()).filter((c) => c.parcelle != null);
    const liste = await Promise.all(
      comptes.map(async (c) => {
        const s = await this.lireSauvegarde(c.id);
        return { p: c.parcelle, nom: c.nom, ecole: c.ecole, lac: aLeLac(s?.donnees?.etat) };
      }),
    );
    return liste.sort((a, b) => a.p - b.p);
  }

  // Visite de l'école d'un autre joueur : ce qu'il faut pour la montrer comme la sienne (salles, postes, élèves,
  // personnel, décor). Lu dans sa dernière sauvegarde ; rien de personnel (ni argent ni statistiques).
  async visiteEcole(parcelle) {
    if (!Number.isInteger(parcelle) || parcelle < 0 || parcelle >= 10) throw new ErreurJeu("format");
    const comptes = await this.stockage.lister();
    const c = comptes.find((x) => x.parcelle === parcelle);
    if (!c) throw new ErreurJeu("parcelle_libre");
    const s = await this.lireSauvegarde(c.id);
    const ecole = c.ecole ?? "nantes";
    const ecoles = s?.donnees?.etat?.ecoles;
    const m = ecoles && typeof ecoles === "object" ? ecoles[ecole] : null;
    const theme = s?.donnees?.etat?.perso?.theme;
    return {
      p: parcelle,
      nom: c.nom,
      ecole,
      theme: typeof theme === "string" ? theme.slice(0, 32) : "classique",
      etat: etatVisible(m),
    };
  }
  async lireSauvegarde(idCompte) {
    const s = await this.stockage.lireSauvegarde(idCompte);
    if (!s) return null;
    try {
      return { donnees: JSON.parse(s.donnees), maj: s.maj };
    } catch {
      return null;
    }
  }

  // Enregistre la sauvegarde envoyée par le client. Renvoie la date serveur de l'écriture.
  async sauvegarder(compte, donnees) {
    if (donnees === null || typeof donnees !== "object" || Array.isArray(donnees)) throw new ErreurJeu("format");
    if (donnees.etat === null || typeof donnees.etat !== "object" || typeof donnees.version !== "number") throw new ErreurJeu("format");
    const texte = JSON.stringify(donnees);
    if (Buffer.byteLength(texte) > this.config.tailleMaxSauvegarde) throw new ErreurJeu("trop_gros");
    const maintenant = this.horloge();
    await this.stockage.ecrireSauvegarde(compte.id, texte, maintenant);
    // L'école actuelle (visible sur le panneau de la parcelle) est lue dans la sauvegarde.
    const ecole = donnees.etat.ecole_actuelle;
    if (typeof ecole === "string" && /^[a-z]{1,20}$/.test(ecole) && ecole !== compte.ecole) {
      await this.stockage.majEcole(compte.id, ecole);
      compte.ecole = ecole;
    }
    // Noté en mémoire pour prévenir les voisins quand le lac apparaît (voir serveur.js).
    compte.lac = aLeLac(donnees.etat);
    if (maintenant - compte.activite >= this.config.activiteMinMs) {
      await this.stockage.majActivite(compte.id, maintenant);
      compte.activite = maintenant;
    }
    return maintenant;
  }

  async supprimerCompte(compte) {
    await this.stockage.supprimer(compte.id);
  }

  // --- Actions de l'administrateur : toutes vérifiées ici, jamais côté client ---

  _exigerAdmin(admin) {
    if (!admin?.estAdmin) throw new ErreurJeu("interdit");
  }

  async _cible(nom) {
    if (!nomValide(nom)) throw new ErreurJeu("format");
    const cible = await this.stockage.trouverParCle(cleNom(nom));
    if (!cible) throw new ErreurJeu("inconnu");
    return cible;
  }

  // Tous les comptes : [{ nom, parcelle, ecole, admin, cree, activite }].
  async adminJoueurs(admin) {
    this._exigerAdmin(admin);
    return (await this.stockage.lister())
      .sort((a, b) => a.id - b.id)
      .map((c) => ({ nom: c.nom, parcelle: c.parcelle, ecole: c.ecole, admin: !!c.estAdmin, cree: c.cree, activite: c.activite }));
  }

  // Valide un ordre (argent, école) pour un joueur ; renvoie { cible, ordre }. La livraison est à la charge de l'appelant.
  async adminOrdre(admin, nom, ordre) {
    this._exigerAdmin(admin);
    const propre = normaliserOrdre(ordre);
    if (propre === null) throw new ErreurJeu("format");
    return { cible: await this._cible(nom), ordre: propre };
  }

  // Garde un ordre pour un joueur absent : il le recevra à sa prochaine connexion.
  async garderOrdre(cible, ordre) {
    await this.stockage.ajouterOrdre(cible.id, ordre);
  }

  // Supprime le compte d'un joueur (jamais le sien, jamais un autre administrateur).
  async adminSupprimer(admin, nom) {
    this._exigerAdmin(admin);
    const cible = await this._cible(nom);
    if (cible.id === admin.id || cible.estAdmin) throw new ErreurJeu("interdit");
    await this.stockage.supprimer(cible.id);
    return cible;
  }
}
