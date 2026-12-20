import 'package:blaivo/features/home/sell_models.dart';

// Les « contrats » du parcours Vendre. Les écrans ne parlent QU'À ces
// contrats, jamais à Supabase. Chaque contrat a ici une version
// « non connectée » qui n'invente rien et n'enregistre rien.

/// La fonction demandée n'est pas encore reliée à une base.
class SellNotConnected implements Exception {
  const SellNotConnected();
}

/// Le serveur a refusé l'annonce (règles, abus). Raisons lisibles par l'utilisateur.
class SellRejected implements Exception {
  const SellRejected(this.reasons);
  final List<String> reasons;
}

// ---------- 1. Identification par plaque ----------

enum PlateLookupStatus { unavailable, notFound, found, failed }

/// Suggestions de préremplissage. L'utilisateur peut tout corriger.
class VehicleHint {
  const VehicleHint({
    this.brand,
    this.model,
    this.year,
    this.fuel,
    this.specs = const {},
  });
  final String? brand;
  final String? model;
  final int? year;
  final FuelType? fuel;
  final Map<String, Object> specs;
}

class PlateLookupResult {
  const PlateLookupResult(this.status, {this.vehicle, this.message});
  final PlateLookupStatus status;
  final VehicleHint? vehicle;
  final String? message;

  static const PlateLookupResult unavailable = PlateLookupResult(
    PlateLookupStatus.unavailable,
    message:
        "L'identification automatique n'est pas encore disponible. Complétez les informations vous-même.",
  );
}

/// Plus tard : appel à un serveur Blaivo qui détient la clé du vrai service.
/// La clé ne sera JAMAIS dans l'application.
abstract class PlateLookupService {
  bool get isAvailable;
  Future<PlateLookupResult> lookup({
    required String countryCode,
    required String plate,
  });
}

class NotConnectedPlateLookupService implements PlateLookupService {
  const NotConnectedPlateLookupService();

  @override
  bool get isAvailable => false;

  @override
  Future<PlateLookupResult> lookup({
    required String countryCode,
    required String plate,
  }) async =>
      PlateLookupResult.unavailable;
}

// ---------- 2. Brouillon ----------

abstract class DraftService {
  bool get isConnected;
  Future<ListingDraft?> loadMyDraft();

  /// Renvoie le brouillon avec l'identifiant et la date donnés par le serveur.
  Future<ListingDraft> saveDraft(ListingDraft draft);
  Future<void> deleteDraft(String draftId);
}

class NotConnectedDraftService implements DraftService {
  const NotConnectedDraftService();

  @override
  bool get isConnected => false;
  @override
  Future<ListingDraft?> loadMyDraft() async => null;
  @override
  Future<ListingDraft> saveDraft(ListingDraft draft) =>
      throw const SellNotConnected();
  @override
  Future<void> deleteDraft(String draftId) => throw const SellNotConnected();
}

// ---------- 3. Publication ----------

class PublishResult {
  const PublishResult({required this.listingId, required this.status});
  final String listingId;
  final ListingStatus status;
}

/// Le serveur doit refaire toutes les validations, fixer le vendeur d'après
/// la session, choisir le statut, et appliquer les limites anti-abus.
abstract class PublishService {
  bool get isConnected;
  Future<PublishResult> publish(ListingDraft draft);
}

class NotConnectedPublishService implements PublishService {
  const NotConnectedPublishService();

  @override
  bool get isConnected => false;
  @override
  Future<PublishResult> publish(ListingDraft draft) =>
      throw const SellNotConnected();
}

// ---------- 4. Photos ----------

abstract class PhotoStorageService {
  bool get isConnected;

  /// Renvoie le chemin dans le stockage. Le serveur contrôle le type et la
  /// taille du fichier et retire les informations de position cachées.
  Future<String> upload(DraftPhoto photo);
  Future<void> remove(String storagePath);
}

class NotConnectedPhotoStorageService implements PhotoStorageService {
  const NotConnectedPhotoStorageService();

  @override
  bool get isConnected => false;
  @override
  Future<String> upload(DraftPhoto photo) => throw const SellNotConnected();
  @override
  Future<void> remove(String storagePath) => throw const SellNotConnected();
}

// ---------- Point de branchement unique ----------

class SellServices {
  const SellServices({
    required this.plateLookup,
    required this.drafts,
    required this.publisher,
    required this.photos,
  });

  /// Aucun service relié : rien n'est simulé.
  const SellServices.notConnected()
      : plateLookup = const NotConnectedPlateLookupService(),
        drafts = const NotConnectedDraftService(),
        publisher = const NotConnectedPublishService(),
        photos = const NotConnectedPhotoStorageService();

  final PlateLookupService plateLookup;
  final DraftService drafts;
  final PublishService publisher;
  final PhotoStorageService photos;

  bool get isFullyConnected =>
      drafts.isConnected && publisher.isConnected && photos.isConnected;
}
