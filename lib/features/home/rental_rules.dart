import 'package:blaivo/features/home/sell_models.dart';

// Règles et textes de la LOCATION (formules et tarifs).
// Aucune donnée, aucune requête : seulement des règles et des libellés.
// Les disponibilités et les règles de réservation viendront ici plus tard.

const List<RentalUnit> _allRentalUnits = [
  RentalUnit.hour,
  RentalUnit.halfDay,
  RentalUnit.day,
  RentalUnit.week,
  RentalUnit.month,
];

const List<RentalUnit> _longRentalUnits = [
  RentalUnit.day,
  RentalUnit.week,
  RentalUnit.month,
];

const Set<String> _categoriesWithShortRentals = {
  'voitures',
  'motos',
  'scooters',
  'utilitaires',
  'vélos',
};

/// Formules proposées selon la catégorie, dans l'ordre d'affichage.
List<RentalUnit> rentalUnitsFor(String? categoryId) =>
    _categoriesWithShortRentals.contains(categoryId)
        ? _allRentalUnits
        : _longRentalUnits;

extension RentalUnitText on RentalUnit {
  String get label => switch (this) {
        RentalUnit.hour => "À l'heure",
        RentalUnit.halfDay => 'À la demi-journée',
        RentalUnit.day => 'À la journée',
        RentalUnit.week => 'À la semaine',
        RentalUnit.month => 'Au mois',
      };

  String get priceLabel => switch (this) {
        RentalUnit.hour => "Tarif à l'heure",
        RentalUnit.halfDay => 'Tarif à la demi-journée',
        RentalUnit.day => 'Tarif à la journée',
        RentalUnit.week => 'Tarif à la semaine',
        RentalUnit.month => 'Tarif au mois',
      };

  String get unitName => switch (this) {
        RentalUnit.hour => 'heure',
        RentalUnit.halfDay => 'demi-journée',
        RentalUnit.day => 'jour',
        RentalUnit.week => 'semaine',
        RentalUnit.month => 'mois',
      };

  String get priceSuffix => '€ / $unitName';

  /// Définitions provisoires, à confirmer avant la mise en ligne.
  String get definition => switch (this) {
        RentalUnit.hour => 'Heure : 1 heure',
        RentalUnit.halfDay => 'Demi-journée : 4 heures',
        RentalUnit.day => 'Journée : 24 heures à partir de la récupération',
        RentalUnit.week => 'Semaine : 7 jours',
        RentalUnit.month => 'Mois : 30 jours',
      };

  String get priceHint => switch (this) {
        RentalUnit.hour => 'Ex : 15',
        RentalUnit.halfDay => 'Ex : 50',
        RentalUnit.day => 'Ex : 80',
        RentalUnit.week => 'Ex : 450',
        RentalUnit.month => 'Ex : 1 400',
      };
}

// ---------- Disponibilités du propriétaire ----------

extension RentalDayText on RentalDay {
  String get label => switch (this) {
        RentalDay.monday => 'Lundi',
        RentalDay.tuesday => 'Mardi',
        RentalDay.wednesday => 'Mercredi',
        RentalDay.thursday => 'Jeudi',
        RentalDay.friday => 'Vendredi',
        RentalDay.saturday => 'Samedi',
        RentalDay.sunday => 'Dimanche',
      };
}

String formatDateFr(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Règles d'une période d'indisponibilité.
/// Renvoie un message d'erreur, ou null si la période est acceptable.
String? validateBlockedPeriod({
  required DateTime? start,
  required DateTime? end,
  required List<BlockedPeriod> existing,
  required DateTime today,
}) {
  if (start == null) return 'Choisissez la date de début.';
  if (end == null) return 'Choisissez la date de fin.';
  final s = dateOnly(start);
  final e = dateOnly(end);
  if (e.isBefore(s)) {
    return 'La date de fin doit être postérieure ou égale à la date de début.';
  }
  if (s.isBefore(dateOnly(today))) {
    return 'La période ne peut pas commencer dans le passé.';
  }
  for (final p in existing) {
    if (!s.isAfter(p.end) && !e.isBefore(p.start)) {
      return 'Cette période chevauche une période déjà ajoutée.';
    }
  }
  return null;
}
