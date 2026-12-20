import 'dart:typed_data';

import 'package:blaivo/features/home/blaivo_browse_page.dart' show Listing;

// Modèles et accès aux données du profil.
// Aucune base n'est connectée : NotConnectedProfileRepository ne renvoie rien
// et n'enregistre rien. Les pages ne parlent JAMAIS directement à Supabase :
// seule une classe qui implémente ProfileRepository le fera plus tard.

// ---------- Type de compte ----------

enum AccountType { particulier, professionnel }

extension AccountTypeLabel on AccountType {
  String get label => switch (this) {
        AccountType.particulier => 'Particulier',
        AccountType.professionnel => 'Professionnel',
      };
  String get dbValue => name; // 'particulier' | 'professionnel'
}

AccountType accountTypeFromDb(String? v) =>
    v == 'professionnel' ? AccountType.professionnel : AccountType.particulier;

// ---------- Profil ----------

class UserProfile {
  const UserProfile({
    required this.id,
    required this.accountType,
    required this.memberSince,
    this.displayName,
    this.avatarUrl,
    this.activeListingsCount = 0,
    this.favoritesCount = 0,
    this.ratingAverage,
    this.reviewCount = 0,
  });

  final String id;
  final AccountType accountType;
  final DateTime memberSince;
  final String? displayName;
  final String? avatarUrl;
  final int activeListingsCount;
  final int favoritesCount;

  /// Moyenne sur 5, calculée par le SERVEUR. Null = aucun avis.
  final double? ratingAverage;
  final int reviewCount;

  /// Colonnes attendues (vue SQL côté serveur) : id, account_type,
  /// created_at, display_name, avatar_url, active_listings_count,
  /// favorites_count, rating_average, review_count.
  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        id: j['id'] as String,
        accountType: accountTypeFromDb(j['account_type'] as String?),
        memberSince: DateTime.parse(j['created_at'] as String),
        displayName: j['display_name'] as String?,
        avatarUrl: j['avatar_url'] as String?,
        activeListingsCount: (j['active_listings_count'] as num?)?.toInt() ?? 0,
        favoritesCount: (j['favorites_count'] as num?)?.toInt() ?? 0,
        ratingAverage: (j['rating_average'] as num?)?.toDouble(),
        reviewCount: (j['review_count'] as num?)?.toInt() ?? 0,
      );
}

/// Ce que l'utilisateur a le droit de modifier lui-même.
/// Jamais d'identifiant, de note ni de compteur : le serveur les refuse.
class ProfileUpdate {
  const ProfileUpdate({required this.displayName});
  final String displayName;

  Map<String, dynamic> toJson() => {'display_name': displayName};
}

const int minDisplayNameLength = 2;
const int maxDisplayNameLength = 30;

/// Contrôle de confort pour l'utilisateur. Le serveur refait les contrôles.
String? validateDisplayName(String? value) {
  final v = (value ?? '').trim();
  if (v.length < minDisplayNameLength) {
    return 'Entrez au moins $minDisplayNameLength caractères.';
  }
  if (v.length > maxDisplayNameLength) {
    return 'Maximum $maxDisplayNameLength caractères.';
  }
  return null;
}

// ---------- Avis ----------

enum ReviewKind { vente, location }

extension ReviewKindLabel on ReviewKind {
  String get label => this == ReviewKind.vente ? 'Vente' : 'Location';
  String get dbValue => name; // 'vente' | 'location'
}

ReviewKind reviewKindFromDb(String? v) =>
    v == 'location' ? ReviewKind.location : ReviewKind.vente;

/// Un avis. Il ne peut exister que pour une transaction confirmée par les
/// deux parties. Cette règle est imposée par le serveur, pas par l'application.
class Review {
  const Review({
    required this.id,
    required this.reviewedUserId,
    required this.authorId,
    required this.transactionId,
    required this.authorName,
    required this.rating,
    required this.createdAt,
    required this.kind,
    this.comment,
  });

  final String id;
  final String reviewedUserId; // la personne évaluée
  final String authorId; // l'auteur
  final String transactionId; // la vente ou la location concernée
  final String authorName;
  final int rating; // 1 à 5
  final DateTime createdAt;
  final ReviewKind kind;
  final String? comment;

  factory Review.fromJson(Map<String, dynamic> j) {
    final name = ((j['author_name'] as String?) ?? '').trim();
    return Review(
      id: j['id'] as String,
      reviewedUserId: j['reviewed_user_id'] as String,
      authorId: j['author_id'] as String,
      transactionId: j['transaction_id'] as String,
      authorName: name.isEmpty ? 'Utilisateur Blaivo' : name,
      rating: (j['rating'] as num).toInt(),
      createdAt: DateTime.parse(j['created_at'] as String),
      kind: reviewKindFromDb(j['kind'] as String?),
      comment: j['comment'] as String?,
    );
  }
}

const int maxReviewCommentLength = 1000;

/// Contrôle de confort. Le serveur refait tous les contrôles.
String? validateReviewInput({required int rating, String? comment}) {
  if (rating < 1 || rating > 5) return 'La note doit être entre 1 et 5.';
  if ((comment ?? '').trim().length > maxReviewCommentLength) {
    return 'Commentaire trop long (max $maxReviewCommentLength caractères).';
  }
  return null;
}

enum ReviewReportReason { insulte, spam, horsSujet, fauxAvis, autre }

extension ReviewReportReasonLabel on ReviewReportReason {
  String get label => switch (this) {
        ReviewReportReason.insulte => 'Propos injurieux ou haineux',
        ReviewReportReason.spam => 'Spam ou publicité',
        ReviewReportReason.horsSujet => 'Sans rapport avec la transaction',
        ReviewReportReason.fauxAvis => 'Faux avis',
        ReviewReportReason.autre => 'Autre raison',
      };
  String get dbValue => switch (this) {
        ReviewReportReason.insulte => 'insulte',
        ReviewReportReason.spam => 'spam',
        ReviewReportReason.horsSujet => 'hors_sujet',
        ReviewReportReason.fauxAvis => 'faux_avis',
        ReviewReportReason.autre => 'autre',
      };
}

// ---------- Dépôt ----------

class ProfileNotConnected implements Exception {
  const ProfileNotConnected();
}

abstract class ProfileRepository {
  /// Vrai seulement quand une vraie base est branchée.
  bool get isConnected;

  /// Profil du compte connecté. Null = personne n'est connecté.
  Future<UserProfile?> fetchMyProfile();

  /// Modifie le nom. Renvoie le profil mis à jour par le serveur.
  Future<UserProfile> updateMyProfile(ProfileUpdate update);

  /// Envoie la photo vers un stockage sécurisé, renvoie son adresse.
  /// Le serveur doit vérifier le type de fichier et la taille.
  Future<String> updateMyAvatar(Uint8List bytes, {required String contentType});

  Future<List<Listing>> fetchMyListings();
  Future<List<Listing>> fetchMyFavorites();

  Future<List<Review>> fetchReviews(String userId);

  Future<void> reportReview({
    required String reviewId,
    required ReviewReportReason reason,
    String? details,
  });

  /// Règles imposées par le SERVEUR (pas par l'application) :
  /// - la transaction doit être confirmée par les deux parties ;
  /// - on ne peut pas s'évaluer soi-même ;
  /// - un seul avis par personne et par transaction.
  Future<void> submitReview({
    required String transactionId,
    required int rating,
    String? comment,
  });

  Future<void> signOut();

  /// Suppression du compte : doit passer par une fonction serveur.
  Future<void> deleteMyAccount();
}

/// Aucune base connectée : rien n'est inventé, rien ne s'enregistre.
class NotConnectedProfileRepository implements ProfileRepository {
  const NotConnectedProfileRepository();

  @override
  bool get isConnected => false;
  @override
  Future<UserProfile?> fetchMyProfile() async => null;
  @override
  Future<UserProfile> updateMyProfile(ProfileUpdate update) =>
      throw const ProfileNotConnected();
  @override
  Future<String> updateMyAvatar(Uint8List bytes,
          {required String contentType}) =>
      throw const ProfileNotConnected();
  @override
  Future<List<Listing>> fetchMyListings() async => const [];
  @override
  Future<List<Listing>> fetchMyFavorites() async => const [];
  @override
  Future<List<Review>> fetchReviews(String userId) async => const [];
  @override
  Future<void> reportReview({
    required String reviewId,
    required ReviewReportReason reason,
    String? details,
  }) =>
      throw const ProfileNotConnected();
  @override
  Future<void> submitReview({
    required String transactionId,
    required int rating,
    String? comment,
  }) =>
      throw const ProfileNotConnected();
  @override
  Future<void> signOut() => throw const ProfileNotConnected();
  @override
  Future<void> deleteMyAccount() => throw const ProfileNotConnected();
}

// ---------- Aides d'affichage ----------

String formatRating(double v) => v.toStringAsFixed(1).replaceAll('.', ',');
