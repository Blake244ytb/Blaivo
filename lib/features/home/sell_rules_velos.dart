import 'package:blaivo/features/home/sell_rules.dart';

// Catégorie « Vélos ».
// Toutes les valeurs sont déclarées par le vendeur. Rien n'est connecté.
//
// Deux sortes de masquage d'un champ :
// - showWhenKey : masqué AVEC effacement (ex. assistance électrique = Non) ;
// - softShowKey : masqué SANS effacement (ex. « Cadre seul ») : la valeur
//   reste dans le brouillon mais n'est jamais publiée.

// ----- Étape 1 : identification -----

const _veloMarked = SellFieldRule(
  key: 'bike_marked',
  label: 'Vélo identifié ou gravé (Bicycode ou autre) ?',
  previewLabel: 'Vélo identifié ou gravé ?',
  type: SellFieldType.yesNo,
);
const _veloFrameNumber = SellFieldRule(
  key: 'frame_number',
  label: 'Numéro de cadre',
  type: SellFieldType.text,
  isPrivate: true,
);
const _veloMarkingNumber = SellFieldRule(
  key: 'marking_number',
  label: 'Numéro de marquage',
  type: SellFieldType.text,
  isPrivate: true,
  showWhenKey: 'bike_marked',
  showWhenValue: true,
);

// ----- Étape 2 : section « Identification du vélo » -----

const _veloOfferType = SellFieldRule(
  key: 'offer_type',
  label: 'Vélo complet ou cadre seul',
  type: SellFieldType.choice,
  isRequired: true,
  placement: SellFieldPlacement.beforeBrand,
  section: 'Identification du vélo',
  choices: [
    SellChoice('complete', 'Vélo complet'),
    SellChoice('frameset', 'Cadre seul'),
  ],
);
const _veloType = SellFieldRule(
  key: 'body_type',
  label: 'Type de vélo',
  type: SellFieldType.choice,
  isRequired: true,
  otherDetail: true,
  placement: SellFieldPlacement.beforeBrand,
  section: 'Identification du vélo',
  choices: [
    SellChoice('road', 'Vélo de route'),
    SellChoice('mountain', 'VTT'),
    SellChoice('city', 'Vélo de ville'),
    SellChoice('trekking', 'Trekking'),
    SellChoice('gravel', 'Gravel'),
    SellChoice('folding', 'Pliant'),
    SellChoice('cargo', 'Cargo'),
    SellChoice('kids', 'Vélo enfant'),
    SellChoice('bmx', 'BMX'),
    SellChoice('other', 'Autre'),
  ],
);
const _veloModelRange = SellFieldRule(
  key: 'model_range',
  label: 'Gamme du vélo',
  type: SellFieldType.text,
  hint: 'Ex : Marlin',
  placement: SellFieldPlacement.afterBrand,
  section: 'Identification du vélo',
);
const _veloCondition = SellFieldRule(
  key: 'condition',
  label: 'État',
  type: SellFieldType.choice,
  placement: SellFieldPlacement.afterModel,
  section: 'Identification du vélo',
  choices: [
    SellChoice('new', 'Neuf'),
    SellChoice('very_good', 'Très bon état'),
    SellChoice('good', 'Bon état'),
    SellChoice('used', 'Usagé'),
    SellChoice('to_repair', 'À réparer'),
  ],
);

// ----- Étape 2 : section « Cadre et dimensions » -----

const _veloColor = SellFieldRule(
  key: 'color',
  label: 'Couleur',
  type: SellFieldType.text,
  section: 'Cadre et dimensions',
);
const _veloFrameSize = SellFieldRule(
  key: 'frame_size',
  label: 'Taille du cadre',
  type: SellFieldType.text,
  hint: 'Ex : M ou 54 cm',
  section: 'Cadre et dimensions',
);
const _veloWheelSize = SellFieldRule(
  key: 'wheel_size',
  label: 'Taille des roues',
  type: SellFieldType.choice,
  otherDetail: true,
  section: 'Cadre et dimensions',
  choices: [
    SellChoice('12', '12 pouces'),
    SellChoice('14', '14 pouces'),
    SellChoice('16', '16 pouces'),
    SellChoice('18', '18 pouces'),
    SellChoice('20', '20 pouces'),
    SellChoice('24', '24 pouces'),
    SellChoice('26', '26 pouces'),
    SellChoice('27_5', '27,5 pouces'),
    SellChoice('28', '28 pouces'),
    SellChoice('29', '29 pouces'),
    SellChoice('650b', '650B'),
    SellChoice('700c', '700C'),
    SellChoice('other', 'Autre'),
  ],
);
const _veloFrameMaterial = SellFieldRule(
  key: 'frame_material',
  label: 'Matériau du cadre',
  type: SellFieldType.choice,
  otherDetail: true,
  section: 'Cadre et dimensions',
  choices: [
    SellChoice('aluminium', 'Aluminium'),
    SellChoice('carbon', 'Carbone'),
    SellChoice('steel', 'Acier'),
    SellChoice('titanium', 'Titane'),
    SellChoice('other', 'Autre'),
  ],
);

// ----- Étape 2 : section « Transmission et freinage » -----
// Tous ces champs, sauf la suspension, sont masqués (sans effacement)
// pour un cadre seul.

const _veloDrivetrain = SellFieldRule(
  key: 'drivetrain_type',
  label: 'Type de transmission',
  type: SellFieldType.choice,
  otherDetail: true,
  section: 'Transmission et freinage',
  softShowKey: 'offer_type',
  softShowValue: 'complete',
  choices: [
    SellChoice('mechanical', 'Mécanique'),
    SellChoice('electronic', 'Électronique'),
    SellChoice('other', 'Autre'),
  ],
);
const _veloGroupsetBrand = SellFieldRule(
  key: 'groupset_brand',
  label: 'Marque du groupe',
  type: SellFieldType.choice,
  otherDetail: true,
  section: 'Transmission et freinage',
  softShowKey: 'offer_type',
  softShowValue: 'complete',
  choices: [
    SellChoice('shimano', 'Shimano'),
    SellChoice('sram', 'SRAM'),
    SellChoice('campagnolo', 'Campagnolo'),
    SellChoice('other', 'Autre'),
  ],
);
const _veloGroupsetModel = SellFieldRule(
  key: 'groupset_model',
  label: 'Modèle ou gamme du groupe',
  type: SellFieldType.text,
  hint: 'Ex : 105, GX Eagle',
  section: 'Transmission et freinage',
  softShowKey: 'offer_type',
  softShowValue: 'complete',
);
const _veloBrakes = SellFieldRule(
  key: 'brake_type',
  label: 'Type de freins',
  type: SellFieldType.choice,
  otherDetail: true,
  section: 'Transmission et freinage',
  softShowKey: 'offer_type',
  softShowValue: 'complete',
  choices: [
    SellChoice('hydraulic_disc', 'Disque hydraulique'),
    SellChoice('mechanical_disc', 'Disque mécanique'),
    SellChoice('rim', 'Patins'),
    SellChoice('coaster', 'Rétropédalage'),
    SellChoice('drum', 'Tambour'),
    SellChoice('other', 'Autre'),
  ],
);
const _veloGears = SellFieldRule(
  key: 'gears',
  label: 'Nombre de vitesses',
  type: SellFieldType.integer,
  min: 1,
  max: 40,
  section: 'Transmission et freinage',
  softShowKey: 'offer_type',
  softShowValue: 'complete',
);
const _veloSuspension = SellFieldRule(
  key: 'suspension',
  label: 'Suspension',
  type: SellFieldType.choice,
  section: 'Transmission et freinage',
  choices: [
    SellChoice('rigid', 'Rigide'),
    SellChoice('front', 'Suspension avant'),
    SellChoice('full', 'Suspension intégrale'),
  ],
);

// ----- Étape 2 : section « Poids et motorisation » -----

const _veloWeight = SellFieldRule(
  key: 'weight_kg',
  label: 'Poids',
  type: SellFieldType.decimal,
  unit: 'kg',
  min: 1,
  max: 100,
  section: 'Poids et motorisation',
);
const _veloElectric = SellFieldRule(
  key: 'electric_assist',
  label: 'Assistance électrique',
  type: SellFieldType.yesNo,
  section: 'Poids et motorisation',
  softShowKey: 'offer_type',
  softShowValue: 'complete',
);
// Les 4 champs du moteur : masqués AVEC effacement si l'assistance n'est pas
// « Oui » (showWhenKey) ET masqués sans effacement pour un cadre seul.
const _veloMotorPower = SellFieldRule(
  key: 'motor_power_w',
  label: 'Puissance du moteur',
  type: SellFieldType.integer,
  unit: 'W',
  min: 1,
  max: 5000,
  showWhenKey: 'electric_assist',
  showWhenValue: true,
  softShowKey: 'offer_type',
  softShowValue: 'complete',
  section: 'Poids et motorisation',
);
const _veloBattery = SellFieldRule(
  key: 'battery_wh',
  label: 'Capacité de la batterie',
  type: SellFieldType.integer,
  unit: 'Wh',
  min: 1,
  max: 5000,
  showWhenKey: 'electric_assist',
  showWhenValue: true,
  softShowKey: 'offer_type',
  softShowValue: 'complete',
  section: 'Poids et motorisation',
);
const _veloMotorBrand = SellFieldRule(
  key: 'motor_brand',
  label: 'Marque du moteur',
  type: SellFieldType.text,
  showWhenKey: 'electric_assist',
  showWhenValue: true,
  softShowKey: 'offer_type',
  softShowValue: 'complete',
  section: 'Poids et motorisation',
);
const _veloRange = SellFieldRule(
  key: 'electric_range_km',
  label: 'Autonomie annoncée',
  type: SellFieldType.integer,
  unit: 'km',
  hint: 'Valeur déclarée par le vendeur',
  min: 1,
  max: 500,
  showWhenKey: 'electric_assist',
  showWhenValue: true,
  softShowKey: 'offer_type',
  softShowValue: 'complete',
  section: 'Poids et motorisation',
);

// ----- Étape 2 : section « Informations d'achat » -----

const _veloReceipt = SellFieldRule(
  key: 'has_receipt',
  label: "Justificatif d'achat",
  type: SellFieldType.yesNo,
  section: "Informations d'achat",
);
const _veloOriginalPrice = SellFieldRule(
  key: 'original_price_eur',
  label: "Prix d'origine",
  type: SellFieldType.integer,
  unit: '€',
  hint: 'Prix neuf, en euros',
  min: 1,
  max: 200000,
  section: "Informations d'achat",
);

// ----- Étape 3 : équipements -----

const _veloEquipment = SellEquipmentGroup(
  id: 'bike_equipment',
  label: 'Équipements',
    softShowKey: 'offer_type',
  softShowValue: 'complete',

  items: [

    SellEquipmentItem('lock_included', 'Antivol fourni'),

    SellEquipmentItem('mudguards', 'Garde-boue'),

    SellEquipmentItem('rear_rack', 'Porte-bagages'),

    SellEquipmentItem('lights', 'Éclairage'),

    SellEquipmentItem('kickstand', 'Béquille'),

    SellEquipmentItem('bell', 'Sonnette'),

    SellEquipmentItem('child_seat', 'Siège enfant'),

    SellEquipmentItem('basket', 'Panier'),

  ],

);



// ----- La catégorie -----



const SellCategoryRule velosCategoryRule = SellCategoryRule(

  id: 'velos',

  enabled: true,

  requiresPlate: false,

  yearMode: SellFieldMode.optional,

  mileageMode: SellFieldMode.optional,

  fuelMode: SellFieldMode.hidden,

  showsRegistrationCountry: false,

  showsOptionalHint: true,

  yearLabel: 'Année',

  allowsOtherEquipment: true,

  brandHint: 'Ex : Trek',

  modelHint: 'Ex : Marlin 7',

  mileageHint: 'Ex : 1500',

  mileageMaxKm: 999999,
    equipmentHiddenMessage:
      'Aucun équipement prédéfini pour un cadre seul : vous pouvez en ajouter un ci-dessous. Exemples : fourche, jeu de direction, tige de selle.',

  identifierFields: [

    _veloMarked,

    _veloFrameNumber,

    _veloMarkingNumber,

  ],

  fields: [

    _veloOfferType,

    _veloType,

    _veloModelRange,

    _veloCondition,

    _veloColor,

    _veloFrameSize,

    _veloWheelSize,

    _veloFrameMaterial,

    _veloDrivetrain,

    _veloGroupsetBrand,

    _veloGroupsetModel,

    _veloBrakes,

    _veloGears,

    _veloSuspension,

    _veloWeight,

    _veloElectric,

    _veloMotorPower,

    _veloBattery,

    _veloMotorBrand,

    _veloRange,

    _veloReceipt,

    _veloOriginalPrice,

  ],

  equipmentGroups: [_veloEquipment],

);
