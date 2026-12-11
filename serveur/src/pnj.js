// Les passants de la carte ronde, partagés par tous les joueurs. Leurs allées et venues sont calculées par chaque
// jeu à partir de l'heure du serveur (même parcours pour tout le monde, voir core/parcours_pnj.gd) : le serveur ne
// retient que ceux qui ont été renversés, et pour combien de temps. Logique pure : voir test/pnj.test.js.

export const PNJ_NOMBRE = 40;
// Durée pendant laquelle un passant renversé reste à terre avant que « quelqu'un d'autre arrive » à sa place.
export const PNJ_MORT_MS = 90_000;

export class PnjMonde {
  constructor(nombre = PNJ_NOMBRE, dureeMs = PNJ_MORT_MS) {
    this.nombre = nombre;
    this.dureeMs = dureeMs;
    this.morts = new Map(); // numéro -> date de la mort
  }

  valide(id) {
    return Number.isInteger(id) && id >= 0 && id < this.nombre;
  }

  _purger(maintenant) {
    for (const [id, ts] of this.morts) if (maintenant - ts >= this.dureeMs) this.morts.delete(id);
  }

  // Renverse le passant n° id. Renvoie faux s'il n'existe pas ou s'il est déjà à terre (un autre joueur l'a eu avant).
  renverser(id, maintenant = Date.now()) {
    if (!this.valide(id)) return false;
    this._purger(maintenant);
    if (this.morts.has(id)) return false;
    this.morts.set(id, maintenant);
    return true;
  }

  // Les passants à terre : [[numéro, date de la mort], ...].
  etat(maintenant = Date.now()) {
    this._purger(maintenant);
    return [...this.morts];
  }
}