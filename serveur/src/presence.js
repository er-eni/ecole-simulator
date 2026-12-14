// Présence en ligne : où sont les joueurs connectés sur la carte partagée.
// Logique pure (sans réseau) : le serveur envoie régulièrement l'instantané à tous.
//
// Un joueur est décrit par { nom, parcelle, x, y, z, r, v, o } :
//   (x, y, z) est la position dans le MONDE : une carte ronde dont le centre (le quartier commun) est en (0, 0),
//   les parcelles étant sur un cercle de 160 m autour ; r est le cap en radians (dans le monde), v l'id de la
//   voiture conduite ("" à pied), o ce qu'il tient ou chevauche (arme, canne, trottinette, chariot ou "").

// Limites du monde (mètres) : au-delà, la position est refusée (client truqué ou erreur).
// La carte fait 640 m de rayon (l'aéroport est à l'est) et les aéronefs volent jusqu'à 320 m d'altitude.
const X_MIN = -700;
const X_MAX = 700;
const Y_MIN = -10;
const Y_MAX = 340;
const Z_MIN = -700;
const Z_MAX = 700;

function nombre(v) {
  return typeof v === "number" && Number.isFinite(v);
}

export class Presence {
  constructor() {
    this.joueurs = new Map(); // id du compte -> joueur
    this.sale = false; // vrai si l'instantané a changé depuis le dernier envoi
  }

  // Met à jour la position d'un joueur. Renvoie faux (et ne change rien) si le message est invalide.
  placer(compte, m) {
    if (compte.parcelle == null) return false;
    if (!nombre(m.x) || !nombre(m.y) || !nombre(m.z) || !nombre(m.r)) return false;
    if (m.x < X_MIN || m.x > X_MAX || m.y < Y_MIN || m.y > Y_MAX || m.z < Z_MIN || m.z > Z_MAX) return false;
    const v = typeof m.v === "string" && /^[a-z0-9_]{0,24}$/.test(m.v) ? m.v : "";
    const o = typeof m.o === "string" && /^[a-z0-9_]{0,24}$/.test(m.o) ? m.o : "";
    this.joueurs.set(compte.id, {
      nom: compte.nom,
      parcelle: compte.parcelle,
      x: Math.round(m.x * 100) / 100,
      y: Math.round(m.y * 10) / 10,
      z: Math.round(m.z * 100) / 100,
      r: Math.round((m.r % (2 * Math.PI)) * 100) / 100,
      v,
      o,
    });
    this.sale = true;
    return true;
  }

  retirer(idCompte) {
    if (this.joueurs.delete(idCompte)) this.sale = true;
  }

  // Noms des joueurs connectés.
  enLigne() {
    return new Set([...this.joueurs.values()].map((j) => j.nom));
  }

  // Message prêt à envoyer à tous ; tableaux courts pour économiser la bande passante.
  // « drapeaux » : (id du compte) -> entier (1 : assommé, 2 : protégé), ajouté en dernière colonne.
  instantane(drapeaux = () => 0) {
    this.sale = false;
    return {
      t: "joueurs",
      j: [...this.joueurs.entries()].map(([id, j]) => [j.nom, j.parcelle, j.x, j.y, j.z, j.r, j.v, drapeaux(id), j.o]),
    };
  }
}