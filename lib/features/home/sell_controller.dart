import 'package:blaivo/features/home/sell_models.dart';
import 'package:blaivo/features/home/sell_rules.dart';
import 'package:blaivo/features/home/sell_services.dart';
import 'package:flutter/foundation.dart';
import 'package:blaivo/features/home/sell_inputs.dart';
import 'package:blaivo/features/home/sell_photo_picker.dart';
import 'package:blaivo/features/home/rental_rules.dart';
import 'package:blaivo/features/home/location_rules.dart';

const String kDraftNotSavedNotice =
    "Brouillon non enregistré : si vous quittez cet écran, vos informations seront perdues.";
    /// INTERRUPTEUR TEMPORAIRE : l'écran Photos n'est pas encore construit.
/// À METTRE sur true dès que l'étape 4 existe (et avant l'étape 8).
final bool kPhotosStepReady = true;

enum SellStep {
  identification,
  characteristics,
  equipment,
  photos,
  price,
  description,
  location,
  review,
}

extension SellStepX on SellStep {
  int get number => index + 1;
  String get title => switch (this) {
        SellStep.identification => 'Identification',
        SellStep.characteristics => 'Caractéristiques',
        SellStep.equipment => 'Équipements et options',
        SellStep.photos => 'Photos',
        SellStep.price => 'Prix',
        SellStep.description => 'Description',
        SellStep.location => 'Coordonnées et localisation',
        SellStep.review => 'Vérification et publication',
      };
}

enum PlateLookupState { idle, loading, unavailable, notFound, found, failed }

enum PublishState {
  idle,
  publishing,
  invalid,
  notConnected,
  rejected,
  failed,
  published,
}

/// Logique du parcours : garde le brouillon, valide chaque étape.
/// Ne prétend jamais enregistrer ou publier quand rien n'est connecté.
class SellController extends ChangeNotifier {
    SellController({
    this.services = const SellServices.notConnected(),
    this.photoPicker = const DevicePhotoPickerService(),
  });

  final SellServices services;

  /// Sélection des photos sur le téléphone (local seulement, aucun envoi).
  final PhotoPickerService photoPicker;
  ListingDraft _draft = ListingDraft();
  ListingDraft get draft => _draft;

  SellStep _step = SellStep.identification;
  int _identificationScreen = 0; // 0 = grille des catégories, 1 = détails
  int _furthest = 0;
  bool _showIssues = false;
  bool _disposed = false;

  PlateLookupState _lookupState = PlateLookupState.idle;
  String? _lookupMessage;

  PublishState _publishState = PublishState.idle;
  String? _publishMessage;

  bool _saving = false;
  String? _saveMessage;

  // ----- État lisible par les écrans -----

  SellStep get step => _step;
  int get stepCount => SellStep.values.length;
  int get identificationScreen => _identificationScreen;
  bool get showIssues => _showIssues;
  PlateLookupState get lookupState => _lookupState;
  String? get lookupMessage => _lookupMessage;
  PublishState get publishState => _publishState;
  String? get publishMessage => _publishMessage;
  bool get saving => _saving;
  String? get saveMessage => _saveMessage;

  /// Faux tant qu'aucun vrai service de brouillon n'est branché.
  bool get draftIsPersisted => services.drafts.isConnected;

  SellCategoryRule? get rule => sellRuleFor(_draft.categoryId);

  /// Groupes d'équipements visibles selon le type d'offre (ex. cadre seul).
  List<SellEquipmentGroup> get visibleEquipmentGroups =>
      rule?.visibleEquipmentGroups(_draft.specs) ??
      const <SellEquipmentGroup>[];

  /// Vrai si au moins un groupe d'équipements est masqué par un choix du vendeur.
  bool get hasHiddenEquipment {
    final r = rule;
    if (r == null) return false;
    return r.visibleEquipmentGroups(_draft.specs).length <
        r.equipmentGroups.length;
  }
   List<SellFieldRule> get visibleFields => [
        for (final f in rule?.fields ?? const <SellFieldRule>[])
          if (f.visibleFor(_draft.fuel, _draft.specs)) f,
      ];

  /// Champs d'identification de l'étape 1 (numéro de cadre, de coque…).
  List<SellFieldRule> get visibleIdentifierFields => [
        for (final f in rule?.identifierFields ?? const <SellFieldRule>[])
          if (f.visibleFor(_draft.fuel, _draft.specs)) f,
      ];

  /// Valeur actuelle d'un champ d'identification (privé ou public).
  Object? identifierValue(SellFieldRule f) =>
      f.isPrivate ? _draft.privateData.fields[f.key] : _draft.specs[f.key];

  /// Un identifiant privé est gardé à part : jamais dans l'annonce publique.
  void setIdentifier(SellFieldRule f, Object? value) {
    if (!f.isPrivate) {
      setSpec(f.key, value);
      return;
    }
    final text = value is String ? value.trim() : '';
    if (text.isEmpty) {
      _draft.privateData.fields.remove(f.key);
    } else {
      _draft.privateData.fields[f.key] = text;
    }
    if (_usesAdvancedFields) _pruneSpecs();
    _changed();
  }

  // ----- Modification du brouillon -----

   void _notify() {
    if (_disposed) return;
    _syncUnpublished();
    notifyListeners();
  }

  /// Recalcule la liste des caractéristiques masquées par un choix du vendeur
  /// (ex. « Cadre seul »). Leurs valeurs restent dans le brouillon : seules
  /// leurs clés sont notées pour qu'elles ne soient jamais publiées.
  /// Ne modifie aucune valeur et n'avertit pas les écrans (pas de boucle).
  void _syncUnpublished() {
    final hidden = <String>{};
    for (final f in rule?.fields ?? const <SellFieldRule>[]) {
      final sk = f.softShowKey;
      if (sk == null) continue;
      // Condition remplie : le champ est publiable.
      if (_draft.specs[sk] == f.softShowValue) continue;
      hidden.add(f.key);
      if (f.otherDetail) hidden.add('${f.key}_other');
    }
    _draft.unpublishedSpecKeys
      ..clear()
      ..addAll(hidden);

    // Équipements des groupes masqués (ex. cadre seul) : leurs coches restent
    // dans draft.equipment, seules leurs clés sont notées comme non publiées.
    _draft.unpublishedEquipmentKeys
      ..clear()
      ..addAll(rule?.hiddenEquipmentKeys(_draft.specs) ?? const <String>{});
  }

  void _changed() {
    if (_publishState != PublishState.publishing) {
      _publishState = PublishState.idle;
      _publishMessage = null;
    }
    _notify();
  }

  /// Renvoie false si la catégorie n'existe pas ou n'est pas encore disponible.
  bool selectCategory(String id) {
    final r = sellRuleFor(id);
    if (r == null || !r.enabled) return false;
    if (_draft.categoryId != id) {
      _draft.categoryId = id;
      _draft.subcategoryId = null;
      _draft.fuel = null;
      _draft.specs.clear();
      _draft.equipment.clear();
      _draft.otherEquipment = '';
      _draft.privateData.fields.clear();
      _draft.registrationCountryApplies = r.showsRegistrationCountry;
      _draft.rentalRates
      .removeWhere((r) => !rentalUnitsFor(id).contains(r.unit));
      if (!r.requiresPlate) _draft.privateData.plate = null;
      _lookupState = PlateLookupState.idle;
      _lookupMessage = null;
    }
    _changed();
    return true;
  }

    void setKind(ListingKind k) {
    if (_draft.kind != k) {
      _draft.kind = k;
      // Prix de vente et tarifs de location sont différents : on repart de zéro.
      _draft.priceCents = null;
      _draft.rentalRates.clear();
            _draft.availability.clear();
      _draft.blockedPeriods.clear();
    }
    _changed();
  }

  void setCountry(String code) {
    if (sellCountryByCode(code) == null) return;
    if (_draft.registrationCountry != code) {
      _draft.registrationCountry = code;
      _refreshAdminArea();
      _lookupState = PlateLookupState.idle;
      _lookupMessage = null;
    }
    _changed();
  }

  void setPlate(String input) {
    _draft.privateData.plate =
        input.trim().isEmpty ? null : normalizePlate(input);
    _lookupState = PlateLookupState.idle;
    _lookupMessage = null;
    _changed();
  }

  void setBrand(String v) {
    _draft.brand = v;
    _changed();
  }

  void setModel(String v) {
    _draft.model = v;
    _changed();
  }

  void setYear(int? v) {
    _draft.year = v;
    _changed();
  }

  void setMileage(int? v) {
    _draft.mileageKm = v;
    _changed();
  }

  void setFuel(FuelType? f) {
    _draft.fuel = f;
    _pruneSpecs();
    _changed();
  }

  void setSubcategory(String? v) {
    _draft.subcategoryId = v;
    _changed();
  }

  /// Valeur vide ou null = champ effacé.
  void setSpec(String key, Object? value) {
    if (value == null || (value is String && value.trim().isEmpty)) {
      _draft.specs.remove(key);
    } else {
      _draft.specs[key] = value;
    }
    // Seules les catégories à champs conditionnels ou « Autre » nettoient
    // les réponses devenues sans objet. Les autres ne changent pas.
    if (_usesAdvancedFields) _pruneSpecs();
    _changed();
  }

  void setOtherEquipment(String v) {
    _draft.otherEquipment = v;
    _changed();
  }

   /// Retire les réponses des champs qui ne sont plus visibles.
  /// Pour les catégories sans condition ni « Autre », le résultat est
  /// exactement celui d'avant.
  void _pruneSpecs() {
    final r = rule;
    if (r == null) return;
    // Plusieurs passages : retirer une réponse peut en rendre d'autres inutiles.
    for (var pass = 0; pass < 5; pass++) {
      final keep = <String>{};
      // Champs de l'étape 2 ET champs d'identification publics de l'étape 1.
      // Les champs privés sont stockés ailleurs (privateData.fields).
           for (final f in [...r.fields, ...r.identifierFields]) {
        if (f.isPrivate || !f.hardVisibleFor(_draft.fuel, _draft.specs)) continue;
        keep.add(f.key);
        // Valeur « Autre » : on garde aussi le texte « Précisez votre choix ».
        if (f.otherDetail && _draft.specs[f.key] == 'other') {
          keep.add('${f.key}_other');
        }
      }

      final before = _draft.specs.length;

      _draft.specs.removeWhere((k, _) => !keep.contains(k));

      if (_draft.specs.length == before) break;

    }

    final keepPrivate = {

      for (final f in r.identifierFields)

        if (f.isPrivate && f.visibleFor(_draft.fuel, _draft.specs)) f.key,

    };

    _draft.privateData.fields.removeWhere((k, _) => !keepPrivate.contains(k));

  }

  bool get hasOtherEquipment => _draft.equipment.contains('other');



  /// Case « Autre équipement » : cochée = clé stable 'other' dans la liste

  /// des équipements ; décochée = la clé et le texte sont effacés.

  void setOtherEquipmentChecked(bool on) {

    if (on) {

      _draft.equipment.add('other');

    } else {

      _draft.equipment.remove('other');

      _draft.otherEquipment = '';

    }

    _changed();

  }

  

  void toggleEquipment(String key) {

    final r = rule;


    if (r == null || !r.equipmentKeys.contains(key)) return;


    if (!_draft.equipment.add(key)) _draft.equipment.remove(key);


    _changed();


  }





  /// Renvoie false si la limite de photos est atteinte.


  bool addPhoto(String localPath) {


    if (_draft.photos.length >= SellLimits.maxPhotos) return false;


    _draft.photos.add(DraftPhoto.local(localPath));


    _changed();


    return true;


  }




  void removePhoto(String id) {



    _draft.photos.removeWhere((p) => p.id == id);



    _changed();

  }


  void makePrimary(String id) {



    final i = _draft.photos.indexWhere((p) => p.id == id);


    if (i <= 0) return;


    final p = _draft.photos.removeAt(i);



    _draft.photos.insert(0, p);


    _changed();


  }

  // ----- Sélection des photos sur le téléphone (local, aucun envoi) -----





  bool _pickingPhotos = false;


  String? _photoMessage;





  bool get isPickingPhotos => _pickingPhotos;


  String? get photoMessage => _photoMessage;


  bool get canAddPhotos => _draft.photos.length < SellLimits.maxPhotos;





  Future<void> pickPhotos() async {


    if (_pickingPhotos || !canAddPhotos) return;



    final room = SellLimits.maxPhotos - _draft.photos.length;


    _pickingPhotos = true;


    _photoMessage = null;


    _notify();


    try {


      final result = await photoPicker.pickPhotos(maxCount: room);


      _draft.photos.addAll(result.photos.take(room));


      if (result.ignored > 0) {


        _photoMessage = result.ignored == 1



            ? "Limite de ${SellLimits.maxPhotos} photos atteinte : 1 photo n'a pas été ajoutée."


            : "Limite de ${SellLimits.maxPhotos} photos atteinte : ${result.ignored} photos n'ont pas été ajoutées.";



      }


    } catch (_) {


      _photoMessage =



          "Impossible d'ouvrir vos photos. Vérifiez l'autorisation d'accès aux photos dans les réglages du téléphone.";


    } finally {


      _pickingPhotos = false;



      _changed();


    }



  }


  


  void setPriceCents(int? v) {


    _draft.priceCents = v;



    _changed();


  }





  // ----- Disponibilités (location) -----





  bool isDaySelected(RentalDay d) => _draft.availability.any((a) => a.day == d);




  DayAvailability? availabilityFor(RentalDay d) {



    for (final a in _draft.availability) {


      if (a.day == d) return a;


    }



    return null;


  }





  /// Active ou désactive un jour. Un jour désactivé perd ses horaires.


  void toggleDay(RentalDay d) {


    final i = _draft.availability.indexWhere((a) => a.day == d);



    if (i >= 0) {


      _draft.availability.removeAt(i);


    } else {



      _draft.availability.add(DayAvailability(day: d));


      _draft.availability.sort((a, b) => a.day.index.compareTo(b.day.index));



    }


    _changed();


  }





  void setDayStart(RentalDay d, int? minutes) {



    final a = availabilityFor(d);


    if (a == null) return;



    a.startMinutes = minutes;


    _changed();


  }





  void setDayEnd(RentalDay d, int? minutes) {


    final a = availabilityFor(d);



    if (a == null) return;


    a.endMinutes = minutes;



    _changed();


  }




  /// Copie les horaires d'un jour sur tous les jours sélectionnés.


  void copyHoursToSelectedDays(RentalDay from) {



    final src = availabilityFor(from);


    if (src == null) return;


    for (final a in _draft.availability) {


      a.startMinutes = src.startMinutes;


      a.endMinutes = src.endMinutes;



    }


    _changed();



  }





  /// Renvoie un message d'erreur, ou null si la période a été ajoutée.


  String? addBlockedPeriod(DateTime? start, DateTime? end) {


    final error = validateBlockedPeriod(


      start: start,


      end: end,


      existing: _draft.blockedPeriods,


      today: DateTime.now(),


    );


    if (error != null) return error;


    _draft.blockedPeriods.add(


      BlockedPeriod(start: dateOnly(start!), end: dateOnly(end!)),


    );



    _draft.blockedPeriods.sort((a, b) => a.start.compareTo(b.start));


    _changed();


    return null;



  }





  void removeBlockedPeriod(String id) {


    _draft.blockedPeriods.removeWhere((p) => p.id == id);


    _changed();



  }





    bool isRentalUnitSelected(RentalUnit u) =>


      _draft.rentalRates.any((r) => r.unit == u);





  RentalRate? rentalRateFor(RentalUnit u) {


    for (final r in _draft.rentalRates) {



      if (r.unit == u) return r;


    }


    return null;



  }





  /// Ajoute ou retire une formule de location (seulement celles autorisées).


  void toggleRentalUnit(RentalUnit u) {


    if (!rentalUnitsFor(_draft.categoryId).contains(u)) return;



    final i = _draft.rentalRates.indexWhere((r) => r.unit == u);


    if (i >= 0) {



      _draft.rentalRates.removeAt(i);


    } else {


      _draft.rentalRates.add(RentalRate(unit: u));



      _draft.rentalRates.sort((a, b) => a.unit.index.compareTo(b.unit.index));


    }

    _changed();


  }


  void setRentalRatePrice(RentalUnit u, int? cents) {


    final r = rentalRateFor(u);


    if (r == null) return;



    r.priceCents = cents;


    _changed();



  }




  void setDescription(String v) {



    _draft.description = v;


    _changed();


  }





  void setCity(String v) {


    _draft.city = v;



    _changed();


  }





    void setPostalCode(String v) {


    _draft.postalCode = v;



    _refreshAdminArea();


    _changed();



  }





  /// Recalcule la zone administrative à partir du pays et du code postal.



  /// Vide si rien ne peut être déduit de façon fiable.


  void _refreshAdminArea() {


    final area = deriveAdminArea(



      countryCode: _draft.locationCountry ?? _draft.registrationCountry,


      postalCode: _draft.postalCode,



    );


    _draft.region = area.region;


    _draft.department = area.department;


    _draft.province = area.province;


    _draft.canton = area.canton;



  }


  void setLocationCountry(String code) {


    if (sellCountryByCode(code) == null) return;



    _draft.locationCountry = code;


    _refreshAdminArea();


    _changed();



  }





  // ----- Identification par plaque -----





  Future<void> lookupPlate() async {



    final plate = _draft.privateData.plate;


    final error = validatePlateInput(


      countryCode: _draft.registrationCountry,



      input: plate,


    );


    if (error != null || plate == null) {



      _lookupState = PlateLookupState.failed;


      _lookupMessage = error;


      _notify();



      return;


    }


    _lookupState = PlateLookupState.loading;


    _lookupMessage = null;


    _notify();



    try {


      final r = await services.plateLookup.lookup(



        countryCode: _draft.registrationCountry,


        plate: plate,


      );



      switch (r.status) {


        case PlateLookupStatus.unavailable:



          _lookupState = PlateLookupState.unavailable;


        case PlateLookupStatus.notFound:


          _lookupState = PlateLookupState.notFound;


        case PlateLookupStatus.failed:


          _lookupState = PlateLookupState.failed;


        case PlateLookupStatus.found:



          final v = r.vehicle;


          if (v != null) _applyHint(v);


          _lookupState = PlateLookupState.found;


      }


      _lookupMessage = r.message;


    } catch (_) {


      _lookupState = PlateLookupState.failed;


      _lookupMessage = "L'identification a échoué. Complétez les informations vous-même.";



    }


    _notify();


  }





  /// Ne remplit que les champs encore vides : l'utilisateur garde la main.


  void _applyHint(VehicleHint h) {


    if ((_draft.brand ?? '').trim().isEmpty && h.brand != null) {


      _draft.brand = h.brand;


    }



    if ((_draft.model ?? '').trim().isEmpty && h.model != null) {


      _draft.model = h.model;


    }



    if (_draft.year == null && h.year != null) _draft.year = h.year;


    if (_draft.fuel == null && h.fuel != null) _draft.fuel = h.fuel;



    h.specs.forEach((k, v) {


      _draft.specs.putIfAbsent(k, () => v);


    });



    _draft.identificationSource = IdentificationSource.service;


    _pruneSpecs();


  }





  // ----- Validation (confort : le serveur refait tout) -----





  List<String> _categoryIssues() {


    final r = rule;


    if (r == null) return ['Choisissez une catégorie.'];



    if (!r.enabled) return ['Cette catégorie sera bientôt disponible.'];


    return const [];



  }





   List<String> _identificationIssues() {



    final out = <String>[..._categoryIssues()];


    if (_draft.kind == null) out.add('Choisissez Vente ou Location.');



    final r = rule;


    if ((r?.showsRegistrationCountry ?? true) &&


        sellCountryByCode(_draft.registrationCountry) == null) {


      out.add("Choisissez le pays d'immatriculation.");


    }


    if (r != null && r.requiresPlate) {



      final e = validatePlateInput(


        countryCode: _draft.registrationCountry,


        input: _draft.privateData.plate,


      );


      if (e != null) out.add(e);


    }


    out.addAll(_identifierIssues());


    return out;



  }





  String? _fieldIssue(SellFieldRule f) {


    final v = _draft.specs[f.key];


    if (v == null) return f.isRequired ? '${f.label} : champ obligatoire.' : null;


    switch (f.type) {


      case SellFieldType.text:


        if (v is! String || v.trim().length > 100) {


          return '${f.label} : texte invalide.';


        }



        return null;


      case SellFieldType.integer:


        if (v is! int) return '${f.label} : nombre entier attendu.';


        if (f.min != null && v < f.min!) {


          return '${f.label} : minimum ${f.min}.';


        }


        if (f.max != null && v > f.max!) {


          return '${f.label} : maximum ${f.max}.';



        }


        return null;


      case SellFieldType.decimal:



        if (v is! num) return '${f.label} : nombre attendu.';


        if (f.min != null && v < f.min!) {


          return '${f.label} : minimum ${f.min}.';


        }


        if (f.max != null && v > f.max!) {



          return '${f.label} : maximum ${f.max}.';


        }


        return null;


      case SellFieldType.choice:


        if (v is! String || !f.choices.any((c) => c.value == v)) {



          return '${f.label} : choix invalide.';


        }


        return null;



      case SellFieldType.yesNo:

        if (v is! bool) return '${f.label} : choix invalide.';

        return null;

        

      case SellFieldType.intChoice:


        if (v is! int || !f.choices.any((c) => c.value == v.toString())) {


          return '${f.label} : choix invalide.';



        }

        return null;



    }


  }





    List<String> _characteristicsIssues() {


    final out = <String>[];


    final brand = (_draft.brand ?? '').trim();


    final model = (_draft.model ?? '').trim();


    if (brand.isEmpty) {


      out.add('Indiquez la marque.');


    } else if (brand.length > SellLimits.brandMax) {


      out.add('Marque trop longue.');



    }


    if (model.isEmpty) {


      out.add('Indiquez le modèle.');


    } else if (model.length > SellLimits.modelMax) {


      out.add('Modèle trop long.');



    }





    // Année, kilométrage et carburant : obligatoires par défaut,


    // sauf si la catégorie les rend facultatifs ou les masque.


    final r = rule;



    final yearMode = r?.yearMode ?? SellFieldMode.mandatory;


    final mileageMode = r?.mileageMode ?? SellFieldMode.mandatory;



    final fuelMode = r?.fuelMode ?? SellFieldMode.mandatory;





    final y = _draft.year;



    final maxYear = DateTime.now().year + 1;


    if (yearMode != SellFieldMode.hidden) {



      if (y == null) {


        if (yearMode == SellFieldMode.mandatory) {


          out.add("Indiquez l'année de mise en circulation.");



        }


      } else if (y < SellLimits.minYear || y > maxYear) {



        out.add('Année invalide.');


      }


    }



    final km = _draft.mileageKm;


    if (mileageMode != SellFieldMode.hidden) {


      if (km == null) {



        if (mileageMode == SellFieldMode.mandatory) {


          out.add('Indiquez le kilométrage.');



        }


       } else if (km < 0 || km > (r?.mileageMaxKm ?? SellLimits.maxMileageKm)) {


        out.add('Kilométrage invalide.');



      }


    }



    if (fuelMode == SellFieldMode.mandatory && _draft.fuel == null) {


      out.add('Choisissez le carburant.');


    }




    for (final f in visibleFields) {


      final e = _fieldIssue(f);


      if (e != null) out.add(e);



      final o = _otherDetailIssue(f);


      if (o != null) out.add(o);



    }


    return out;


  }





    List<String> _photosIssues() {



    if (!kPhotosStepReady) return const [];


    final n = _draft.photos.length;


    if (n < SellLimits.minPhotos) {



      final missing = SellLimits.minPhotos - n;


      return [


        missing == 1



            ? 'Il manque 1 photo : ajoutez au moins ${SellLimits.minPhotos} photos.'


            : 'Il manque $missing photos : ajoutez au moins ${SellLimits.minPhotos} photos.',


      ];


    }

    if (n > SellLimits.maxPhotos) {



      return ['Maximum ${SellLimits.maxPhotos} photos.'];


    }


    return const [];


  }





      List<String> _priceIssues() {


    final out = <String>[];


    if (_draft.kind == ListingKind.location) {



      final allowed = rentalUnitsFor(_draft.categoryId);


      if (_draft.rentalRates.isEmpty) {



        out.add('Choisissez au moins une formule de location.');


      }


      for (final r in _draft.rentalRates) {



        final p = r.priceCents;


        if (!allowed.contains(r.unit)) {



          out.add('${r.unit.label} : formule non proposée pour cette catégorie.');


        } else if (p == null || p <= 0) {


          out.add('${r.unit.priceLabel} : indiquez un prix supérieur à 0.');



        } else if (p > SellLimits.maxPriceCents) {


          out.add('${r.unit.priceLabel} : prix trop élevé.');



        }


      }


      out.addAll(_availabilityIssues());


      return out;


    }



    final p = _draft.priceCents;


    if (p == null || p <= 0) {


      out.add('Le prix est obligatoire.');


    } else if (p > SellLimits.maxPriceCents) {


      out.add('Le prix est trop élevé.');



    }


    return out;


  }





  List<String> _availabilityIssues() {


    final out = <String>[];



    if (_draft.availability.isEmpty) {


      out.add('Choisissez au moins un jour de disponibilité.');


    }



    for (final a in _draft.availability) {


      final s = a.startMinutes;


      final e = a.endMinutes;


      if (s == null || e == null) {


        out.add("${a.day.label} : indiquez l'heure de début et l'heure de fin.");



      } else if (e <= s) {


        out.add(


          "${a.day.label} : l'heure de fin doit être après l'heure de début.",



        );


      }


    }



    for (final p in _draft.blockedPeriods) {


      if (p.end.isBefore(p.start)) {


        out.add("Une période d'indisponibilité est incohérente : la fin précède le début.");


      }


    }



    return out;


  }





    List<String> _descriptionIssues() {


    if (textContainsPlate(_draft.description, _draft.privateData.plate)) {


      return ["La description ne doit pas contenir la plaque d'immatriculation."];



    }


    final len = _draft.description.trim().length;


    if (len < SellLimits.descriptionMin) {



      return ['La description doit contenir au moins ${SellLimits.descriptionMin} caractères.'];


    }



    if (len > SellLimits.descriptionMax) {


      return ['La description ne peut pas dépasser ${SellLimits.descriptionMax} caractères.'];


    }



    return const [];


  }





    List<String> _locationIssues() {


    final out = <String>[];


    final city = _draft.city.trim();


    if (city.length < SellLimits.cityMin) {


      out.add('Indiquez la ville.');


    } else if (city.length > SellLimits.cityMax) {


      out.add('Nom de ville trop long.');


    }



    final e = validatePostalCode(


      countryCode: _draft.locationCountry ?? _draft.registrationCountry,


      input: _draft.postalCode,


    );


    if (e != null) out.add(e);



    return out;


  }




  List<String> issuesFor(SellStep s) {


    switch (s) {



      case SellStep.identification:


        return _identificationIssues();


      case SellStep.characteristics:


        return _characteristicsIssues();


         case SellStep.equipment:



        return _equipmentIssues();


      case SellStep.photos:



        return _photosIssues();


      case SellStep.price:


        return _priceIssues();



      case SellStep.description:


        return _descriptionIssues();


      case SellStep.location:



        return _locationIssues();


      case SellStep.review:


        return [for (final e in allIssues.entries) ...e.value];


    }


  }





    // ----- Règles ajoutées pour les catégories à champs avancés -----




  bool get _usesAdvancedFields {


    final r = rule;



    if (r == null) return false;


    return r.hasConditionalFields ||


        r.fields.any((f) => f.otherDetail) ||


        r.identifierFields.any((f) => f.otherDetail);


  }





  /// « Autre » choisi : la précision est obligatoire.


  String? _otherDetailIssue(SellFieldRule f) {



    if (!f.otherDetail || _draft.specs[f.key] != 'other') return null;


    final detail = _draft.specs['${f.key}_other'];


    if (detail is! String || detail.trim().isEmpty) {


      return '${f.label} : précisez votre choix.';


    }



    if (detail.trim().length > 100) {


      return '${f.label} : précision trop longue (100 caractères maximum).';



    }


    return null;


  }


  List<String> _identifierIssues() {


    final out = <String>[];


    for (final f in visibleIdentifierFields) {


      if (f.isPrivate) {



        final v = _draft.privateData.fields[f.key] ?? '';


        if (v.isEmpty && f.isRequired) {


          out.add('${f.label} : champ obligatoire.');


        } else if (v.length > 40) {


          out.add('${f.label} : 40 caractères maximum.');


        }



      } else {


        final e = _fieldIssue(f);


        if (e != null) out.add(e);


      }


      final o = _otherDetailIssue(f);


      if (o != null) out.add(o);


    }


    return out;



  }





  List<String> _equipmentIssues() {



    if (!(rule?.allowsOtherEquipment ?? false)) return const [];


    if (_draft.otherEquipment.trim().length > 300) {



      return ['Autres équipements : 300 caractères maximum.'];


    }


    return const [];



  }





  /// Problèmes de toutes les étapes (hors vérification finale).


  Map<SellStep, List<String>> get allIssues {


    final out = <SellStep, List<String>>{};



    for (final s in SellStep.values) {


      if (s == SellStep.review) continue;



      final i = issuesFor(s);


      if (i.isNotEmpty) out[s] = i;


    }


    return out;


  }




  List<String> get currentIssues {


    if (_step == SellStep.identification && _identificationScreen == 0) {



      return _categoryIssues();


    }


    return issuesFor(_step);


  }





  bool get canContinue => currentIssues.isEmpty;





  // ----- Navigation dans le parcours -----




  bool tryContinue() {


    if (currentIssues.isNotEmpty) {



      _showIssues = true;


      _notify();


      return false;



    }

    _showIssues = false;


    if (_step == SellStep.identification && _identificationScreen == 0) {


      _identificationScreen = 1;



    } else if (_step != SellStep.review) {


      _step = SellStep.values[_step.index + 1];



      if (_step.index > _furthest) _furthest = _step.index;


    }


    _notify();



    return true;


  }





  /// Renvoie false quand il n'y a plus d'écran précédent :


  /// l'écran doit alors proposer de quitter le parcours.



  bool back() {


    _showIssues = false;



    if (_step == SellStep.identification) {


      if (_identificationScreen == 1) {


        _identificationScreen = 0;


        _notify();


        return true;



      }


      return false;


    }



    _step = SellStep.values[_step.index - 1];


    _notify();


    return true;


  }





  bool canJumpTo(SellStep s) => s.index <= _furthest;





  /// Pour « Modifier mes informations » depuis la vérification.


  void jumpTo(SellStep s) {


    if (!canJumpTo(s)) return;



    _step = s;


    if (s == SellStep.identification) {



      _identificationScreen = _draft.categoryId == null ? 0 : 1;


    }



    _showIssues = false;


    _notify();


  }



  // ----- Enregistrement et publication (jamais simulés) -----




  Future<bool> saveDraft() async {


    if (_saving) return false;


    _saving = true;


    _saveMessage = null;


    _notify();



    try {


      final saved = await services.drafts.saveDraft(_draft);


      _draft.id = saved.id;



      _draft.createdAt = saved.createdAt;


      _draft.status = saved.status;


      _saveMessage = 'Brouillon enregistré.';



      return true;


    } on SellNotConnected {



      _saveMessage =


          "Enregistrement impossible : Blaivo n'est pas encore connecté. Vos informations restent seulement sur cet écran.";


      return false;



    } catch (_) {


      _saveMessage = "Le brouillon n'a pas pu être enregistré.";



      return false;


    } finally {


      _saving = false;


      _notify();


    }



  }





  Future<void> publish() async {



    if (_publishState == PublishState.publishing) return;


    if (allIssues.isNotEmpty) {


      _publishState = PublishState.invalid;


      _publishMessage = 'Complétez les informations manquantes avant de publier.';


      _notify();



      return;


    }


    _publishState = PublishState.publishing;


    _publishMessage = null;


    _notify();


    try {



      for (final p in _draft.photos) {


        if (p.storagePath == null) {


          p.storagePath = await services.photos.upload(p);



        }


      }


      final result = await services.publisher.publish(_draft);


      _draft.id = result.listingId;


      _draft.status = result.status;



      _publishState = PublishState.published;


    } on SellNotConnected {


      _publishState = PublishState.notConnected;



      _publishMessage =


          "Publication impossible : Blaivo n'est pas encore connecté. Rien n'a été enregistré ni publié.";


    } on SellRejected catch (e) {


      _publishState = PublishState.rejected;


      _publishMessage = e.reasons.join('\n');



    } catch (_) {


      _publishState = PublishState.failed;


      _publishMessage = "La publication a échoué. Réessayez plus tard.";


    }


    _notify();



  }





  /// Repart d'un brouillon vide (après avoir quitté le parcours).



  void reset() {


    _draft = ListingDraft();


    _step = SellStep.identification;


    _identificationScreen = 0;


    _furthest = 0;



    _showIssues = false;


    _lookupState = PlateLookupState.idle;


    _lookupMessage = null;


    _publishState = PublishState.idle;


    _publishMessage = null;



    _saveMessage = null;


    _notify();


  }





  @override



  void dispose() {


    _disposed = true;


    super.dispose();


  }

}


