// Le téléphone : messages entre joueurs et « contrats » (blocus, tueur à gages, pizzas, faux contrôleur, paparazzi,
// dépanneur). Le serveur ne simule rien : il vérifie que la demande est raisonnable (limites anti-harcèlement)
// puis prévient la cible, dont le jeu joue la scène. Logique pure : voir test/telephone.test.js.

export const SMS_MAX = 120;
export const SMS_INTERVALLE_MS = 1_000;
// Même valeur que pvp.js : au-delà, ce sont les écoles (à l'abri de tout).
export const RAYON_LIBRE_M = 151;

// Durée pendant laquelle un contrat compte comme « en cours » sur sa cible (un seul à la fois par type).
export const CONTRATS = {
  blocus: { dureeMs: 240_000 },
  tueur: { dureeMs: 120_000, horsEcole: true },
  pizza: { dureeMs: 60_000 },
  controleur: { dureeMs: 90_000 },
  paparazzi: { dureeMs: 120_000 },
  depanneur: { dureeMs: 45_000 },
};
// Un joueur ne peut passer qu'un contrat toutes les 25 s ; une même cible n'en reçoit qu'un toutes les 15 s.
export const CONTRAT_INTERVALLE_MS = 25_000;
export const CIBLE_INTERVALLE_MS = 15_000;

// Retire les caractères de contrôle et les espaces en trop ; renvoie "" si le texte est inutilisable.
export function nettoyerSms(texte) {
  if (typeof texte !== "string") return "";
  // eslint-disable-next-line no-control-regex
  return texte.replace(/[\u0000-\u001f\u007f]/g, " ").replace(/\s+/g, " ").trim().slice(0, SMS_MAX);
}

export class Telephone {
  constructor() {
    this.dernierSms = new Map(); // id -> date
    this.dernierContrat = new Map(); // id de l'émetteur -> date
    this.dernierSurCible = new Map(); // id de la cible -> date
    this.enCours = new Map(); // `${cible}:${type}` -> fin
  }

  // Renvoie { ok: true, texte } ou { ok: false, raison }.
  sms({ de, a, texte, maintenant = Date.now() }) {
    const propre = nettoyerSms(texte);
    if (propre === "" || de === a) return { ok: false, raison: "format" };
    if (maintenant - (this.dernierSms.get(de) ?? -Infinity) < SMS_INTERVALLE_MS) return { ok: false, raison: "trop_rapide" };
    this.dernierSms.set(de, maintenant);
    return { ok: true, texte: propre };
  }

  // « etat » : { enEcole, protege } de la cible d'après le serveur.
  contrat({ de, cible, type, etat = {}, maintenant = Date.now() }) {
    const regle = CONTRATS[type];
    if (!regle || de === cible) return { ok: false, raison: "format" };
    if (maintenant - (this.dernierContrat.get(de) ?? -Infinity) < CONTRAT_INTERVALLE_MS) return { ok: false, raison: "trop_rapide" };
    if (maintenant - (this.dernierSurCible.get(cible) ?? -Infinity) < CIBLE_INTERVALLE_MS) return { ok: false, raison: "cible_occupee" };
    if ((this.enCours.get(`${cible}:${type}`) ?? 0) > maintenant) return { ok: false, raison: "deja" };
    if (regle.horsEcole && (etat.enEcole || etat.protege)) return { ok: false, raison: "protege" };
    this.dernierContrat.set(de, maintenant);
    this.dernierSurCible.set(cible, maintenant);
    this.enCours.set(`${cible}:${type}`, maintenant + regle.dureeMs);
    return { ok: true, dureeMs: regle.dureeMs };
  }

  // Un contrat réglé (blocus levé, par exemple) : on peut en commander un autre du même type.
  terminer(cible, type) {
    this.enCours.delete(`${cible}:${type}`);
  }

  oublier(id) {
    this.dernierSms.delete(id);
    this.dernierContrat.delete(id);
    this.dernierSurCible.delete(id);
    for (const cle of [...this.enCours.keys()]) if (cle.startsWith(`${id}:`)) this.enCours.delete(cle);
  }
}
