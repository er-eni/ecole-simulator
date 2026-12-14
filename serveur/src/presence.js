// Présence en ligne : où sont les joueurs connectés sur la carte partagée.
// Logique pure (sans réseau) : le serveur envoie régulièrement l'instantané à tous.
//
// Un joueur est décrit par { nom, parcelle, x, y, z, r, v, o } :
//   (x, y, z) est la position dans le MONDE : une carte ronde dont le centre (le quartier commun) est en (0, 0),
//   les parcelles étant sur un cercle de 160 m autour ; r est le cap en radians (dans le monde), v l'id de la
//   voiture conduite ("" à pied), o ce qu'il tient ou chevauche (arme, canne, trottinette, chariot ou "").
//   a (facultatif) : à bord de l'avion de transport d'un joueur, [son nom, x, y, z] dans le repère de l'avion.

// Limites du monde (mètres) : au-delà, la position est refusée (client truqué ou erreur).
// La carte fait 640 m de rayon (l'aéroport est à l'est) et les aéronefs volent jusqu'à 320 m d'altitude.
const X_MIN = -700;
const X_MAX = 700;
const Y_MIN = -10;
const Y_MAX = 340;
const Z_MIN = -700;
const Z_MAX = 700;

// Véhicules laissés dans le monde (un par modèle : 9 aéronefs et quelques voitures).
export const VEHICULES_MAX = 4; // comme Equilibrage.VEHICULES_SORTIS_MAX (un test le vérifie)

function nombre(v) {
  return typeof v === "number" && Number.isFinite(v);
}

// La place à bord d'un avion de transport, ou null.
function aBord(a) {
  if (!Array.isArray(a) || a.length !== 4) return null;
  const [nom, x, y, z] = a;
  if (typeof nom !== "string" || nom.length < 1 || nom.length > 24) return null;
  if (![x, y, z].every((v) => nombre(v) && Math.abs(v) <= 20)) return null;
  return [nom, x, y, z];
}

function dansLeMonde(x, y, z) {
  return x >= X_MIN && x <= X_MAX && y >= Y_MIN && y <= Y_MAX && z >= Z_MIN && z <= Z_MAX;
}

export class Presence {
  constructor() {
    this.joueurs = new Map(); // id du compte -> joueur
    this.sale = false; // vrai si l'instantané a changé depuis le dernier envoi
    this.vehicules = new Map(); // id du compte -> { nom, liste: [[v, x, y, z, r], ...] }
    this.vehiculesSales = false;
  }

  // Remplace la liste des véhicules à l'arrêt d'un joueur. Les entrées invalides sont ignorées.
  garer(compte, m) {
    if (compte.parcelle == null || !Array.isArray(m.l) || m.l.length > VEHICULES_MAX) return false;
    const liste = [];
    for (const e of m.l) {
      if (!Array.isArray(e)) continue;
      const [v, x, y, z, r] = e;
      if (typeof v !== "string" || !/^[a-z0-9_]{1,24}$/.test(v)) continue;
      if (![x, y, z, r].every(nombre) || !dansLeMonde(x, y, z)) continue;
      liste.push([v, Math.round(x * 100) / 100, Math.round(y * 10) / 10, Math.round(z * 100) / 100, Math.round((r % (2 * Math.PI)) * 100) / 100]);
    }
    const avant = this.vehicules.get(compte.id);
    if (liste.length === 0) {
      if (this.vehicules.delete(compte.id)) this.vehiculesSales = true;
    } else if (!avant || JSON.stringify(avant.liste) !== JSON.stringify(liste)) {
      this.vehicules.set(compte.id, { nom: compte.nom, liste });
      this.vehiculesSales = true;
    }
    return true;
  }

  // Message des véhicules à l'arrêt de tous les joueurs : j = [[nom, [[v, x, y, z, r], ...]], ...].
  instantaneVehicules() {
    this.vehiculesSales = false;
    return this.instantaneVehiculesSansRaz();
  }

  // Pour un nouvel arrivant : sans annuler la diffusion en attente.
  instantaneVehiculesSansRaz() {
    return { t: "vehicules", j: [...this.vehicules.values()].map((e) => [e.nom, e.liste]) };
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
      a: aBord(m.a),
    });
    this.sale = true;
    return true;
  }

  retirer(idCompte) {
    if (this.joueurs.delete(idCompte)) this.sale = true;
    if (this.vehicules.delete(idCompte)) this.vehiculesSales = true;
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
      j: [...this.joueurs.entries()].map(([id, j]) => {
        const ligne = [j.nom, j.parcelle, j.x, j.y, j.z, j.r, j.v, drapeaux(id), j.o];
        if (j.a) ligne.push(j.a);
        return ligne;
      }),
    };
  }
}