import 'package:blaivo/features/home/sell_models.dart';
import 'package:blaivo/features/home/sell_rules.dart';

// Aides de saisie du parcours Vendre : fonctions pures, sans interface.
// Le serveur devra refaire tous ces contrôles.

/// 1299000 -> "12990", 1299050 -> "12990,50".
String centsToInputText(int cents) {
  final euros = cents ~/ 100;
  final rest = cents % 100;
  return rest == 0 ? '$euros' : '$euros,${rest.toString().padLeft(2, '0')}';
}

/// Message d'erreur pour un montant saisi, ou null.
/// Un champ vide n'est pas une erreur ici : l'obligation est contrôlée par l'étape.
String? validateEuroInput(String raw) {
  final v = raw.trim();
  if (v.isEmpty) return null;
  final cents = parseEuroToCents(v);
  if (cents == null) return 'Montant invalide. Exemples : 12990 ou 12990,50';
  if (cents <= 0) return 'Le montant doit être supérieur à 0.';
  if (cents > SellLimits.maxPriceCents) return 'Montant trop élevé.';
  return null;
}

/// Vrai si le texte contient la plaque (espaces, tirets et points ignorés).
/// Les plaques de moins de 5 caractères sont ignorées (trop de faux positifs).
bool textContainsPlate(String text, String? plate) {
  if (plate == null || plate.length < 5) return false;
  return normalizePlate(text).contains(plate);
}
