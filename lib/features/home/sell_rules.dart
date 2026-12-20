import 'package:blaivo/features/home/sell_models.dart';
import 'package:blaivo/features/home/sell_rules_velos.dart';
// Règles du parcours « Vendre » : pays, plaque, catégories.
// Ajouter une catégorie = ajouter une entrée dans sellCategoryRules.

// ---------- Pays acceptés (27 pays de l'UE + Monaco) ----------

class SellCountry {
  const SellCountry(this.code, this.name);
  final String code; // ISO 3166-1 alpha-2
  final String name;
}

const List<SellCountry> sellCountries = [
  SellCountry('BE', 'Belgique'),
  SellCountry('FR', 'France'),
  SellCountry('LU', 'Luxembourg'),
  SellCountry('MC', 'Monaco'),
  SellCountry('CH', 'Suisse'),
];

SellCountry? sellCountryByCode(String? code) {
  for (final c in sellCountries) {
    if (c.code == code) return c;
  }
  return null;
}

// ---------- Plaque : contrôle de SAISIE uniquement ----------

const String plateCheckDisclaimer =
    "Seule la saisie est contrôlée : Blaivo ne vérifie pas que cette plaque existe. "
    "Elle n'est jamais affichée dans l'annonce.";

class PlateRule {
  const PlateRule({this.minLength = 2, this.maxLength = 12});
  final int minLength;
  final int maxLength;
}

const PlateRule defaultPlateRule = PlateRule();

/// À compléter pays par pays lors de l'intégration d'un vrai service
/// d'identification. Aucun format n'est inventé ici.
const Map<String, PlateRule> plateRulesByCountry = {};

PlateRule plateRuleFor(String countryCode) =>
    plateRulesByCountry[countryCode] ?? defaultPlateRule;

/// Majuscules, sans espaces, tirets ni points.
String normalizePlate(String input) =>
    input.toUpperCase().replaceAll(RegExp(r'[\s\-\.\u00B7]'), '');

/// Renvoie un message d'erreur, ou null si la saisie est acceptable.
/// Null ne veut PAS dire que la plaque est officiellement valide.
String? validatePlateInput({
  required String countryCode,
  required String? input,
}) {
  final raw = (input ?? '').trim();
  if (raw.isEmpty) return "Saisissez la plaque d'immatriculation.";
  final plate = normalizePlate(raw);
  if (!RegExp(r'^[\p{L}\p{N}]+$', unicode: true).hasMatch(plate)) {
    return 'La plaque ne peut contenir que des lettres et des chiffres.';
  }
  final rule = plateRuleFor(countryCode);
  if (plate.length < rule.minLength || plate.length > rule.maxLength) {
    return 'La plaque doit contenir entre ${rule.minLength} et ${rule.maxLength} caractères.';
  }
  return null;
}

/// France et Monaco : 5 chiffres. Autres pays : contrôle général.
/// Nombre de chiffres du code postal, ou null si le pays n'a pas de règle fixe.
int? postalCodeDigits(String countryCode) {
  switch (countryCode) {
    case 'FR':
    case 'MC':
      return 5;
    case 'BE':
    case 'CH':
    case 'LU':
      return 4;
    default:
      return null;
  }
}

/// France et Monaco : 5 chiffres. Belgique, Suisse, Luxembourg : 4 chiffres.
/// Exemple affiché dans le champ code postal.
/// Exemple de ville affiché dans le champ Ville (la capitale du pays).
String? cityExample(String countryCode) => switch (countryCode) {
      'FR' => 'Ex : Paris',
      'BE' => 'Ex : Bruxelles',
      'CH' => 'Ex : Berne',
      'LU' => 'Ex : Luxembourg',
      'MC' => 'Ex : Monaco',
      _ => null,
    };

/// Exemple de code postal (celui de la capitale du pays).
String? postalCodeExample(String countryCode) => switch (countryCode) {
      'FR' => 'Ex : 75001',
      'BE' => 'Ex : 1000',
      'CH' => 'Ex : 3000',
      'LU' => 'Ex : 1111',
      'MC' => 'Ex : 98000',
      _ => null,
    };

/// Contrôle du FORMAT du code postal, pays par pays.
/// Il ne vérifie pas que le code existe ni qu'il correspond à la ville.
String? validatePostalCode({required String countryCode, required String input}) {
  final v = input.trim();
  if (v.isEmpty) return 'Indiquez le code postal.';
  switch (countryCode) {
    case 'FR':
      return RegExp(r'^\d{5}$').hasMatch(v)
          ? null
          : 'Le code postal français doit contenir 5 chiffres (ex : 75011).';
    case 'MC':
      return RegExp(r'^980\d{2}$').hasMatch(v)
          ? null
          : 'Le code postal de Monaco contient 5 chiffres et commence par 980 (ex : 98000).';
    case 'BE':
      return RegExp(r'^[1-9]\d{3}$').hasMatch(v)
          ? null
          : 'Le code postal belge doit contenir 4 chiffres (ex : 4000).';
    case 'CH':
      return RegExp(r'^[1-9]\d{3}$').hasMatch(v)
          ? null
          : 'Le code postal suisse doit contenir 4 chiffres (ex : 1201).';
    case 'LU':
      return RegExp(r'^[1-9]\d{3}$').hasMatch(v)
          ? null
          : 'Le code postal luxembourgeois doit contenir 4 chiffres (ex : 4010).';
  }
  if (!RegExp(r'^[A-Za-z0-9 \-]{3,10}$').hasMatch(v)) {
    return 'Code postal invalide.';
  }
  return null;
}

// ---------- Champs et équipements ----------

enum SellFieldType { text, integer, decimal, choice, intChoice, yesNo }

class SellChoice {
  const SellChoice(this.value, this.label);
  final String value;
  final String label;
}

/// Où un champ propre à la catégorie s'affiche à l'étape 2.
enum SellFieldPlacement { normal, beforeBrand, afterBrand, afterModel }

class SellFieldRule {
  const SellFieldRule({
    required this.key,
    required this.label,
    required this.type,
    this.isRequired = false,
    this.unit,
    this.hint,
    this.min,
    this.max,
    this.choices = const [],
    this.onlyForFuels,
    this.hiddenForFuels,
    this.otherDetail = false,
    this.showWhenKey,
    this.showWhenValue,
    this.isPrivate = false,
    this.placement = SellFieldPlacement.normal,
    this.section,
    this.previewLabel,
    this.softShowKey,
    this.softShowValue,
  });

  final String key;
  final String label;
  final SellFieldType type;
  final bool isRequired;
  final String? unit;
  final String? hint;
  final num? min;
  final num? max;
  final List<SellChoice> choices;
  final Set<FuelType>? onlyForFuels;
  final Set<FuelType>? hiddenForFuels;

  /// Si vrai : choisir « Autre » (valeur 'other') demande de préciser le choix.
  final bool otherDetail;

  /// Champ conditionnel : visible seulement si le champ `showWhenKey`
  /// vaut `showWhenValue`.
  final String? showWhenKey;
  final Object? showWhenValue;

  /// Champ d'identification PRIVÉ : jamais affiché publiquement.
  final bool isPrivate;


  /// Place du champ à l'étape 2 (par défaut : à sa place habituelle).
  final SellFieldPlacement placement;

  /// Titre de section affiché au-dessus du champ (facultatif).
  final String? section;

  /// Libellé court pour l'aperçu de l'étape 8 (facultatif).
  final String? previewLabel;

  /// Condition « masquer sans effacer » : le champ n'est visible que si le
  /// champ `softShowKey` vaut `softShowValue`. Sinon il est masqué, sa valeur
  /// reste dans le brouillon, mais elle n'est jamais publiée.
  final String? softShowKey;
  final Object? softShowValue;

  /// Conditions « avec effacement » (carburant et `showWhenKey`) :
  /// si elles ne sont pas remplies, la valeur du champ est effacée.
  bool hardVisibleFor(FuelType? fuel, [Map<String, Object>? specs]) {
    final only = onlyForFuels;
    final hidden = hiddenForFuels;
    if (only != null && (fuel == null || !only.contains(fuel))) return false;
    if (hidden != null && fuel != null && hidden.contains(fuel)) return false;
    final k = showWhenKey;
    if (k != null && specs?[k] != showWhenValue) return false;
    return true;
  }

  /// Visibilité complète : les conditions précédentes + la condition
  /// « sans effacement ». Sans `softShowKey`, le résultat est le même qu'avant.
  bool visibleFor(FuelType? fuel, [Map<String, Object>? specs]) {
    if (!hardVisibleFor(fuel, specs)) return false;
    final sk = softShowKey;
    if (sk != null && specs?[sk] != softShowValue) return false;
    return true;
  }
}

class SellEquipmentItem {

  const SellEquipmentItem(this.key, this.label);

  final String key;

  final String label;

}



class SellEquipmentGroup {
  const SellEquipmentGroup({
    required this.id,
    required this.label,
    required this.items,
    this.softShowKey,
    this.softShowValue,
  });

  final String id;
  final String label;
  final List<SellEquipmentItem> items;

  /// Condition « masquer sans effacer » (comme pour les champs) : le groupe
  /// n'est visible que si le champ `softShowKey` vaut `softShowValue`.
  /// Sinon il est masqué : ses équipements cochés restent dans le brouillon
  /// mais ne sont jamais publiés. Sans condition, le groupe est toujours visible.
  final String? softShowKey;
  final Object? softShowValue;

  bool visibleFor(Map<String, Object>? specs) {
    final k = softShowKey;
    if (k == null) return true;
    return specs?[k] == softShowValue;
  }
}


/// Comment un champ général (année, kilométrage, carburant) se comporte

/// pour une catégorie.

enum SellFieldMode { mandatory, optional, hidden }


class SellCategoryRule {

  const SellCategoryRule({

    required this.id,

    required this.enabled,

    required this.requiresPlate,

    this.disabledLabel = 'Bientôt disponible',

    this.fields = const [],

    this.equipmentGroups = const [],

    this.yearMode = SellFieldMode.mandatory,

    this.mileageMode = SellFieldMode.mandatory,

    this.fuelMode = SellFieldMode.mandatory,

    this.showsRegistrationCountry = true,

    this.showsOptionalHint = false,

    this.yearLabel,

    this.allowsOtherEquipment = true,

    this.identifierFields = const [],

    this.brandHint,

    this.modelHint,

    this.mileageHint,

    this.mileageMaxKm,
       
    this.equipmentHiddenMessage,

  });


  /// Même identifiant que dans blaivoCategories (ex. 'voitures').

  final String id;

  final bool enabled;

  final bool requiresPlate;

  final String disabledLabel;

  final List<SellFieldRule> fields;

  final List<SellEquipmentGroup> equipmentGroups;


  // Réglages ajoutés : leurs valeurs par défaut reproduisent le

  // comportement actuel des catégories existantes.

  final SellFieldMode yearMode;

  final SellFieldMode mileageMode;

  final SellFieldMode fuelMode;

  final bool showsRegistrationCountry;



  /// Affiche la mention grise « Facultatif » sous les champs facultatifs.

  final bool showsOptionalHint;


  /// Libellé de l'année si différent du libellé habituel.

  final String? yearLabel;



  /// Ajoute un champ libre « Autres équipements » à l'étape 3.

  final bool allowsOtherEquipment;

 

  /// Exemples et limite propres à la catégorie (facultatifs).

  /// Champs d'identification de l'étape 1 (numéro de cadre, de coque…).

  final List<SellFieldRule> identifierFields;

  final String? brandHint;

  final String? modelHint;

  final String? mileageHint;

  final int? mileageMaxKm;


  /// Message affiché à l'étape 3 quand TOUS les groupes d'équipements sont
  /// masqués (ex. cadre seul). Facultatif.
  final String? equipmentHiddenMessage;


  Set<String> get equipmentKeys => {

        for (final g in equipmentGroups)

          for (final i in g.items) i.key,

      };


  /// Groupes d'équipements visibles selon les choix du vendeur (`specs`).
  List<SellEquipmentGroup> visibleEquipmentGroups(Map<String, Object>? specs) =>
      [for (final g in equipmentGroups) if (g.visibleFor(specs)) g];

  /// Clés des équipements des groupes masqués (jamais publiées).
  Set<String> hiddenEquipmentKeys(Map<String, Object>? specs) => {
        for (final g in equipmentGroups)
          if (!g.visibleFor(specs))
            for (final i in g.items) i.key,
      };
      
  bool get hasConditionalFields =>

      fields.any((f) => f.showWhenKey != null || f.softShowKey != null) ||

      identifierFields.any((f) => f.showWhenKey != null);

}


SellCategoryRule? sellRuleFor(String? id) =>

    id == null ? null : sellCategoryRules[id];



// ----- Choix communs -----



const _gearboxChoices = [

  SellChoice('manual', 'Manuelle'),

  SellChoice('automatic', 'Automatique'),

];


const _euroChoices = [

  SellChoice('euro3', 'Euro 3'),

  SellChoice('euro4', 'Euro 4'),

  SellChoice('euro5', 'Euro 5'),

  SellChoice('euro6', 'Euro 6'),

  SellChoice('other', 'Autre'),

];


// ----- Champs réutilisables (toutes les valeurs sont déclarées par le vendeur) -----


const _fGearbox = SellFieldRule(

  key: 'gearbox',

  label: 'Boîte de vitesses',

  type: SellFieldType.choice,

  choices: _gearboxChoices,

);

const _fGearboxReq = SellFieldRule(

  key: 'gearbox',

  label: 'Boîte de vitesses',

  type: SellFieldType.choice,

  isRequired: true,

  choices: _gearboxChoices,

);

const _fPowerHp = SellFieldRule(

  key: 'power_hp',

  label: 'Puissance',

  type: SellFieldType.integer,

  unit: 'ch',

  min: 1,

  max: 3000,

);

const _fSeatsCar = SellFieldRule(

  key: 'seats',

  label: 'Nombre de places',

  type: SellFieldType.integer,

  min: 1,

  max: 9,

);

const _fSeatsBusReq = SellFieldRule(

  key: 'seats',

  label: 'Nombre de places',

  type: SellFieldType.integer,

  isRequired: true,

  min: 1,

  max: 120,

);

const _fDoors = SellFieldRule(

  key: 'doors',

  label: 'Nombre de portes',

  type: SellFieldType.intChoice,

  choices: [

    SellChoice('2', '2 portes'),

    SellChoice('3', '3 portes'),

    SellChoice('4', '4 portes'),

    SellChoice('5', '5 portes'),

  ],

);

const _fTrunk = SellFieldRule(

  key: 'trunk_liters',

  label: 'Volume du coffre',

  type: SellFieldType.integer,

  unit: 'L',

  min: 0,

  max: 5000,

);

const _fConsumption = SellFieldRule(

  key: 'consumption_l100',

  label: 'Consommation',

  type: SellFieldType.decimal,

  unit: 'L/100 km',

  min: 0,

  max: 60,

  onlyForFuels: {

    FuelType.essence,

    FuelType.diesel,

    FuelType.hev,

    FuelType.phev,

    FuelType.mhev,

    FuelType.gpl,

  },

);

const _fRange = SellFieldRule(

  key: 'electric_range_km',

  label: 'Autonomie électrique',

  type: SellFieldType.integer,

  unit: 'km',

  min: 1,

  max: 2000,

  onlyForFuels: {FuelType.electrique, FuelType.phev},

);

const _fTowing = SellFieldRule(

  key: 'towing_kg',

  label: 'Capacité de remorquage',

  type: SellFieldType.integer,

  unit: 'kg',

  hint: 'Valeur déclarée par le vendeur',

  min: 0,

  max: 40000,

);

const _fGvw = SellFieldRule(

  key: 'gvw_kg',

  label: 'PTAC (poids total autorisé en charge)',

  type: SellFieldType.integer,

  unit: 'kg',

  min: 1,

  max: 60000,

);

const _fGvwReq = SellFieldRule(

  key: 'gvw_kg',

  label: 'PTAC (poids total autorisé en charge)',

  type: SellFieldType.integer,

  isRequired: true,

  unit: 'kg',

  min: 1,

  max: 60000,

);

const _fPayload = SellFieldRule(

  key: 'payload_kg',

  label: 'Charge utile',

  type: SellFieldType.integer,

  unit: 'kg',

  min: 0,

  max: 60000,

);
const _fLoadVolume = SellFieldRule(

  key: 'load_volume_m3',

  label: 'Volume utile',

  type: SellFieldType.decimal,

  unit: 'm³',

  min: 0,

  max: 200,

);

const _fAxles = SellFieldRule(

  key: 'axles',

  label: "Nombre d'essieux",

  type: SellFieldType.integer,

  min: 2,

  max: 8,

);

const _fEuro = SellFieldRule(

  key: 'euro_norm',

  label: "Norme d'émissions",

  type: SellFieldType.choice,

  choices: _euroChoices,

);

const _fBerthsReq = SellFieldRule(

  key: 'berths',

  label: 'Nombre de couchages',

  type: SellFieldType.integer,

  isRequired: true,

  min: 1,

  max: 12,

);

const _fLength = SellFieldRule(

  key: 'length_m',

  label: 'Longueur',

  type: SellFieldType.decimal,

  unit: 'm',

  min: 2,

  max: 20,

);

const _fDisplacementReq = SellFieldRule(

  key: 'displacement_cc',

  label: 'Cylindrée',

  type: SellFieldType.integer,

  isRequired: true,

  unit: 'cm³',

  min: 1,

  max: 3000,

  hiddenForFuels: {FuelType.electrique},

);



const _fCarBody = SellFieldRule(

  key: 'body_type',

  label: 'Carrosserie',

  type: SellFieldType.choice,

  choices: [

    SellChoice('city', 'Citadine'),

    SellChoice('sedan', 'Berline'),

    SellChoice('suv', 'SUV'),

    SellChoice('estate', 'Break'),

    SellChoice('minivan', 'Monospace'),

    SellChoice('coupe', 'Coupé'),

    SellChoice('convertible', 'Cabriolet'),

    SellChoice('other', 'Autre'),

  ],

);

const _fBikeBody = SellFieldRule(

  key: 'body_type',

  label: 'Type de moto',

  type: SellFieldType.choice,

  choices: [

    SellChoice('sport', 'Sportive'),

    SellChoice('roadster', 'Roadster'),

    SellChoice('trail', 'Trail'),

    SellChoice('custom', 'Custom'),

    SellChoice('touring', 'Routière'),

    SellChoice('other', 'Autre'),

  ],

);

const _fVanBody = SellFieldRule(

  key: 'body_type',

  label: 'Type',

  type: SellFieldType.choice,

  choices: [

    SellChoice('van', 'Fourgon'),

    SellChoice('light_truck', 'Camionnette'),

    SellChoice('flatbed', 'Plateau'),

    SellChoice('tipper', 'Benne'),

    SellChoice('refrigerated', 'Frigorifique'),

    SellChoice('other', 'Autre'),

  ],

);

const _fTruckBody = SellFieldRule(

  key: 'body_type',

  label: 'Type',

  type: SellFieldType.choice,

  choices: [

    SellChoice('tractor', 'Tracteur routier'),

    SellChoice('rigid', 'Porteur'),

    SellChoice('tipper', 'Benne'),

    SellChoice('refrigerated', 'Frigorifique'),

    SellChoice('flatbed', 'Plateau'),

    SellChoice('other', 'Autre'),

  ],

);

const _fBusBody = SellFieldRule(

  key: 'body_type',

  label: 'Type',

  type: SellFieldType.choice,

  choices: [

    SellChoice('coach', 'Autocar'),

    SellChoice('city_bus', 'Bus urbain'),

    SellChoice('minibus', 'Minibus'),

    SellChoice('other', 'Autre'),

  ],

);

const _fCamperBody = SellFieldRule(

  key: 'body_type',

  label: 'Type',

  type: SellFieldType.choice,

  choices: [

    SellChoice('coachbuilt', 'Profilé'),

    SellChoice('integrated', 'Intégral'),

    SellChoice('overcab', 'Capucine'),

    SellChoice('camper_van', 'Van aménagé'),

    SellChoice('converted_van', 'Fourgon aménagé'),

    SellChoice('other', 'Autre'),

  ],

);


// ----- Équipements -----


// Les équipements déjà présents sont conservés à l'identique et en premier.

// Les lignes « ajout » sont les équipements ajoutés.



const _comfort = SellEquipmentGroup(

  id: 'comfort',

  label: 'Confort',

  items: [

    SellEquipmentItem('air_conditioning', 'Climatisation'),

    SellEquipmentItem('gps', 'GPS'),

    SellEquipmentItem('cruise_control', 'Régulateur de vitesse'),

    SellEquipmentItem('sunroof', 'Toit ouvrant'),

    SellEquipmentItem('power_windows', 'Vitres électriques'),

    // ajout

    SellEquipmentItem('heated_seats', 'Sièges chauffants'),

    SellEquipmentItem('leather_seats', 'Sièges en cuir'),

    SellEquipmentItem('bluetooth', 'Bluetooth / mains libres'),

    SellEquipmentItem('carplay_android_auto', 'Apple CarPlay / Android Auto'),

    SellEquipmentItem('panoramic_roof', 'Toit panoramique'),

    SellEquipmentItem('keyless_entry', 'Accès et démarrage sans clé'),

  ],

);

const _comfortPro = SellEquipmentGroup(

  id: 'comfort',

  label: 'Confort',

  items: [

    SellEquipmentItem('air_conditioning', 'Climatisation'),

    SellEquipmentItem('gps', 'GPS'),

    SellEquipmentItem('cruise_control', 'Régulateur de vitesse'),

    // ajout

    SellEquipmentItem('bluetooth', 'Bluetooth / mains libres'),

    SellEquipmentItem('speed_limiter', 'Limiteur de vitesse'),

  ],

);

const _safety = SellEquipmentGroup(

  id: 'safety',

  label: 'Sécurité',

  items: [

    SellEquipmentItem('abs', 'ABS'),

    SellEquipmentItem('airbags', 'Airbags'),

    SellEquipmentItem('parking_aid', 'Aide au stationnement'),

    SellEquipmentItem('rear_camera', 'Caméra de recul'),

    // ajout

    SellEquipmentItem('esp', 'ESP / contrôle de stabilité'),

    SellEquipmentItem('hill_start_assist', 'Aide au démarrage en côte'),

    SellEquipmentItem('blind_spot_detection', "Détecteur d'angle mort"),

    SellEquipmentItem('lane_departure_warning', 'Alerte de franchissement de ligne'),

    SellEquipmentItem('emergency_braking', "Freinage d'urgence automatique"),

    SellEquipmentItem('adaptive_cruise_control', 'Régulateur de vitesse adaptatif'),

    SellEquipmentItem('tpms', 'Contrôle de la pression des pneus'),

  ],

);

const _safetyPro = SellEquipmentGroup(

  id: 'safety',

  label: 'Sécurité',

  items: [

    SellEquipmentItem('abs', 'ABS'),

    SellEquipmentItem('parking_aid', 'Aide au stationnement'),

    SellEquipmentItem('rear_camera', 'Caméra de recul'),

    // ajout

    SellEquipmentItem('ebs', 'EBS (freinage électronique)'),

    SellEquipmentItem('esp', 'ESP / contrôle de stabilité'),

    SellEquipmentItem('emergency_braking', "Freinage d'urgence automatique"),

    SellEquipmentItem('blind_spot_detection', "Détecteur d'angle mort"),

    SellEquipmentItem('lane_departure_warning', 'Alerte de franchissement de ligne'),

    SellEquipmentItem('adaptive_cruise_control', 'Régulateur de vitesse adaptatif'),

    SellEquipmentItem('tpms', 'Contrôle de la pression des pneus'),

  ],

);

const _truckExtras = SellEquipmentGroup(

  id: 'pro',

  label: 'Équipements professionnels',

  items: [

    SellEquipmentItem('sleeper_cab', 'Cabine couchette'),

    SellEquipmentItem('retarder', 'Ralentisseur'),

    SellEquipmentItem('tail_lift', 'Hayon élévateur'),

    // ajout

    SellEquipmentItem('pto', 'Prise de force (PTO)'),

    SellEquipmentItem('adr', 'Équipement ADR'),

    SellEquipmentItem('crane', 'Grue auxiliaire'),

    SellEquipmentItem('auxiliary_heater', 'Chauffage auxiliaire'),

    SellEquipmentItem('refrigeration_unit', 'Groupe frigorifique'),

  ],

);

const _camperLiving = SellEquipmentGroup(

  id: 'living',

  label: 'Habitation',

  items: [

    SellEquipmentItem('toilet', 'Toilettes'),

    SellEquipmentItem('shower', 'Douche'),

    SellEquipmentItem('fridge', 'Réfrigérateur'),

    SellEquipmentItem('heating', 'Chauffage'),

    SellEquipmentItem('solar_panels', 'Panneaux solaires'),

    SellEquipmentItem('awning', 'Store extérieur'),

    SellEquipmentItem('bike_rack', 'Porte-vélos'),

    // ajout

    SellEquipmentItem('cooktop', 'Plaque de cuisson'),

    SellEquipmentItem('oven', 'Four'),

    SellEquipmentItem('drop_down_bed', 'Lit de pavillon'),

    SellEquipmentItem('living_ac', 'Climatisation habitacle'),

    SellEquipmentItem('tv_antenna', 'TV / antenne satellite'),

    SellEquipmentItem('shore_power', 'Branchement secteur 230 V'),

  ],

);
const _bikeEquipment = SellEquipmentGroup(

  id: 'equipment',

  label: 'Équipements',

  items: [

    SellEquipmentItem('abs', 'ABS'),

    SellEquipmentItem('traction_control', 'Antipatinage'),

    SellEquipmentItem('heated_grips', 'Poignées chauffantes'),

    SellEquipmentItem('top_case', 'Top case'),

    SellEquipmentItem('center_stand', 'Béquille centrale'),

    // ajout

    SellEquipmentItem('alarm', 'Antivol / alarme'),

    SellEquipmentItem('led_lights', 'Éclairage LED'),

    SellEquipmentItem('usb_port', 'Prise USB'),

    SellEquipmentItem('windscreen', 'Pare-brise / bulle'),

  ],

);


// Nouveaux groupes, propres à une catégorie (ajout).

const _carExterior = SellEquipmentGroup(

  id: 'exterior',

  label: 'Extérieur',

  items: [

    SellEquipmentItem('alloy_wheels', 'Jantes alliage'),

    SellEquipmentItem('led_headlights', 'Phares LED'),

    SellEquipmentItem('tow_bar', 'Attelage'),

    SellEquipmentItem('roof_rails', 'Barres de toit'),

  ],

);

const _vanExtras = SellEquipmentGroup(

  id: 'van',

  label: 'Équipements utilitaire',

  items: [

    SellEquipmentItem('tail_lift', 'Hayon élévateur'),

    SellEquipmentItem('bulkhead', 'Cloison de séparation'),

    SellEquipmentItem('sliding_door', 'Porte latérale coulissante'),

    SellEquipmentItem('roof_rack', 'Galerie de toit'),

    SellEquipmentItem('shelving', 'Rayonnages / aménagement'),

    SellEquipmentItem('tow_bar', 'Attelage'),

  ],

);

const _busExtras = SellEquipmentGroup(

  id: 'bus',

  label: 'Équipements autocar et bus',

  items: [

    SellEquipmentItem('retarder', 'Ralentisseur'),

    SellEquipmentItem('wheelchair_ramp', "Rampe d'accès PMR"),

    SellEquipmentItem('seat_belts', 'Ceintures de sécurité'),

    SellEquipmentItem('toilet', 'Toilettes'),

    SellEquipmentItem('luggage_hold', 'Soute à bagages'),

    SellEquipmentItem('reclining_seats', 'Sièges inclinables'),

  ],

);

const _motoExtras = SellEquipmentGroup(

  id: 'moto',

  label: 'Équipements moto',

  items: [

    SellEquipmentItem('quickshifter', 'Quickshifter'),

    SellEquipmentItem('cruise_control', 'Régulateur de vitesse'),

    SellEquipmentItem('riding_modes', 'Modes de conduite'),

    SellEquipmentItem('side_cases', 'Valises latérales'),

    SellEquipmentItem('tft_display', 'Écran TFT / connectivité'),

    SellEquipmentItem('heated_seat', 'Selle chauffante'),

  ],

);


// ----- Les 11 catégories de Blaivo -----

// Actives : véhicules routiers immatriculés (phase 1).

// Les autres restent dans le projet, grisées « Bientôt disponible ».


const Map<String, SellCategoryRule> sellCategoryRules = {

  'voitures': SellCategoryRule(

    id: 'voitures',

    enabled: true,

    requiresPlate: true,

    fields: [

      _fCarBody,

      _fGearboxReq,

      _fPowerHp,

      _fSeatsCar,

      _fDoors,

      _fTrunk,

      _fConsumption,

      _fRange,

      _fTowing,

    ],

  equipmentGroups: [_comfort, _safety, _carExterior],

  ),

  'motos': SellCategoryRule(

    id: 'motos',

    enabled: true,

    requiresPlate: true,

    fields: [_fBikeBody, _fDisplacementReq, _fPowerHp, _fRange],

    equipmentGroups: [_bikeEquipment],

  ),

  // Scooters immatriculés uniquement. Les trottinettes sans plaque : plus tard.

  'scooters': SellCategoryRule(

    id: 'scooters',

    enabled: true,

    requiresPlate: true,

    fields: [_fDisplacementReq, _fPowerHp, _fRange],

    equipmentGroups: [_bikeEquipment],

  ),

  'utilitaires': SellCategoryRule(

    id: 'utilitaires',

    enabled: true,

    requiresPlate: true,

    fields: [

      _fVanBody,

      _fGearboxReq,

      _fPowerHp,

      _fSeatsCar,

      _fGvw,

      _fPayload,

      _fLoadVolume,

      _fRange,

      _fTowing,

    ],

    equipmentGroups: [_comfortPro, _safety],

  ),

  'camions': SellCategoryRule(

    id: 'camions',

    enabled: true,

    requiresPlate: true,

    fields: [

      _fTruckBody,

      _fGvwReq,

      _fPayload,

      _fAxles,

      _fPowerHp,

      _fGearbox,

      _fEuro,

    ],

    equipmentGroups: [_comfortPro, _safetyPro, _truckExtras],

  ),

  'bus': SellCategoryRule(

    id: 'bus',

    enabled: true,

    requiresPlate: true,

    fields: [_fBusBody, _fSeatsBusReq, _fGvw, _fPowerHp, _fGearbox, _fEuro],

    equipmentGroups: [_comfortPro, _safetyPro],

  ),

  'camping-cars': SellCategoryRule(

    id: 'camping-cars',

    enabled: true,

    requiresPlate: true,

    fields: [

      _fCamperBody,

      _fBerthsReq,

      _fSeatsCar,

      _fLength,

      _fGvw,

      _fGearbox,

      _fPowerHp,

    ],

    equipmentGroups: [_camperLiving, _comfortPro, _safety],

  ),

  // Phase 2 : conservées, désactivées.

   'velos': velosCategoryRule,

  'bateaux': SellCategoryRule(id: 'bateaux', enabled: false, requiresPlate: false),

  'machines-agricoles': SellCategoryRule(

    id: 'machines-agricoles',

    enabled: false,

    requiresPlate: false,

  ),

  'machines-chantier': SellCategoryRule(

    id: 'machines-chantier',

    enabled: false,

    requiresPlate: false,

  ),

};
