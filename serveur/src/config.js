// Réglages du serveur : tout vient de variables d'environnement (jamais de secret dans le dépôt).

const JOUR_MS = 24 * 60 * 60 * 1000;

export function lireConfig(env = process.env) {
  return {
    port: Number(env.PORT ?? 8787),
    // Sans DATABASE_URL, on garde tout en mémoire (essais en local, tests) : rien n'est conservé.
    urlBase: env.DATABASE_URL ?? "",
    // Code à donner aux joueurs pour créer un compte. Vide = inscriptions fermées.
    codeInvitation: env.CODE_INVITATION ?? "",
    // Nom du compte administrateur (un compte normal, créé comme les autres). Vide = pas d'admin.
    adminNom: env.ADMIN_NOM ?? "",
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
