// Le fil de discussion LinkedIn (la messagerie de l'ordinateur du directeur) : un seul fil pour tous les joueurs.
// Logique pure (sans réseau) : le serveur relaie chaque message à tous et garde les derniers en mémoire,
// pour les montrer à celui qui se connecte. Le temps de recharge d'un post (150 s) reste côté jeu ; le serveur
// n'impose qu'un intervalle minimal anti-rafale.

export const TEXTE_MAX = 200;
export const HISTORIQUE_MAX = 50;
export const INTERVALLE_MIN_MS = 2_000;

// Texte propre : une seule ligne, sans caractères de contrôle, 1 à TEXTE_MAX caractères. null si inutilisable.
export function nettoyerTexte(texte) {
  if (typeof texte !== "string") return null;
  const propre = texte.replace(/[\u0000-\u001f\u007f]+/g, " ").replace(/\s+/g, " ").trim();
  if (propre === "") return null;
  return [...propre].slice(0, TEXTE_MAX).join("");
}

export class FilLinkedin {
  constructor(max = HISTORIQUE_MAX) {
    this.max = max;
    this.messages = [];
    this.dernier = new Map(); // id de compte -> date du dernier message
  }

  // Ajoute un message de ce compte. Renvoie le message, ou null si le texte est inutilisable ;
  // lève "trop_rapide" si le compte écrit trop vite.
  ajouter(compte, texte, maintenant = Date.now()) {
    const propre = nettoyerTexte(texte);
    if (propre === null) return null;
    const avant = this.dernier.get(compte.id) ?? 0;
    if (maintenant - avant < INTERVALLE_MIN_MS) return "trop_rapide";
    this.dernier.set(compte.id, maintenant);
    const message = { nom: compte.nom, texte: propre, ts: maintenant };
    this.messages.push(message);
    if (this.messages.length > this.max) this.messages.splice(0, this.messages.length - this.max);
    return message;
  }

  historique() {
    return this.messages.slice();
  }
}