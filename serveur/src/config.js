// Réglages du serveur : tout vient de variables d'environnement (jamais de secret dans le dépôt).

import { readFileSync } from "node:fs";

const JOUR_MS = 24 * 60 * 60 * 1000;

// Version du jeu que ce serveur accepte : celle de package.json, qui doit être égale à config/version du jeu
// (un test le vérifie). Un client d'une autre version est déconnecté et invité à recharger la page.
export const VERSION_JEU = JSON.parse(readFileSync(new URL("../package.json", import.meta.url), "utf8")).version;

export function lireConfig(env = process.env) {
  return {
    port: Number(env.PORT ?? 8787),
    versionJeu: env.VERSION_JEU ?? VERSION_JEU,
    // Sans DATABASE_URL, on garde tout en mémoire (essais en local, tests) : rien n'est conservé.
    urlBase: env.DATABASE_URL ?? "",
    // Code à donner aux joueurs pour créer un compte. Vide = inscriptions fermées.
    codeInvitation: env.CODE_INVITATION ?? "",
    // Nom du compte administrateur (un compte normal, créé comme les autres). Vide = pas d'admin.
    adminNom: env.ADMIN_NOM ?? "",
    // Réglages de la course (délais, tours) : ceux de courses.js, sauf dans les essais qui les raccourcissent.
    course: reglagesCourse(env),
    // Durée de la protection d'arrivée (ms) : 10 s, sauf dans les essais qui la suppriment pour tester les coups.
    pvpProtectionMs: env.PVP_PROTECTION_MS !== undefined ? Math.max(Number(env.PVP_PROTECTION_MS) || 0, 0) : undefined,
    maxComptes: Number(env.MAX_COMPTES ?? 10),
    inactiviteMs: Number(env.INACTIVITE_JOURS ?? 14) * JOUR_MS,
    // Taille maximale d'une sauvegarde (octets) et d'un message WebSocket.
    tailleMaxSauvegarde: 512 * 1024,
    // Anti-force brute : tentatives ratées tolérées par fenêtre.
    tentativesMax: Number(env.TENTATIVES_MAX ?? 5),
    fenetreTentativesMs: Number(env.FENETRE_TENTATIVES_S ?? 600) * 1000,
    // Intervalle de la purge des comptes inactifs.
    purgeMs: 60 * 60 * 1000,
    // Écriture de l'activité en base au plus une fois par minute et par compte.
    activiteMinMs: 60 * 1000,
  };
}

// Délais de la course raccourcis par des variables d'environnement (essais seulement) ; absentes : valeurs de courses.js.
function reglagesCourse(env) {
  const noms = { attenteMs: "COURSE_ATTENTE_S", delaiDepartMs: "COURSE_FEUX_S", tempsMinTourMs: "COURSE_TOUR_MIN_S", finMs: "COURSE_FIN_S" };
  const r = {};
  for (const [cle, variable] of Object.entries(noms)) {
    if (env[variable] !== undefined && env[variable] !== "") r[cle] = Number(env[variable]) * 1000;
  }
  return r;
}
