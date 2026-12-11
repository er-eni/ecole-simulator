// Défis et parties de pétanque à deux. Le serveur ne simule rien : il fait passer les coups d'un joueur
// à l'autre, retient qui joue contre qui, et valide le résultat (les deux joueurs doivent s'accorder).
// Logique pure, sans réseau : voir test/duels.test.js.

import { ErreurJeu } from "./service.js";

export const DUREE_DEFI_MS = 30_000;
export const MISE_MAX = 1e9;

export function miseValide(m) {
  return typeof m === "number" && Number.isInteger(m) && m >= 0 && m <= MISE_MAX;
}

function nombre(v, min, max) {
  return typeof v === "number" && Number.isFinite(v) && v >= min && v <= max;
}

// Coup de pétanque : { angle, puissance, tir }. Renvoie le coup nettoyé, ou null.
export function normaliserCoup(c) {
  if (c === null || typeof c !== "object") return null;
  if (!nombre(c.angle, -4, 4) || !nombre(c.puissance, 0, 1) || typeof c.tir !== "boolean") return null;
  return { angle: Math.round(c.angle * 1e5) / 1e5, puissance: Math.round(c.puissance * 1e5) / 1e5, tir: c.tir };
}

// État des boules à la fin d'un coup : [[équipe -1|0|1, x, y, morte 0|1], ...] (12 boules au plus).
export function normaliserEtat(boules) {
  if (!Array.isArray(boules) || boules.length === 0 || boules.length > 12) return null;
  const resultat = [];
  for (const b of boules) {
    if (!Array.isArray(b) || b.length !== 4) return null;
    const [equipe, x, y, morte] = b;
    if (![-1, 0, 1].includes(equipe) || !nombre(x, -50, 50) || !nombre(y, -50, 50) || ![0, 1].includes(morte)) return null;
    resultat.push([equipe, Math.round(x * 1e4) / 1e4, Math.round(y * 1e4) / 1e4, morte]);
  }
  return resultat;
}

export class Duels {
  constructor(horloge = () => Date.now()) {
    this.horloge = horloge;
    this.defis = new Map(); // id du défieur -> { de: compte, versId, mise, expire }
    this.parties = new Set();
    this.deJoueur = new Map(); // id du compte -> partie
  }

  enPartie(id) {
    return this.deJoueur.has(id);
  }

  // `de` défie le compte `vers` (déjà trouvé en ligne par l'appelant). Un seul défi à la fois par joueur.
  defier(de, vers, mise) {
    if (de.id === vers.id) throw new ErreurJeu("format");
    if (!miseValide(mise)) throw new ErreurJeu("format");
    if (this.enPartie(de.id) || this.enPartie(vers.id)) throw new ErreurJeu("occupe");
    this.defis.set(de.id, { de, versId: vers.id, mise, expire: this.horloge() + DUREE_DEFI_MS });
  }

  // `cible` répond au défi de `deId`. Accepté : renvoie la partie { a, b, mise, graine, coups } (a = le défieur).
  repondre(cible, deId, accepte) {
    const defi = this.defis.get(deId);
    if (!defi || defi.versId !== cible.id) throw new ErreurJeu("defi_expire");
    this.defis.delete(deId);
    if (this.horloge() > defi.expire) throw new ErreurJeu("defi_expire");
    if (!accepte) return null;
    if (this.enPartie(defi.de.id) || this.enPartie(cible.id)) throw new ErreurJeu("occupe");
    const partie = {
      a: defi.de, b: cible, mise: defi.mise, graine: Math.floor(Math.random() * 1_000_000),
      coups: 0, rapports: new Map(), terminee: false,
    };
    this.parties.add(partie);
    this.deJoueur.set(partie.a.id, partie);
    this.deJoueur.set(partie.b.id, partie);
    // Les autres défis qui concernaient ces deux joueurs n'ont plus d'objet.
    for (const [id, d] of [...this.defis]) {
      if (id === partie.a.id || id === partie.b.id || d.versId === partie.a.id || d.versId === partie.b.id) this.defis.delete(id);
    }
    return partie;
  }

  _partieDe(id) {
    const partie = this.deJoueur.get(id);
    if (!partie) throw new ErreurJeu("pas_de_partie");
    return partie;
  }

  adversaire(partie, id) {
    return partie.a.id === id ? partie.b : partie.a;
  }

  // Un coup est joué : renvoie le compte de l'adversaire, à qui le transmettre.
  coup(id) {
    const partie = this._partieDe(id);
    partie.coups++;
    return this.adversaire(partie, id);
  }

  // Passage de relais de l'état des boules : même destinataire, sans compter un coup de plus.
  relais(id) {
    return this.adversaire(this._partieDe(id), id);
  }

  // Un joueur annonce les scores de la partie. Renvoie null tant que l'autre n'a rien dit, sinon le verdict
  // { partie, gagnant: 0 (le défieur) | 1 | -1 (litige ou égalité), scores }.
  rapport(id, scores) {
    const partie = this._partieDe(id);
    if (!Array.isArray(scores) || scores.length !== 2 || !scores.every((s) => Number.isInteger(s) && s >= 0 && s <= 99)) {
      throw new ErreurJeu("format");
    }
    partie.rapports.set(id, scores);
    return partie.rapports.size === 2 ? this.verdict(partie) : null;
  }

  // Verdict d'après les rapports reçus (tous, ou le seul disponible si l'autre ne répond plus).
  verdict(partie) {
    const rapports = [...partie.rapports.values()];
    this.cloturer(partie);
    if (rapports.length === 0) return { partie, gagnant: -1, scores: [0, 0], annule: true };
    const [s0, s1] = rapports[0];
    const accord = rapports.every((r) => r[0] === s0 && r[1] === s1);
    const gagnant = !accord || s0 === s1 ? -1 : s0 > s1 ? 0 : 1;
    return { partie, gagnant, scores: [s0, s1], litige: !accord };
  }

  // Un joueur quitte (volontairement ou coupé). Renvoie { partie, adversaire, annule } ou null s'il n'était pas en partie.
  // Avant le premier coup, la partie est simplement annulée (chacun récupère sa mise) ; après, le fuyard perd.
  quitter(id) {
    const partie = this.deJoueur.get(id);
    this.annulerDefis(id);
    if (!partie) return null;
    this.cloturer(partie);
    return { partie, adversaire: this.adversaire(partie, id), annule: partie.coups === 0, gagnant: partie.a.id === id ? 1 : 0 };
  }

  cloturer(partie) {
    partie.terminee = true;
    this.parties.delete(partie);
    this.deJoueur.delete(partie.a.id);
    this.deJoueur.delete(partie.b.id);
  }

  // Retire les défis lancés par ce joueur ; renvoie ceux qui visaient quelqu'un, pour prévenir les destinataires.
  annulerDefis(id) {
    const retires = [];
    const defi = this.defis.get(id);
    if (defi) {
      retires.push(defi);
      this.defis.delete(id);
    }
    for (const [deId, d] of [...this.defis]) {
      if (d.versId === id) this.defis.delete(deId);
    }
    return retires;
  }
}
