// Limiteur de tentatives ratées (anti force brute), par clé (adresse IP ou nom de compte).

export class Limiteur {
  constructor(maximum, fenetreMs, horloge = () => Date.now()) {
    this.maximum = maximum;
    this.fenetreMs = fenetreMs;
    this.horloge = horloge;
    this.echecs = new Map(); // clé -> dates des échecs récents
  }

  _recents(cle) {
    const limite = this.horloge() - this.fenetreMs;
    const liste = (this.echecs.get(cle) ?? []).filter((t) => t > limite);
    if (liste.length > 0) this.echecs.set(cle, liste);
    else this.echecs.delete(cle);
    return liste;
  }

  // Vrai si la clé a épuisé ses tentatives.
  bloque(cle) {
    return this._recents(cle).length >= this.maximum;
  }

  echec(cle) {
    const liste = this._recents(cle);
    liste.push(this.horloge());
    this.echecs.set(cle, liste);
  }

  succes(cle) {
    this.echecs.delete(cle);
  }
}
