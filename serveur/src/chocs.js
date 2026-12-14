// Chocs entre véhicules : le jeu qui détecte le choc le signale ; le serveur vérifie que les deux véhicules sont bien
// là, puis montre l'explosion à tous. Chaque jeu ne détruit que ses propres véhicules.

// Distance maximale entre le point du choc et un véhicule en cause (le gros porteur fait 104 m de long).
export const PORTEE_M = 90;
// Un joueur, ou une paire de joueurs, ne signale pas deux chocs coup sur coup (les deux jeux voient le même).
export const INTERVALLE_MIN_MS = 3000;

const fini = (v) => typeof v === "number" && Number.isFinite(v);

export class Chocs {
  constructor() {
    this.dernier = new Map(); // « id » ou « id-id » -> date du dernier choc
  }

  // presence : voir presence.js. cibleId : le joueur percuté, ou null si le joueur a heurté l'un de ses propres
  // véhicules. Renvoie vrai si l'explosion doit être montrée.
  signaler(presence, id, cibleId, m, maintenant = Date.now()) {
    if (![m.x, m.y, m.z].every(fini) || typeof m.v !== "string" || !/^[a-z0-9_]{1,24}$/.test(m.v)) return false;
    const pres = (x, z) => Math.hypot(x - m.x, z - m.z) <= PORTEE_M;
    const moi = presence.joueurs.get(id);
    if (!moi || moi.v === "" || !pres(moi.x, moi.z)) return false;
    if (cibleId != null) {
      if (cibleId === id) return false;
      const lui = presence.joueurs.get(cibleId);
      const conduit = lui && lui.v === m.v && pres(lui.x, lui.z);
      const gare = presence.vehicules.get(cibleId)?.liste.some((e) => e[0] === m.v && pres(e[1], e[3]));
      if (!conduit && !gare) return false;
    }
    const cles = [String(id)];
    if (cibleId != null) cles.push([id, cibleId].sort().join("-"));
    if (cles.some((c) => maintenant - (this.dernier.get(c) ?? -Infinity) < INTERVALLE_MIN_MS)) return false;
    for (const c of cles) this.dernier.set(c, maintenant);
    return true;
  }
}
