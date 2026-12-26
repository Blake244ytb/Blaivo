import 'dart:convert';
import 'dart:math';

import 'package:blaivo/features/home/sell_models.dart';

// Enveloppe d'un brouillon « Vendre » : l'instantané prêt à être enregistré.
//
// Ce fichier ne lit ni n'écrit AUCUN fichier, ne chiffre rien et ne parle ni à
// l'interface ni à une base de données. Il sépare strictement :
//  1. les métadonnées locales (version, identifiants, dates, étape) ;
//  2. les données du brouillon, SANS donnée privée, et les photos
//     (identifiant, nom de fichier relatif, position, couverture seulement) ;
//  3. les données privées, tenues à part en mémoire : elles n'apparaissent
//     JAMAIS dans toJson() ni dans toJsonString(). Leur écriture sur
//     l'appareil attendra que le chiffrement soit opérationnel.

/// Version du format. Tout changement incompatible l'incrémente.
const int kDraftSchemaVersion = 1;

/// Taille maximale acceptée à la lecture (en caractères, environ 1 Mo).
const int kDraftMaxEnvelopeChars = 1000000;

/// Propriétaire d'un brouillon tant qu'aucun compte n'existe.
const String kDefaultDraftOwnerRef = 'device';

// Jetons sûrs : ils serviront de noms de dossier ou de fichier. Aucun
// séparateur de dossier n'est accepté (par l'expression) et aucune séquence
// « .. » non plus (par les fonctions de contrôle ci-dessous).
final RegExp _safeToken = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$');
final RegExp _safePhotoName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,99}$');
final RegExp _stepName = RegExp(r'^[A-Za-z][A-Za-z0-9_]{0,39}$');

/// Clés qui ne doivent JAMAIS figurer dans les données en clair, à aucun
/// niveau d'imbrication (filet de sécurité en plus de la séparation).
const Set<String> _forbiddenClearKeys = {
  'plate',
  'plate_country',
  'vin',
  'identifiers',
  'frame_number',
  'marking_number',
};

/// Vrai si [value] peut servir de nom de dossier : pas de séparateur de
/// dossier et pas de séquence « .. ».
bool isSafeDraftToken(String value) =>
    _safeToken.hasMatch(value) && !value.contains('..');

/// Vrai si [value] peut servir de nom de fichier de photo : pas de séparateur
/// de dossier et pas de séquence « .. ».
bool _isSafePhotoName(String value) =>
    _safePhotoName.hasMatch(value) && !value.contains('..');

/// Identifiant local aléatoire d'un brouillon (128 bits, 32 hexadécimaux).
String newDraftLocalId() {
  final random = Random.secure();
  final buffer = StringBuffer();
  for (var i = 0; i < 32; i++) {
    buffer.write(random.nextInt(16).toRadixString(16));
  }
  return buffer.toString();
}

// ---------- Outils internes ----------
// Les avertissements ne contiennent QUE des noms de champs, jamais de valeurs.

void _addWarning(List<String>? warnings, String field) {
  if (warnings != null && !warnings.contains(field)) warnings.add(field);
}

/// Convertit en entier SANS rien tronquer : un entier est accepté, un nombre à
/// virgule n'est accepté que s'il vaut exactement un entier (3.0 devient 3).
/// Les décimaux (0.5), les valeurs non finies et les nombres trop grands pour
/// être exacts sont refusés (null).
int? _toInt(Object? v) {
  if (v is int) return v;
  if (v is num &&
      v.isFinite &&
      v.abs() <= 9007199254740992 &&
      v == v.truncateToDouble()) {
    return v.toInt();
  }
  return null;
}

/// Copie profonde d'une structure JSON (aucun lien avec l'original).
Object? _copyJson(Object? node) {
  if (node is Map) {
    final out = <String, dynamic>{};
    for (final e in node.entries) {
      final k = e.key;
      if (k is String) out[k] = _copyJson(e.value);
    }
    return out;
  }
  if (node is List) return [for (final e in node) _copyJson(e)];
  return node;
}

/// Copie profonde SANS les clés privées, à tous les niveaux (objets et listes).
Object? _stripPrivate(Object? node) {
  if (node is Map) {
    final out = <String, dynamic>{};
    for (final e in node.entries) {
      final k = e.key;
      if (k is! String) continue;
      if (_forbiddenClearKeys.contains(k.toLowerCase())) continue;
      out[k] = _stripPrivate(e.value);
    }
    return out;
  }
  if (node is List) return [for (final e in node) _stripPrivate(e)];
  return node;
}

bool _containsForbiddenKey(Object? node) {
  if (node is Map) {
    for (final e in node.entries) {
      final k = e.key;
      if (k is String && _forbiddenClearKeys.contains(k.toLowerCase())) {
        return true;
      }
      if (_containsForbiddenKey(e.value)) return true;
    }
    return false;
  }
  if (node is List) {
    for (final e in node) {
      if (_containsForbiddenKey(e)) return true;
    }
  }
  return false;
}

/// Copie profonde et FIGÉE : toutes les maps et listes, y compris celles qui
/// sont imbriquées, sont non modifiables (une tentative de modification lève
/// une erreur). Les valeurs simples (texte, nombre, booléen) sont immuables.
Object? _freeze(Object? node) {
  if (node is Map) {
    final out = <String, dynamic>{};
    for (final e in node.entries) {
      final k = e.key;
      if (k is String) out[k] = _freeze(e.value);
    }
    return Map<String, dynamic>.unmodifiable(out);
  }
  if (node is List) {
    return List<dynamic>.unmodifiable([for (final e in node) _freeze(e)]);
  }
  return node;
}

Map<String, dynamic> _freezeMap(Map<String, dynamic> map) =>
    _freeze(map) as Map<String, dynamic>;

List<Map<String, dynamic>> _freezePhotos(List<Map<String, dynamic>> photos) =>
    List<Map<String, dynamic>>.unmodifiable([
      for (final p in photos) _freezeMap(p),
    ]);

/// Vrai s'il y a au moins UNE VRAIE donnée privée : une plaque, un VIN ou un
/// identifiant privé non vide. Le pays de la plaque (plate_country) seul n'en
/// est pas une : il est déjà public (registration_country) et n'identifie
/// personne.
bool _hasRealPrivateData(Map<String, dynamic> privateMap) {
  bool filled(Object? v) => v is String && v.trim().isNotEmpty;
  if (filled(privateMap['plate'])) return true;
  if (filled(privateMap['vin'])) return true;
  final ids = privateMap['identifiers'];
  if (ids is Map) {
    for (final v in ids.values) {
      if (filled(v)) return true;
    }
  }
  return false;
}

// ---------- Photos : nettoyage et contrôle ----------

class _PhotoEntry {
  _PhotoEntry({
    required this.id,
    required this.fileName,
    required this.position,
    required this.index,
    required this.cover,
  });

  final String id;
  final String fileName;
  int position;
  final int index; // rang d'origine dans la liste lue
  bool cover;
}

/// Nettoie une liste de photos. Pour chaque photo, ne garde QUE : identifiant,
/// nom de fichier relatif, position et couverture. Aucun chemin complet,
/// aucun contenu.
///
/// Identifiants : tout texte non vide de 64 caractères au plus est accepté.
/// Cela couvre les anciens identifiants (« local-12 ») comme les nouveaux
/// (« ph- » suivi de 16 caractères hexadécimaux). Un identifiant en double est
/// ignoré et signalé ('photos.duplicate').
///
/// Couverture : dans l'application (sell_models.dart), la couverture est la
/// photo en PREMIÈRE position ; le modèle n'a pas d'autre indicateur.
/// - Les positions et la valeur de `is_cover` ENREGISTRÉES sont conservées :
///   rien n'est recalculé, aucune photo n'est désignée d'office comme couverture.
/// - L'ordre suit les positions (à égalité : l'ordre d'origine).
/// - Il y a AU PLUS UNE couverture ('photos.multiple_cover' si le fichier en
///   désigne plusieurs : la première, par position, est conservée).
/// - Cas normal (couverture marquée en première position, ou aucune couverture
///   marquée) : l'ordre et les positions ne sont JAMAIS modifiés.
/// - Cas incohérent seulement : une couverture marquée qui n'est pas la
///   première est remontée en tête et les positions sont renumérotées
///   ('photos.cover_reordered').
List<Map<String, dynamic>> _cleanPhotos(Object? raw, List<String>? warnings) {
  if (raw == null) return <Map<String, dynamic>>[];
  if (raw is! List) {
    _addWarning(warnings, 'photos');
    return <Map<String, dynamic>>[];
  }

  final entries = <_PhotoEntry>[];
  final seen = <String>{};
  for (var i = 0; i < raw.length; i++) {
    final item = raw[i];
    if (item is! Map) {
      _addWarning(warnings, 'photos.item');
      continue;
    }
    final id = item['id'];
    if (id is! String || id.trim().isEmpty || id.length > 64) {
      _addWarning(warnings, 'photos.id');
      continue;
    }
    final name = item['file_name'];
    if (name is! String || !_isSafePhotoName(name)) {
      _addWarning(warnings, 'photos.file_name');
      continue;
    }
    if (!seen.add(id)) {
      _addWarning(warnings, 'photos.duplicate');
      continue;
    }
    final positionRaw = item['position'];
    final position = _toInt(positionRaw);
    if (positionRaw != null && position == null) {
      _addWarning(warnings, 'photos.position');
    }
    final coverRaw = item['is_cover'];
    if (coverRaw != null && coverRaw is! bool) {
      _addWarning(warnings, 'photos.is_cover');
    }
    entries.add(
      _PhotoEntry(
        id: id,
        fileName: name,
        position: position ?? i,
        index: i,
        cover: coverRaw == true,
      ),
    );
  }

  entries.sort(
    (a, b) => a.position != b.position
        ? a.position.compareTo(b.position)
        : a.index.compareTo(b.index),
  );

  // Au plus une couverture : la première par position est conservée.
  final covers = <_PhotoEntry>[
    for (final e in entries)
      if (e.cover) e,
  ];
  if (covers.length > 1) {
    _addWarning(warnings, 'photos.multiple_cover');
    for (var k = 1; k < covers.length; k++) {
      covers[k].cover = false;
    }
  }
  // Une couverture marquée qui n'est pas la première est remontée en tête.
  if (covers.isNotEmpty) {
    final cover = covers.first;
    if (!identical(entries.first, cover)) {
      _addWarning(warnings, 'photos.cover_reordered');
      entries.remove(cover);
      entries.insert(0, cover);
      for (var k = 0; k < entries.length; k++) {
        entries[k].position = k;
      }
    }
  }

  return [
    for (final e in entries)
      {
        'id': e.id,
        'file_name': e.fileName,
        'position': e.position,
        'is_cover': e.cover,
      },
  ];
}

DateTime? _parseDate(Object? raw, String field, List<String> warnings) {
  if (raw is String) {
    final parsed = DateTime.tryParse(raw);
    if (parsed != null) return parsed.toUtc();
  }
  _addWarning(warnings, field);
  return null;
}

// ---------- État du formulaire ----------

/// Où l'utilisateur s'était arrêté. Les étapes sont enregistrées par leur NOM
/// (elles sont définies dans le contrôleur) : le contrôleur vérifiera les noms.
/// Cette classe est immuable.
class DraftFormState {
  const DraftFormState({
    this.step = 'identification',
    String? furthestStep,
    this.identificationScreen = 0,
  }) : furthestStep = furthestStep ?? step;

  /// Nom de l'étape en cours.
  final String step;

  /// Nom de l'étape la plus avancée déjà atteinte.
  final String furthestStep;

  /// 0 = grille des catégories, 1 = détails de l'identification.
  final int identificationScreen;

  Map<String, dynamic> toJson() => {
        'step': step,
        'furthest_step': furthestStep,
        'identification_screen': identificationScreen,
      };

  /// Lecture tolérante : une valeur invalide revient à la valeur sûre.
  static DraftFormState fromJson(Object? raw, {List<String>? warnings}) {
    if (raw == null) return const DraftFormState();
    if (raw is! Map) {
      _addWarning(warnings, 'form_state');
      return const DraftFormState();
    }
    var step = 'identification';
    final stepRaw = raw['step'];
    if (stepRaw is String && _stepName.hasMatch(stepRaw)) {
      step = stepRaw;
    } else if (stepRaw != null) {
      _addWarning(warnings, 'form_state.step');
    }
    var furthest = step;
    final furthestRaw = raw['furthest_step'];
    if (furthestRaw is String && _stepName.hasMatch(furthestRaw)) {
      furthest = furthestRaw;
    } else if (furthestRaw != null) {
      _addWarning(warnings, 'form_state.furthest_step');
    }
    var screen = 0;
    final screenRaw = raw['identification_screen'];
    final screenInt = _toInt(screenRaw);
    if (screenInt == 0 || screenInt == 1) {
      screen = screenInt ?? 0;
    } else if (screenRaw != null) {
      _addWarning(warnings, 'form_state.identification_screen');
    }
    return DraftFormState(
      step: step,
      furthestStep: furthest,
      identificationScreen: screen,
    );
  }
}

// ---------- Résultat d'une restauration ----------

enum DraftRestoreStatus { complete, partial, unrecoverable }

enum DraftUnrecoverableReason {
  tooLarge,
  invalidJson,
  invalidVersion,
  unsupportedNewerVersion,
  invalidStructure,
  invalidLocalId,
  invalidOwner,
  ownerMismatch,
}

class DraftRestoreResult {
  const DraftRestoreResult._({
    required this.status,
    this.reason,
    this.localId,
    this.ownerRef,
    this.createdAt,
    this.updatedAt,
    this.formState = const DraftFormState(),
    this.draft,
    this.warnings = const <String>[],
  });

  factory DraftRestoreResult.unrecoverable(DraftUnrecoverableReason reason) =>
      DraftRestoreResult._(
        status: DraftRestoreStatus.unrecoverable,
        reason: reason,
      );

  final DraftRestoreStatus status;

  /// Renseigné seulement si le brouillon est irrécupérable.
  final DraftUnrecoverableReason? reason;

  final String? localId;
  final String? ownerRef;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DraftFormState formState;

  /// Le brouillon restauré (photos comprises, sans le contenu des images).
  /// C'est un objet destiné à être modifié par le formulaire.
  final ListingDraft? draft;

  /// Noms des champs ignorés ou corrigés. Jamais de valeurs. Non modifiable.
  final List<String> warnings;

  bool get isUsable => status != DraftRestoreStatus.unrecoverable;

  /// Vrai si le fichier vient d'une version PLUS RÉCENTE de l'application :
  /// il ne faut ni le lire ni l'écraser.
  bool get mustNotOverwrite =>
      reason == DraftUnrecoverableReason.unsupportedNewerVersion;
}

// ---------- L'enveloppe ----------

/// Instantané IMMUABLE d'un brouillon.
///
/// - Il est construit par [snapshot], qui COPIE les données en profondeur :
///   modifier ensuite le ListingDraft d'origine ne change pas l'enveloppe.
/// - [draftJson], [photosJson] et les données privées sont FIGÉS : maps et
///   listes non modifiables, y compris les structures imbriquées. Un appelant
///   ne peut pas changer le contenu de l'enveloppe par ces champs.
/// - [toJson] et [toPrivateJson] renvoient des copies indépendantes.
class DraftEnvelope {
  // Ce constructeur n'est appelé que par [snapshot], qui fournit des
  // structures déjà copiées et figées.
  const DraftEnvelope._({
    required this.schemaVersion,
    required this.localId,
    required this.ownerRef,
    required this.createdAt,
    required this.updatedAt,
    required this.formState,
    required this.draftJson,
    required this.photosJson,
    Map<String, dynamic>? privateJson,
  }) : _privateJson = privateJson;

  final int schemaVersion;
  final String localId;
  final String ownerRef;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DraftFormState formState;

  /// Données du brouillon, SANS donnée privée. Structure figée.
  final Map<String, dynamic> draftJson;

  /// Photos : identifiant, nom de fichier relatif, position, couverture.
  /// Structure figée.
  final List<Map<String, dynamic>> photosJson;

  /// Données privées : en mémoire seulement, figées, jamais dans toJson().
  final Map<String, dynamic>? _privateJson;

  /// Photographie le brouillon à l'instant présent. Si [warnings] est fourni,
  /// il reçoit les noms des anomalies détectées sur les photos.
  factory DraftEnvelope.snapshot({
    required ListingDraft draft,
    required String localId,
    String ownerRef = kDefaultDraftOwnerRef,
    DraftFormState formState = const DraftFormState(),
    DateTime? createdAt,
    DateTime? now,
    List<String>? warnings,
  }) {
    if (!isSafeDraftToken(localId)) {
      throw ArgumentError('Identifiant de brouillon invalide.');
    }
    if (!isSafeDraftToken(ownerRef)) {
      throw ArgumentError('Propriétaire de brouillon invalide.');
    }
    final stamp = (now ?? DateTime.now()).toUtc();
    final privateMap =
        _copyJson(draft.toPrivateJson()) as Map<String, dynamic>;
    return DraftEnvelope._(
      schemaVersion: kDraftSchemaVersion,
      localId: localId,
      ownerRef: ownerRef,
      createdAt: (createdAt ?? stamp).toUtc(),
      updatedAt: stamp,
      formState: formState,
      draftJson: _freezeMap(
        _stripPrivate(draft.toDraftJson()) as Map<String, dynamic>,
      ),
      photosJson: _freezePhotos(
        _cleanPhotos(draft.photosLocalJson(), warnings),
      ),
     class DraftEnvelope {
  // Ce constructeur n'est appelé que par [snapshot], qui fournit des
  // structures déjà copiées et figées.
  const DraftEnvelope._({
    required this.schemaVersion,
    required this.localId,
    required this.ownerRef,
    required this.createdAt,
    required this.updatedAt,
    required this.formState,
    required this.draftJson,
    required this.photosJson,
    Map<String, dynamic>? privateJson,
  }) : _privateJson = privateJson;

  final int schemaVersion;
  final String localId;
  final String ownerRef;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DraftFormState formState;

  /// Données du brouillon, SANS donnée privée. Structure figée.
  final Map<String, dynamic> draftJson;

  /// Photos : identifiant, nom de fichier relatif, position, couverture.
  /// Structure figée.
  final List<Map<String, dynamic>> photosJson;

  /// Données privées : en mémoire seulement, figées, jamais dans toJson().
  final Map<String, dynamic>? _privateJson;

  /// Photographie le brouillon à l'instant présent. Si [warnings] est fourni,
  /// il reçoit les noms des anomalies détectées sur les photos.
  factory DraftEnvelope.snapshot({
    required ListingDraft draft,
    required String localId,
    String ownerRef = kDefaultDraftOwnerRef,
    DraftFormState formState = const DraftFormState(),
    DateTime? createdAt,
    DateTime? now,
    List<String>? warnings,
  }) {
    if (!isSafeDraftToken(localId)) {
      throw ArgumentError('Identifiant de brouillon invalide.');
    }
    if (!isSafeDraftToken(ownerRef)) {
      throw ArgumentError('Propriétaire de brouillon invalide.');
    }
    final stamp = (now ?? DateTime.now()).toUtc();
    final privateMap =
        _copyJson(draft.toPrivateJson()) as Map<String, dynamic>;
    return DraftEnvelope._(
      schemaVersion: kDraftSchemaVersion,
      localId: localId,
      ownerRef: ownerRef,
      createdAt: (createdAt ?? stamp).toUtc(),
      updatedAt: stamp,
      formState: formState,
      draftJson: _freezeMap(
        _stripPrivate(draft.toDraftJson()) as Map<String, dynamic>,
      ),
      photosJson: _freezePhotos(
        _cleanPhotos(draft.photosLocalJson(), warnings),
      ),
      privateJson: _hasRealPrivateData(privateMap) ? _freezeMap(privateMap) : null,
    );
  }

  /// Vrai si le brouillon contient une VRAIE donnée privée : plaque, VIN ou
/// identifiant privé non vide. Le pays de la plaque seul ne compte pas.
  bool get hasPrivateData => _privateJson != null;

  /// Les données privées, à confier UNIQUEMENT à un stockage chiffré.
  /// Copie indépendante : la modifier ne change pas l'enveloppe.
  Map<String, dynamic>? toPrivateJson() {
    final source = _privateJson;
    if (source == null) return null;
    return _copyJson(source) as Map<String, dynamic>;
  }

  /// Partie EN CLAIR : métadonnées, brouillon sans donnée privée, photos.
  /// Les données privées n'y figurent jamais. Copie indépendante : la
  /// modifier ne change pas l'enveloppe.
  Map<String, dynamic> toJson() => {
        'schema_version': schemaVersion,
        'local_id': localId,
        'owner_ref': ownerRef,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'form_state': formState.toJson(),
        'draft': _stripPrivate(draftJson),
        'photos': _cleanPhotos(photosJson, null),
      };

  /// Texte JSON de la partie en clair (même garanties que toJson).
  String toJsonString() => jsonEncode(toJson());

  /// Relit un brouillon. Ne plante jamais : un fichier invalide donne un
  /// résultat « irrécupérable » avec son motif. Hors des cas irrécupérables,
  /// tout champ facultatif incorrect est ignoré et signalé par son nom.
  ///
  /// [privateJson] : données privées déjà déchiffrées par le stockage (futur).
  /// C'est la SEULE voie par laquelle des données privées entrent dans le
  /// brouillon restauré. [expectedOwnerRef] : si fourni, un autre propriétaire
  /// est refusé.
  static DraftRestoreResult restore(
    String source, {
    Map<String, dynamic>? privateJson,
    String? expectedOwnerRef,
  }) {
    if (source.length > kDraftMaxEnvelopeChars) {
      return DraftRestoreResult.unrecoverable(
        DraftUnrecoverableReason.tooLarge,
      );
    }
    );
  }

  /// Vrai si le brouillon contenait des données privées (plaque, identifiants…).
  bool get hasPrivateData => _privateJson != null;

  /// Les données privées, à confier UNIQUEMENT à un stockage chiffré.
  /// Copie indépendante : la modifier ne change pas l'enveloppe.
  Map<String, dynamic>? toPrivateJson() {
    final source = _privateJson;
    if (source == null) return null;
    return _copyJson(source) as Map<String, dynamic>;
  }

  /// Partie EN CLAIR : métadonnées, brouillon sans donnée privée, photos.
  /// Les données privées n'y figurent jamais. Copie indépendante : la
  /// modifier ne change pas l'enveloppe.
  Map<String, dynamic> toJson() => {
        'schema_version': schemaVersion,
        'local_id': localId,
        'owner_ref': ownerRef,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'form_state': formState.toJson(),
        'draft': _stripPrivate(draftJson),
        'photos': _cleanPhotos(photosJson, null),
      };

  /// Texte JSON de la partie en clair (même garanties que toJson).
  String toJsonString() => jsonEncode(toJson());

  /// Relit un brouillon. Ne plante jamais : un fichier invalide donne un
  /// résultat « irrécupérable » avec son motif. Hors des cas irrécupérables,
  /// tout champ facultatif incorrect est ignoré et signalé par son nom.
  ///
  /// [privateJson] : données privées déjà déchiffrées par le stockage (futur).
  /// C'est la SEULE voie par laquelle des données privées entrent dans le
  /// brouillon restauré. [expectedOwnerRef] : si fourni, un autre propriétaire
  /// est refusé.
  static DraftRestoreResult restore(
    String source, {
    Map<String, dynamic>? privateJson,
    String? expectedOwnerRef,
  }) {
    if (source.length > kDraftMaxEnvelopeChars) {
      return DraftRestoreResult.unrecoverable(
        DraftUnrecoverableReason.tooLarge,
      );
    }

    Map<String, dynamic>? root;
    DraftUnrecoverableReason? failure;
    try {
      final decoded = jsonDecode(source);
      if (decoded is Map) {
        root = Map<String, dynamic>.from(decoded);
      } else {
        failure = DraftUnrecoverableReason.invalidStructure;
      }
    } catch (_) {
      failure = DraftUnrecoverableReason.invalidJson;
    }
    if (root == null) {
      return DraftRestoreResult.unrecoverable(
        failure ?? DraftUnrecoverableReason.invalidJson,
      );
    }

    try {
      final version = root['schema_version'];
      if (version is! int || version < 1) {
        return DraftRestoreResult.unrecoverable(
          DraftUnrecoverableReason.invalidVersion,
        );
      }
      if (version > kDraftSchemaVersion) {
        return DraftRestoreResult.unrecoverable(
          DraftUnrecoverableReason.unsupportedNewerVersion,
        );
      }

      final localId = root['local_id'];
      if (localId is! String || !isSafeDraftToken(localId)) {
        return DraftRestoreResult.unrecoverable(
          DraftUnrecoverableReason.invalidLocalId,
        );
      }
      // Le propriétaire est une information de sécurité : jamais deviné.
      final owner = root['owner_ref'];
      if (owner is! String || !isSafeDraftToken(owner)) {
        return DraftRestoreResult.unrecoverable(
          DraftUnrecoverableReason.invalidOwner,
        );
      }
      if (expectedOwnerRef != null && owner != expectedOwnerRef) {
        return DraftRestoreResult.unrecoverable(
          DraftUnrecoverableReason.ownerMismatch,
        );
      }
      final draftSection = root['draft'];
      if (draftSection is! Map) {
        return DraftRestoreResult.unrecoverable(
          DraftUnrecoverableReason.invalidStructure,
        );
      }

      final warnings = <String>[];
      final updatedAt = _parseDate(root['updated_at'], 'updated_at', warnings);
      final createdAt = _parseDate(root['created_at'], 'created_at', warnings);
      final fallback = DateTime.now().toUtc();
      final formState = DraftFormState.fromJson(
        root['form_state'],
        warnings: warnings,
      );

      // Des clés privées en clair dans un fichier : signalées (nom seulement),
      // puis RETIRÉES avant toute lecture. Les données privées n'entrent dans
      // le brouillon que par [privateJson].
      final draftMap = Map<String, dynamic>.from(draftSection);
      if (_containsForbiddenKey(draftMap)) {
        _addWarning(warnings, 'draft.forbidden_key');
      }
      final cleanDraft = _stripPrivate(draftMap) as Map<String, dynamic>;
      final draft = ListingDraft.fromJson(
        cleanDraft,
        privateJson: privateJson,
        warnings: warnings,
      );

      // Photos : positions et couverture enregistrées conservées, doublons et
      // couvertures multiples signalés, avant la lecture par le modèle.
      final photos = _cleanPhotos(root['photos'], warnings);
      draft.photos.addAll(
        DraftPhoto.listFromLocalJson(photos, warnings: warnings),
      );

      return DraftRestoreResult._(
        status: warnings.isEmpty
            ? DraftRestoreStatus.complete
            : DraftRestoreStatus.partial,
        localId: localId,
        ownerRef: owner,
        createdAt: createdAt ?? updatedAt ?? fallback,
        updatedAt: updatedAt ?? createdAt ?? fallback,
        formState: formState,
        draft: draft,
        warnings: List<String>.unmodifiable(warnings),
      );
    } catch (_) {
      return DraftRestoreResult.unrecoverable(
        DraftUnrecoverableReason.invalidStructure,
      );
    }
  }
}
