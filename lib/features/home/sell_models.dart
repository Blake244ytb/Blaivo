import 'dart:math';
import 'dart:typed_data';
// Modèles du parcours « Vendre ».
// Rien dans ce fichier ne parle à une base de données.

const String defaultSellCountryCode = 'FR';
const String defaultCurrency = 'EUR';

/// Limites provisoires pour guider la saisie.
/// Le serveur devra refaire TOUS ces contrôles (une app peut être contournée).
class SellLimits {
  const SellLimits._();

  /// Photos : minimum obligatoire 3, 12 recommandées, 15 maximum.
  static const int minPhotos = 3;
  static const int recommendedPhotos = 12;
  static const int maxPhotos = 15;

  /// Nombre de cases visibles dans la grille de l'étape Photos.
  static const int visiblePhotoSlots = 6;
  static const int descriptionMin = 20;
  static const int descriptionMax = 500;
  static const int brandMax = 50;
  static const int modelMax = 60;
  static const int cityMin = 2;
  static const int cityMax = 80;
  static const int minYear = 1900;
  static const int maxMileageKm = 3000000;
  static const int maxPriceCents = 1000000000; // 10 000 000 €
}

// ---------- Énumérations (valeurs stables pour la base) ----------

enum ListingKind { vente, location }

extension ListingKindX on ListingKind {
  String get label => this == ListingKind.vente ? 'Vente' : 'Location';
  String get dbValue => this == ListingKind.vente ? 'sale' : 'rental';
}

ListingKind? listingKindFromDb(String? v) {
  switch (v) {
    case 'sale':
      return ListingKind.vente;
    case 'rental':
      return ListingKind.location;
    default:
      return null;
  }
}

enum FuelType {
  essence,
  diesel,
  electrique,
  hev,
  phev,
  mhev,
  gpl,
  hydrogene,
  autre,
}

extension FuelTypeX on FuelType {
  String get label => switch (this) {
        FuelType.essence => 'Essence',
        FuelType.diesel => 'Diesel',
        FuelType.electrique => 'Électrique',
        FuelType.hev => 'Hybride simple (HEV)',
        FuelType.phev => 'Hybride rechargeable (PHEV)',
        FuelType.mhev => 'Hybride léger (MHEV)',
        FuelType.gpl => 'GPL',
        FuelType.hydrogene => 'Hydrogène',
        FuelType.autre => 'Autre',
      };
  String get dbValue => switch (this) {
        FuelType.essence => 'petrol',
        FuelType.diesel => 'diesel',
        FuelType.electrique => 'electric',
        FuelType.hev => 'hev',
        FuelType.phev => 'phev',
        FuelType.mhev => 'mhev',
        FuelType.gpl => 'lpg',
        FuelType.hydrogene => 'hydrogen',
        FuelType.autre => 'other',
      };
}

FuelType? fuelFromDb(String? v) {
  for (final f in FuelType.values) {
    if (f.dbValue == v) return f;
  }
  return null;
}

enum ListingStatus { draft, pendingReview, active, ended, suspended }

extension ListingStatusX on ListingStatus {
  String get label => switch (this) {
        ListingStatus.draft => 'Brouillon',
        ListingStatus.pendingReview => 'En vérification',
        ListingStatus.active => 'Active',
        ListingStatus.ended => 'Terminée',
        ListingStatus.suspended => 'Suspendue',
      };
  String get dbValue => switch (this) {
        ListingStatus.draft => 'draft',
        ListingStatus.pendingReview => 'pending_review',
        ListingStatus.active => 'active',
        ListingStatus.ended => 'ended',
        ListingStatus.suspended => 'suspended',
      };
}

ListingStatus listingStatusFromDb(String? v) {
  for (final s in ListingStatus.values) {
    if (s.dbValue == v) return s;
  }
  return ListingStatus.draft;
}

/// Vente = prix total. Location = prix par jour.
enum PricePeriod { total, day }

extension PricePeriodX on PricePeriod {
  String get dbValue => this == PricePeriod.total ? 'total' : 'day';
}

/// D'où viennent les informations du véhicule.
enum IdentificationSource { manual, service }

extension IdentificationSourceX on IdentificationSource {
  String get dbValue => this == IdentificationSource.manual ? 'manual' : 'service';
}

IdentificationSource identificationSourceFromDb(String? v) =>
    v == 'service' ? IdentificationSource.service : IdentificationSource.manual;

/// Formules de location (valeurs stables pour la base).
enum RentalUnit { hour, halfDay, day, week, month }

extension RentalUnitX on RentalUnit {
  String get dbValue => switch (this) {
        RentalUnit.hour => 'hour',
        RentalUnit.halfDay => 'half_day',
        RentalUnit.day => 'day',
        RentalUnit.week => 'week',
        RentalUnit.month => 'month',
      };
}

RentalUnit? rentalUnitFromDb(String? v) {
  for (final u in RentalUnit.values) {
    if (u.dbValue == v) return u;
  }
  return null;
}

/// Un tarif de location : une formule et son prix en centimes.
/// `quantity` vaut 1 pour l'instant (prévu pour de futurs forfaits
/// comme « 3 heures »).
class RentalRate {
  RentalRate({required this.unit, this.quantity = 1, this.priceCents});
  final RentalUnit unit;
  final int quantity;
  int? priceCents;

  Map<String, dynamic> toJson() => {
        'unit': unit.dbValue,
        'quantity': quantity,
        'price_cents': priceCents,
      };
}

/// Jours de la semaine pour les disponibilités de location.
enum RentalDay { monday, tuesday, wednesday, thursday, friday, saturday, sunday }

extension RentalDayX on RentalDay {
  String get dbValue => switch (this) {
        RentalDay.monday => 'mon',
        RentalDay.tuesday => 'tue',
        RentalDay.wednesday => 'wed',
        RentalDay.thursday => 'thu',
        RentalDay.friday => 'fri',
        RentalDay.saturday => 'sat',
        RentalDay.sunday => 'sun',
      };
}

RentalDay? rentalDayFromDb(String? v) {
  for (final d in RentalDay.values) {
    if (d.dbValue == v) return d;
  }
  return null;
}

/// Heures en minutes depuis minuit (8 h 30 = 510).
String? minutesToHHMM(int? m) {
  if (m == null) return null;
  final h = (m ~/ 60).toString().padLeft(2, '0');
  final mm = (m % 60).toString().padLeft(2, '0');
  return '$h:$mm';
}

int? minutesFromHHMM(String? s) {
  if (s == null) return null;
  final p = s.split(':');
  if (p.length < 2) return null;
  final h = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
  return h * 60 + m;
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String dateToIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Un jour disponible. Un jour présent dans la liste = jour activé.
class DayAvailability {
  DayAvailability({required this.day, this.startMinutes, this.endMinutes});
  final RentalDay day;
  int? startMinutes;
  int? endMinutes;

  Map<String, dynamic> toJson() => {
        'weekday': day.dbValue,
        'start_time': minutesToHHMM(startMinutes),
        'end_time': minutesToHHMM(endMinutes),
      };
}

/// Une période d'indisponibilité (dates incluses).
class BlockedPeriod {
  BlockedPeriod({String? id, required this.start, required this.end})
      : id = id ?? 'period-${++_sequence}';

  static int _sequence = 0;

  final String id;
  final DateTime start;
  final DateTime end;

  Map<String, dynamic> toJson() => {
        'start_date': dateToIso(start),
        'end_date': dateToIso(end),
      };
}

// ---------- Lecture tolérante (restauration d'un brouillon) ----------
// Les avertissements ne contiennent QUE des noms de champs, jamais de valeurs :
// aucune donnée du vendeur ne doit se retrouver dans un message ou un journal.

void _warn(List<String>? warnings, String field) {
  if (warnings != null && !warnings.contains(field)) warnings.add(field);
}

String? _asString(Object? v) => v is String ? v : null;

int? _asInt(Object? v) => (v is num && v.isFinite) ? v.toInt() : null;

String? _readString(
  Map<String, dynamic> j,
  String key,
  List<String>? warnings, {
  String? label,
}) {
  final v = j[key];
  if (v == null) return null;
  if (v is String) return v;
  _warn(warnings, label ?? key);
  return null;
}

int? _readInt(Map<String, dynamic> j, String key, List<String>? warnings) {
  final v = j[key];
  if (v == null) return null;
  final n = _asInt(v);
  if (n == null) _warn(warnings, key);
  return n;
}

List<String> _readStringList(
  Object? raw,
  String field,
  List<String>? warnings,
) {
  if (raw == null) return const [];
  if (raw is! List) {
    _warn(warnings, field);
    return const [];
  }
  final out = <String>[];
  for (final e in raw) {
    if (e is String) {
      out.add(e);
    } else {
      _warn(warnings, field);
    }
  }
  return out;
}

// ---------- Photo du brouillon ----------

/// Identifiant aléatoire, unique et stable d'une photo (64 bits aléatoires).
/// Il est enregistré avec le brouillon et relu tel quel : une photo restaurée
/// et une photo ajoutée ensuite ne peuvent donc pas porter le même identifiant.
String newDraftPhotoId() {
  final random = Random.secure();
  final buffer = StringBuffer('ph-');
  for (var i = 0; i < 16; i++) {
    buffer.write(random.nextInt(16).toRadixString(16));
  }
  return buffer.toString();
}

/// Un nom de fichier relatif sûr : pas de séparateur de dossier, pas de « .. ».
final RegExp _safeFileName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,99}$');

class DraftPhoto {
  DraftPhoto({
    required this.id,
    this.localPath,
    this.previewBytes,
    this.storagePath,
    this.fileName,
  });

  factory DraftPhoto.local(String path, {Uint8List? bytes}) => DraftPhoto(
        id: newDraftPhotoId(),
        localPath: path,
        previewBytes: bytes,
      );

  final String id;

  /// Chemin sur le téléphone, avant tout envoi. Valable seulement pendant la
  /// session : il n'est JAMAIS enregistré (ni dans toLocalJson, ni ailleurs).
  final String? localPath;

  /// Contenu gardé en mémoire pour l'AFFICHAGE seulement.
  final Uint8List? previewBytes;

  /// Chemin dans le futur stockage Supabase. Null tant que rien n'est envoyé.
  String? storagePath;

  /// Nom de fichier RELATIF de la copie privée de la photo (jamais un chemin
  /// complet). Renseigné quand la photo est conservée sur l'appareil.
  String? fileName;

  /// La photo en position 0 est la photo de couverture.
  Map<String, dynamic> toJson(int position) => {
        'storage_path': storagePath,
        'position': position,
        'is_cover': position == 0,
      };

  /// Version LOCALE (brouillon) : identifiant et nom de fichier relatif.
  /// Aucun chemin complet, aucun contenu.
  Map<String, dynamic> toLocalJson(int position) {
    final map = <String, dynamic>{
      'id': id,
      'file_name': fileName,
      'position': position,
      'is_cover': position == 0,
    };
    map.removeWhere((_, v) => v == null);
    return map;
  }

  /// Relit une photo locale. Renvoie null (avec un avertissement) si
  /// l'identifiant ou le nom de fichier est absent ou invalide.
  static DraftPhoto? fromLocalJson(Map j, {List<String>? warnings}) {
    final id = j['id'];
    if (id is! String || id.trim().isEmpty || id.length > 64) {
      _warn(warnings, 'photos.id');
      return null;
    }
    final name = j['file_name'];
    if (name is! String || !_safeFileName.hasMatch(name)) {
      _warn(warnings, 'photos.file_name');
      return null;
    }
    return DraftPhoto(id: id, fileName: name);
  }

  /// Relit la liste des photos : ordre de position conservé, identifiants en
  /// double ignorés, limite maximale respectée.
  static List<DraftPhoto> listFromLocalJson(
    Object? raw, {
    List<String>? warnings,
  }) {
    if (raw == null) return [];
    if (raw is! List) {
      _warn(warnings, 'photos');
      return [];
    }
    final entries = <(int, int, DraftPhoto)>[];
    final seen = <String>{};
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item is! Map) {
        _warn(warnings, 'photos.item');
        continue;
      }
      final photo = DraftPhoto.fromLocalJson(item, warnings: warnings);
      if (photo == null) continue;
      if (!seen.add(photo.id)) {
        _warn(warnings, 'photos.duplicate');
        continue;
      }
      final position = _asInt(item['position']) ?? i;
      entries.add((position, i, photo));
    }
    entries.sort(
      (a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2),
    );
    var photos = [for (final e in entries) e.$3];
    if (photos.length > SellLimits.maxPhotos) {
      _warn(warnings, 'photos.limit');
      photos = photos.sublist(0, SellLimits.maxPhotos);
    }
    return photos;
  }
}

// ---------- Données PRIVÉES du véhicule ----------
// Elles iront dans une table séparée, lisible par le seul propriétaire.
// Elles ne doivent JAMAIS figurer dans toPublicJson() ni dans toDraftJson(),
// ni être écrites en clair sur l'appareil.

class PrivateVehicleData {
  String? plate; // plaque normalisée
  String? vin; // réservé à une phase ultérieure (véhicules neufs)

  /// Identifiants privés propres à la catégorie (numéro de cadre, de coque,
  /// de série…). Jamais affichés publiquement.
  final Map<String, String> fields = {};

  Map<String, dynamic> toJson({
    required String countryCode,
    bool withPlateCountry = true,
  }) {
    final map = <String, dynamic>{
      'plate_country': withPlateCountry ? countryCode : null,
      'plate': plate,
      'vin': vin,
      'identifiers': fields.isEmpty ? null : Map<String, String>.of(fields),
    };
    map.removeWhere((_, v) => v == null);
    return map;
  }
}

// ---------- Le brouillon d'annonce ----------

class ListingDraft {
  ListingDraft({this.registrationCountry = defaultSellCountryCode});

  // Définis par le SERVEUR. L'app ne les envoie jamais à la création.
  String? id;
  String? sellerId;
  DateTime? createdAt;
  ListingStatus status = ListingStatus.draft;

  // Identification
  String? categoryId;
  String? subcategoryId;
  ListingKind? kind;
  String registrationCountry;
  IdentificationSource identificationSource = IdentificationSource.manual;
  final PrivateVehicleData privateData = PrivateVehicleData();

  // Caractéristiques
  String? brand;
  String? model;
  int? year;
  int? mileageKm;
  FuelType? fuel;

  /// Champs propres à chaque catégorie (coffre, remorquage, couchages…).
  /// Toutes ces valeurs sont DÉCLARÉES PAR LE VENDEUR.
  final Map<String, Object> specs = {};

  /// Clés de `specs` masquées par un choix du vendeur (ex. « Cadre seul »).
  /// Leurs valeurs restent dans le brouillon, mais ne sont JAMAIS publiées.
  /// Cette liste est tenue à jour par le contrôleur ; vide pour toutes les
  /// catégories qui n'ont pas de champ « masqué sans effacement ».
  /// Elle est enregistrée avec le brouillon (toDraftJson) et relue (fromJson).
  final Set<String> unpublishedSpecKeys = {};

  /// Caractéristiques destinées à l'annonce PUBLIQUE : `specs` sans les clés
  /// masquées. Toute publication doit passer par ici (ou par toPublicJson).
  Map<String, Object> get publicSpecs => {
        for (final e in specs.entries)
          if (!unpublishedSpecKeys.contains(e.key)) e.key: e.value,
      };

  final Set<String> equipment = {};

  /// Clés d'équipements masquées par un choix du vendeur (ex. « Cadre seul »).
  /// Elles restent cochées dans le brouillon (`equipment`) mais ne sont JAMAIS
  /// publiées. Tenue à jour par le contrôleur ; enregistrée avec le brouillon.
  final Set<String> unpublishedEquipmentKeys = {};

  /// Équipements destinés à l'annonce PUBLIQUE : `equipment` sans les clés
  /// masquées, triés. Préparé pour la future publication (toPublicJson ne
  /// l'inclut pas dans ce lot).
  List<String> get publicEquipment => [
        for (final k in equipment)
          if (!unpublishedEquipmentKeys.contains(k)) k,
      ]..sort();

  final List<DraftPhoto> photos = [];

  // Prix en centimes (jamais de virgule flottante pour de l'argent)

  /// Prix de VENTE (vide en location).
  int? priceCents;

  /// Tarifs de LOCATION : une entrée par formule choisie, dans l'ordre des formules.
  final List<RentalRate> rentalRates = [];

  /// Disponibilités (LOCATION seulement) : un jour présent = jour activé.
  final List<DayAvailability> availability = [];

  /// Périodes d'indisponibilité (LOCATION seulement).
  final List<BlockedPeriod> blockedPeriods = [];
  String currency = defaultCurrency;

  String description = '';

  // Localisation : ville et code postal seulement. Jamais l'adresse exacte.
  String city = '';
  String postalCode = '';

  /// Pays où se trouve le véhicule. Null = même pays que l'immatriculation.
  String? locationCountry;
  String get effectiveLocationCountry => locationCountry ?? registrationCountry;

  /// Zone administrative DÉDUITE du pays et du code postal (facultative).
  /// Valeurs indicatives, jamais saisies par l'utilisateur : le serveur
  /// devra les recalculer à partir d'une base officielle.
  String? region;
  String? department; // France
  String? province; // Belgique
  String? canton; // Suisse, Luxembourg

  /// Texte libre « Autres équipements » (facultatif).
  String otherEquipment = '';

  /// Faux pour une catégorie sans immatriculation (vélos…) : le pays
  /// d'immatriculation n'est alors pas envoyé.
  bool registrationCountryApplies = true;

  /// Données PUBLIQUES de l'annonce. Aucune plaque, aucun vendeur.
  /// À utiliser pour PUBLIER (jamais toDraftJson).
  Map<String, dynamic> toPublicJson() {
    final isRental = kind == ListingKind.location;
    final map = <String, dynamic>{
      'category_id': categoryId,
      'subcategory_id': subcategoryId,
      'kind': kind?.dbValue,
      if (registrationCountryApplies)
        'registration_country': registrationCountry
      else
        'registration_country_applies': false,
      'identification_source': identificationSource.dbValue,
      'brand': brand?.trim(),
      'model': model?.trim(),
      'year': year,
      'mileage_km': mileageKm,
      'fuel': fuel?.dbValue,
      'specs': publicSpecs,
      'specs_source': 'seller',
      'equipment_other':
          otherEquipment.trim().isEmpty ? null : otherEquipment.trim(),
      'price_cents': isRental ? null : priceCents,
      'price_period': isRental ? null : 'total',
      'rental_rates':
          isRental ? [for (final r in rentalRates) r.toJson()] : null,
      'availability':
          isRental ? [for (final a in availability) a.toJson()] : null,
      'blocked_periods':
          isRental ? [for (final p in blockedPeriods) p.toJson()] : null,
      'currency': currency,
      'description': description.trim(),
      'city': city.trim(),
      'postal_code': postalCode.trim(),
      'location_country': locationCountry ?? registrationCountry,
      'region': region,
      'department': department,
      'province': province,
      'canton': canton,
    };
    map.removeWhere((_, v) => v == null);
    return map;
  }

  /// Instantané COMPLET du brouillon, pour l'enregistrer et le recharger plus
  /// tard. Indépendant de toPublicJson() : valeurs BRUTES (rien n'est réduit),
  /// TOUTES les données quel que soit le type d'annonce, y compris les
  /// caractéristiques et équipements masqués, la liste de leurs clés et les
  /// équipements cochés. AUCUNE donnée privée (voir toPrivateJson) et aucune
  /// photo (voir toLocalJson des photos). Ne JAMAIS utiliser ceci pour publier.
  Map<String, dynamic> toDraftJson() {
    final map = <String, dynamic>{
      'category_id': categoryId,
      'subcategory_id': subcategoryId,
      'kind': kind?.dbValue,
      'registration_country': registrationCountry,
      'registration_country_applies': registrationCountryApplies,
      'identification_source': identificationSource.dbValue,
      'brand': brand,
      'model': model,
      'year': year,
      'mileage_km': mileageKm,
      'fuel': fuel?.dbValue,
      'specs': Map<String, Object>.of(specs),
      'unpublished_spec_keys': (unpublishedSpecKeys.toList()..sort()),
      'equipment': (equipment.toList()..sort()),
      'unpublished_equipment_keys':
          (unpublishedEquipmentKeys.toList()..sort()),
      'equipment_other': otherEquipment,
      'price_cents': priceCents,
      'rental_rates': [for (final r in rentalRates) r.toJson()],
      'availability': [for (final a in availability) a.toJson()],
      'blocked_periods': [for (final p in blockedPeriods) p.toJson()],
      'currency': currency,
      'description': description,
      'city': city,
      'postal_code': postalCode,
      'location_country': locationCountry,
      'region': region,
      'department': department,
      'province': province,
      'canton': canton,
    };
    map.removeWhere((_, v) => v == null);
    return map;
  }

  /// Données PRIVÉES (table séparée, accès réservé au propriétaire).
  /// JAMAIS écrites en clair sur l'appareil : seulement chiffrées.
  Map<String, dynamic> toPrivateJson() => privateData.toJson(
        countryCode: registrationCountry,
        withPlateCountry: registrationCountryApplies,
      );

  /// Les photos vont dans leur propre table.
  List<Map<String, dynamic>> photosJson() => [
        for (var i = 0; i < photos.length; i++) photos[i].toJson(i),
      ];

  /// Les photos d'un brouillon local : identifiant et nom de fichier relatif.
  List<Map<String, dynamic>> photosLocalJson() => [
        for (var i = 0; i < photos.length; i++) photos[i].toLocalJson(i),
      ];

  /// Pour recharger un brouillon enregistré plus tard (format toDraftJson ;
  /// les anciens formats sans les champs récents restent acceptés).
  /// Lecture TOLÉRANTE : un champ facultatif manquant ou de mauvais type est
  /// ignoré (valeur par défaut) et signalé dans `warnings` par son NOM seulement.
  /// Les photos ne sont pas relues ici (voir DraftPhoto.listFromLocalJson).
  factory ListingDraft.fromJson(
    Map<String, dynamic> j, {
    Map<String, dynamic>? privateJson,
    List<String>? warnings,
  }) {
    final w = warnings;
    final d = ListingDraft(
      registrationCountry:
          _readString(j, 'registration_country', w) ?? defaultSellCountryCode,
    );
    d.id = _readString(j, 'id', w);
    d.sellerId = _readString(j, 'seller_id', w);
    d.createdAt = DateTime.tryParse(_readString(j, 'created_at', w) ?? '');
    d.status = listingStatusFromDb(_readString(j, 'status', w));
    d.categoryId = _readString(j, 'category_id', w);
    d.subcategoryId = _readString(j, 'subcategory_id', w);
    final kindText = _readString(j, 'kind', w);
    d.kind = listingKindFromDb(kindText);
    if (kindText != null && d.kind == null) _warn(w, 'kind');
    final sourceText = _readString(j, 'identification_source', w);
    d.identificationSource = identificationSourceFromDb(sourceText);
    if (sourceText != null &&
        sourceText != 'manual' &&
        sourceText != 'service') {
      _warn(w, 'identification_source');
    }
    d.brand = _readString(j, 'brand', w);
    d.model = _readString(j, 'model', w);
    d.year = _readInt(j, 'year', w);
    d.mileageKm = _readInt(j, 'mileage_km', w);
    final fuelText = _readString(j, 'fuel', w);
    d.fuel = fuelFromDb(fuelText);
    if (fuelText != null && d.fuel == null) _warn(w, 'fuel');

    // Caractéristiques : seules les valeurs simples sont acceptées.
    final specs = j['specs'];
    if (specs is Map) {
      for (final e in specs.entries) {
        final k = e.key;
        final v = e.value;
        if (k is! String) {
          _warn(w, 'specs.key');
          continue;
        }
        if (v == null) continue;
        if (v is bool || v is String || (v is num && v.isFinite)) {
          d.specs[k] = v;
        } else {
          _warn(w, 'specs.value');
        }
      }
    } else if (specs != null) {
      _warn(w, 'specs');
    }
    // Clés des caractéristiques masquées : restaurées telles qu'enregistrées
    // (le contrôleur les recalcule ensuite à chaque changement).
    d.unpublishedSpecKeys.addAll(
      _readStringList(j['unpublished_spec_keys'], 'unpublished_spec_keys', w),
    );
    d.equipment.addAll(_readStringList(j['equipment'], 'equipment', w));
    d.unpublishedEquipmentKeys.addAll(
      _readStringList(
        j['unpublished_equipment_keys'],
        'unpublished_equipment_keys',
        w,
      ),
    );

    d.priceCents = _readInt(j, 'price_cents', w);

    // Tarifs de location : un élément mal formé est ignoré seul.
    final rates = j['rental_rates'];
    if (rates is List) {
      final seenUnits = <RentalUnit>{};
      for (final r in rates) {
        if (r is! Map) {
          _warn(w, 'rental_rates');
          continue;
        }
        final unit = rentalUnitFromDb(_asString(r['unit']));
        if (unit == null) {
          _warn(w, 'rental_rates.unit');
          continue;
        }
        if (!seenUnits.add(unit)) {
          _warn(w, 'rental_rates.duplicate');
          continue;
        }
        final quantity = _asInt(r['quantity']);
        if (r['quantity'] != null && quantity == null) {
          _warn(w, 'rental_rates.quantity');
        }
        final price = _asInt(r['price_cents']);
        if (r['price_cents'] != null && price == null) {
          _warn(w, 'rental_rates.price_cents');
        }
        d.rentalRates.add(
          RentalRate(unit: unit, quantity: quantity ?? 1, priceCents: price),
        );
      }
      d.rentalRates.sort((a, b) => a.unit.index.compareTo(b.unit.index));
    } else if (rates != null) {
      _warn(w, 'rental_rates');
    }

    // Disponibilités de location.
    final avail = j['availability'];
    if (avail is List) {
      final seenDays = <RentalDay>{};
      for (final a in avail) {
        if (a is! Map) {
          _warn(w, 'availability');
          continue;
        }
        final day = rentalDayFromDb(_asString(a['weekday']));
        if (day == null) {
          _warn(w, 'availability.weekday');
          continue;
        }
        if (!seenDays.add(day)) {
          _warn(w, 'availability.duplicate');
          continue;
        }
        final startText = _asString(a['start_time']);
        final endText = _asString(a['end_time']);
        final start = minutesFromHHMM(startText);
        final end = minutesFromHHMM(endText);
        if ((a['start_time'] != null && start == null) ||
            (a['end_time'] != null && end == null)) {
          _warn(w, 'availability.time');
        }
        d.availability.add(
          DayAvailability(day: day, startMinutes: start, endMinutes: end),
        );
      }
      d.availability.sort((a, b) => a.day.index.compareTo(b.day.index));
    } else if (avail != null) {
      _warn(w, 'availability');
    }

    // Périodes d'indisponibilité : les périodes PASSÉES sont conservées.
    final blocked = j['blocked_periods'];
    if (blocked is List) {
      for (final p in blocked) {
        if (p is! Map) {
          _warn(w, 'blocked_periods');
          continue;
        }
        final start = DateTime.tryParse(_asString(p['start_date']) ?? '');
        final end = DateTime.tryParse(_asString(p['end_date']) ?? '');
        if (start == null || end == null) {
          _warn(w, 'blocked_periods.date');
          continue;
        }
        if (dateOnly(end).isBefore(dateOnly(start))) {
          _warn(w, 'blocked_periods.order');
          continue;
        }
        d.blockedPeriods.add(
          BlockedPeriod(start: dateOnly(start), end: dateOnly(end)),
        );
      }
      d.blockedPeriods.sort((a, b) => a.start.compareTo(b.start));
    } else if (blocked != null) {
      _warn(w, 'blocked_periods');
    }

    d.currency = _readString(j, 'currency', w) ?? defaultCurrency;
    d.description = _readString(j, 'description', w) ?? '';
    d.city = _readString(j, 'city', w) ?? '';
    d.postalCode = _readString(j, 'postal_code', w) ?? '';
    d.locationCountry = _readString(j, 'location_country', w);
    d.region = _readString(j, 'region', w);
    d.department = _readString(j, 'department', w);
    d.province = _readString(j, 'province', w);
    d.canton = _readString(j, 'canton', w);
    d.otherEquipment = _readString(j, 'equipment_other', w) ?? '';
    // Lecture explicite si l'indicateur est présent ; sinon (anciens
    // brouillons), le comportement historique reste actif : le pays
    // d'immatriculation s'applique.
    final appliesFlag = j['registration_country_applies'];
    if (appliesFlag != null && appliesFlag is! bool) {
      _warn(w, 'registration_country_applies');
    }
    d.registrationCountryApplies = appliesFlag is bool ? appliesFlag : true;

    // Données privées : fournies à part (jamais dans le JSON en clair).
    if (privateJson != null) {
      d.privateData.plate = _readString(
        privateJson,
        'plate',
        w,
        label: 'private.plate',
      );
      d.privateData.vin = _readString(
        privateJson,
        'vin',
        w,
        label: 'private.vin',
      );
      final ids = privateJson['identifiers'];
      if (ids is Map) {
        for (final e in ids.entries) {
          final k = e.key;
          final v = e.value;
          if (k is String && v is String) {
            d.privateData.fields[k] = v;
          } else {
            _warn(w, 'private.identifiers');
          }
        }
      } else if (ids != null) {
        _warn(w, 'private.identifiers');
      }
    }
    return d;
  }
}

// ---------- Argent ----------

/// "12 990" ou "12990,50" -> 1299000 / 1299050 centimes. Null si invalide.
int? parseEuroToCents(String input) {
  final cleaned = input
      .replaceAll(RegExp(r'[\s\u00A0\u202F]'), '')
      .replaceAll('€', '')
      .replaceAll(',', '.');
  if (!RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(cleaned)) return null;
  final parts = cleaned.split('.');
  final euros = int.parse(parts[0]);
  final cents = parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0;
  return euros * 100 + cents;
}

/// 1299000 -> "12 990 €"
String formatEuroCents(int cents) {
  final euros = cents ~/ 100;
  final rest = cents % 100;
  final digits = euros.toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('\u00A0');
    buf.write(digits[i]);
  }
  final fraction = rest == 0 ? '' : ',${rest.toString().padLeft(2, '0')}';
  return '${buf.toString()}$fraction\u00A0€';
}
