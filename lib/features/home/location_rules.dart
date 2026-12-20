// Zone administrative DÉDUITE du pays et du code postal.
// Valeurs INDICATIVES et facultatives : jamais demandées à l'utilisateur,
// jamais affichées publiquement. Le serveur devra les recalculer à partir
// d'une base officielle (phase 3). Quand la déduction n'est pas fiable,
// on ne renvoie rien : aucune valeur n'est inventée.

class AdminArea {
  const AdminArea({this.region, this.department, this.province, this.canton});
  final String? region;
  final String? department; // France
  final String? province; // Belgique
  final String? canton; // Suisse, Luxembourg : pas déduit pour l'instant
}

AdminArea deriveAdminArea({
  required String countryCode,
  required String postalCode,
}) {
  final p = postalCode.trim();
  switch (countryCode) {
    case 'FR':
      return _frenchArea(p);
    case 'BE':
      return _belgianArea(p);
    default:
      // Suisse, Luxembourg, Monaco : rien n'est déduit.
      return const AdminArea();
  }
}

// ---------- Belgique : plages de codes postaux ----------
// Quelques communes font exception à ces plages.

AdminArea _belgianArea(String p) {
  if (!RegExp(r'^[1-9]\d{3}$').hasMatch(p)) return const AdminArea();
  final n = int.parse(p);
  if (n <= 1299) return const AdminArea(region: 'Bruxelles-Capitale');
  if (n <= 1499) {
    return const AdminArea(region: 'Wallonie', province: 'Brabant wallon');
  }
  if (n <= 1999) {
    return const AdminArea(region: 'Flandre', province: 'Brabant flamand');
  }
  if (n <= 2999) {
    return const AdminArea(region: 'Flandre', province: 'Anvers');
  }
  if (n <= 3499) {
    return const AdminArea(region: 'Flandre', province: 'Brabant flamand');
  }
  if (n <= 3999) {
    return const AdminArea(region: 'Flandre', province: 'Limbourg');
  }
  if (n <= 4999) {
    return const AdminArea(region: 'Wallonie', province: 'Liège');
  }
  if (n <= 5999) {
    return const AdminArea(region: 'Wallonie', province: 'Namur');
  }
  if (n <= 6599) {
    return const AdminArea(region: 'Wallonie', province: 'Hainaut');
  }
  if (n <= 6999) {
    return const AdminArea(region: 'Wallonie', province: 'Luxembourg');
  }
  if (n <= 7999) {
    return const AdminArea(region: 'Wallonie', province: 'Hainaut');
  }
  if (n <= 8999) {
    return const AdminArea(region: 'Flandre', province: 'Flandre occidentale');
  }
  return const AdminArea(region: 'Flandre', province: 'Flandre orientale');
}

// ---------- France : 2 premiers chiffres du code postal ----------
// De rares communes ont un code postal du département voisin.

AdminArea _frenchArea(String p) {
  if (!RegExp(r'^\d{5}$').hasMatch(p)) return const AdminArea();
  final code = p.substring(0, 2);
  if (code == '20') return const AdminArea(region: 'Corse');
  final dep = _frDepartments[code];
  if (dep == null) return const AdminArea(); // outre-mer ou code inconnu
  return AdminArea(region: dep.region, department: '${dep.name} ($code)');
}

class _Dep {
  const _Dep(this.name, this.region);
  final String name;
  final String region;
}

const _ara = 'Auvergne-Rhône-Alpes';
const _bfc = 'Bourgogne-Franche-Comté';
const _bre = 'Bretagne';
const _cvl = 'Centre-Val de Loire';
const _ge = 'Grand Est';
const _hdf = 'Hauts-de-France';
const _idf = 'Île-de-France';
const _nor = 'Normandie';
const _naq = 'Nouvelle-Aquitaine';
const _occ = 'Occitanie';
const _pdl = 'Pays de la Loire';
const _paca = "Provence-Alpes-Côte d'Azur";

const Map<String, _Dep> _frDepartments = {
  '01': _Dep('Ain', _ara),
  '02': _Dep('Aisne', _hdf),
  '03': _Dep('Allier', _ara),
  '04': _Dep('Alpes-de-Haute-Provence', _paca),
  '05': _Dep('Hautes-Alpes', _paca),
  '06': _Dep('Alpes-Maritimes', _paca),
  '07': _Dep('Ardèche', _ara),
  '08': _Dep('Ardennes', _ge),
  '09': _Dep('Ariège', _occ),
  '10': _Dep('Aube', _ge),
  '11': _Dep('Aude', _occ),
  '12': _Dep('Aveyron', _occ),
  '13': _Dep('Bouches-du-Rhône', _paca),
  '14': _Dep('Calvados', _nor),
  '15': _Dep('Cantal', _ara),
  '16': _Dep('Charente', _naq),
  '17': _Dep('Charente-Maritime', _naq),
  '18': _Dep('Cher', _cvl),
  '19': _Dep('Corrèze', _naq),
  '21': _Dep("Côte-d'Or", _bfc),
  '22': _Dep("Côtes-d'Armor", _bre),
  '23': _Dep('Creuse', _naq),
  '24': _Dep('Dordogne', _naq),
  '25': _Dep('Doubs', _bfc),
  '26': _Dep('Drôme', _ara),
  '27': _Dep('Eure', _nor),
  '28': _Dep('Eure-et-Loir', _cvl),
  '29': _Dep('Finistère', _bre),
  '30': _Dep('Gard', _occ),
  '31': _Dep('Haute-Garonne', _occ),
  '32': _Dep('Gers', _occ),
  '33': _Dep('Gironde', _naq),
  '34': _Dep('Hérault', _occ),
  '35': _Dep('Ille-et-Vilaine', _bre),
  '36': _Dep('Indre', _cvl),
  '37': _Dep('Indre-et-Loire', _cvl),
  '38': _Dep('Isère', _ara),
  '39': _Dep('Jura', _bfc),
  '40': _Dep('Landes', _naq),
  '41': _Dep('Loir-et-Cher', _cvl),
  '42': _Dep('Loire', _ara),
  '43': _Dep('Haute-Loire', _ara),
  '44': _Dep('Loire-Atlantique', _pdl),
  '45': _Dep('Loiret', _cvl),
  '46': _Dep('Lot', _occ),
  '47': _Dep('Lot-et-Garonne', _naq),
  '48': _Dep('Lozère', _occ),
  '49': _Dep('Maine-et-Loire', _pdl),
  '50': _Dep('Manche', _nor),
  '51': _Dep('Marne', _ge),
  '52': _Dep('Haute-Marne', _ge),
  '53': _Dep('Mayenne', _pdl),
  '54': _Dep('Meurthe-et-Moselle', _ge),
  '55': _Dep('Meuse', _ge),
  '56': _Dep('Morbihan', _bre),
  '57': _Dep('Moselle', _ge),
  '58': _Dep('Nièvre', _bfc),
  '59': _Dep('Nord', _hdf),
  '60': _Dep('Oise', _hdf),
  '61': _Dep('Orne', _nor),
  '62': _Dep('Pas-de-Calais', _hdf),
  '63': _Dep('Puy-de-Dôme', _ara),
  '64': _Dep('Pyrénées-Atlantiques', _naq),
  '65': _Dep('Hautes-Pyrénées', _occ),
  '66': _Dep('Pyrénées-Orientales', _occ),
  '67': _Dep('Bas-Rhin', _ge),
  '68': _Dep('Haut-Rhin', _ge),
  '69': _Dep('Rhône', _ara),
  '70': _Dep('Haute-Saône', _bfc),
  '71': _Dep('Saône-et-Loire', _bfc),
  '72': _Dep('Sarthe', _pdl),
  '73': _Dep('Savoie', _ara),
  '74': _Dep('Haute-Savoie', _ara),
  '75': _Dep('Paris', _idf),
  '76': _Dep('Seine-Maritime', _nor),
  '77': _Dep('Seine-et-Marne', _idf),
  '78': _Dep('Yvelines', _idf),
  '79': _Dep('Deux-Sèvres', _naq),
  '80': _Dep('Somme', _hdf),
  '81': _Dep('Tarn', _occ),
  '82': _Dep('Tarn-et-Garonne', _occ),
  '83': _Dep('Var', _paca),
  '84': _Dep('Vaucluse', _paca),
  '85': _Dep('Vendée', _pdl),
  '86': _Dep('Vienne', _naq),
  '87': _Dep('Haute-Vienne', _naq),
  '88': _Dep('Vosges', _ge),
  '89': _Dep('Yonne', _bfc),
  '90': _Dep('Territoire de Belfort', _bfc),
  '91': _Dep('Essonne', _idf),
  '92': _Dep('Hauts-de-Seine', _idf),
  '93': _Dep('Seine-Saint-Denis', _idf),
  '94': _Dep('Val-de-Marne', _idf),
  '95': _Dep("Val-d'Oise", _idf),
};
