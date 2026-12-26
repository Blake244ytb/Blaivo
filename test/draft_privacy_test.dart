
import 'dart:convert';
import 'dart:typed_data';

import 'package:blaivo/features/home/draft_envelope.dart';
import 'package:blaivo/features/home/sell_models.dart';
import 'package:flutter_test/flutter_test.dart';

// Tests de confidentialité des brouillons.
// Aucun code de production n'est modifié. Toutes les données ci-dessous sont
// de FAUSSES données facilement reconnaissables.

const _secretPlate = 'FAKEPLATE-QQ777';
const _secretVin = 'FAKEVIN-ZZ888';
const _secretFrame = 'FAKEFRAME-ZZ555';
const _secretMarking = 'FAKEMARK-ZZ444';
const _secrets = [_secretPlate, _secretVin, _secretFrame, _secretMarking];

// Valeurs injectées à la main dans un fichier pour simuler un fichier abîmé.
const _injectedPlate = 'INJECTEDPLATE-111';
const _injectedFrame = 'INJECTEDFRAME-222';
const _injectedVin = 'INJECTEDVIN-333';
const _injectedMarking = 'INJECTEDMARK-444';
const _injected = [
  _injectedPlate,
  _injectedFrame,
  _injectedVin,
  _injectedMarking,
];

// Valeurs de mauvais type, pour vérifier que les avertissements ne les citent pas.
const _wrongYear = 'WRONGYEAR-555';
const _wrongVin = 'WRONGVIN-666';
const _wrongIds = 'WRONGIDS-777';

const _secretPath = '/storage/emulated/0/SECRETFOLDER/photo-original.jpg';

const _forbiddenKeys = [
  'plate',
  'plate_country',
  'vin',
  'identifiers',
  'frame_number',
  'marking_number',
];

ListingDraft _buildDraft() {
  final d = ListingDraft();
  d.categoryId = 'velos';
  d.kind = ListingKind.vente;
  d.brand = 'Trek';
  d.model = 'Marlin 7';
  d.description = 'Vélo en bon état, entretien régulier.';
  d.city = 'Paris';
  d.postalCode = '75001';
  d.priceCents = 129900;
  d.specs['offer_type'] = 'complete';
  d.specs['gears'] = 12;
  d.privateData.plate = _secretPlate;
  d.privateData.vin = _secretVin;
  d.privateData.fields['frame_number'] = _secretFrame;
  d.privateData.fields['marking_number'] = _secretMarking;
  return d;
}

DraftEnvelope _envelope([ListingDraft? draft]) => DraftEnvelope.snapshot(
      draft: draft ?? _buildDraft(),
      localId: 'abc123',
      now: DateTime.utc(2026, 12, 24, 10),
    );

/// Toutes les clés d'une structure JSON, à tous les niveaux.
Set<String> _allKeys(Object? node) {
  final keys = <String>{};

  void walk(Object? n) {
    if (n is Map) {
      for (final e in n.entries) {
        final k = e.key;
        if (k is String) keys.add(k);
        walk(e.value);
      }
    } else if (n is List) {
      for (final e in n) {
        walk(e);
      }
    }
  }

  walk(node);
  return keys;
}

void _expectNoSecretValue(String text) {
  for (final s in _secrets) {
    expect(text.contains(s), isFalse, reason: 'une valeur privée est en clair');
  }
}

void _expectNoPrivateKey(Object? json) {
  final keys = _allKeys(json);
  for (final k in _forbiddenKeys) {
    expect(keys.contains(k), isFalse, reason: 'la clé privée "$k" est en clair');
  }
}

void main() {
  group('Données publiques : aucune donnée privée écrite', () {
    test('toJsonString() : aucune valeur privée', () {
      _expectNoSecretValue(_envelope().toJsonString());
    });

    test('toJsonString() : aucune clé privée, à aucun niveau', () {
      _expectNoPrivateKey(jsonDecode(_envelope().toJsonString()));
    });

    test('toJson() : ni valeur ni clé privée', () {
      final json = _envelope().toJson();
      _expectNoSecretValue(jsonEncode(json));
      _expectNoPrivateKey(json);
    });

    test('toDraftJson() : ni valeur ni clé privée', () {
      final json = _buildDraft().toDraftJson();
      _expectNoSecretValue(jsonEncode(json));
      _expectNoPrivateKey(json);
    });

    test('toPublicJson() (publication) : ni valeur ni clé privée', () {
      final json = _buildDraft().toPublicJson();
      _expectNoSecretValue(jsonEncode(json));
      _expectNoPrivateKey(json);
    });

    test('photos : aucun chemin complet ni contenu des images', () {
      final d = _buildDraft();
      d.photos.add(
        DraftPhoto(
          id: 'ph-0123456789abcdef',
          localPath: _secretPath,
          previewBytes: Uint8List.fromList([201, 202, 203, 204, 205]),
          fileName: 'photo1.jpg',
        ),
      );
      final text = _envelope(d).toJsonString();
      expect(text.contains('SECRETFOLDER'), isFalse);
      expect(text.contains('201,202,203'), isFalse);
      expect(text.contains('photo1.jpg'), isTrue);
      expect(text.contains('ph-0123456789abcdef'), isTrue);
    });

    test('vélo sans donnée privée : aucune pièce privée', () {
      final d = ListingDraft()
        ..categoryId = 'velos'
        ..registrationCountryApplies = false
        ..brand = 'Trek';
      final env = _envelope(d);
      expect(env.hasPrivateData, isFalse);
      expect(env.toPrivateJson(), isNull);
    });

    test('voiture sans plaque : aucune pièce privée', () {
      final d = ListingDraft()..categoryId = 'voitures';
      final env = _envelope(d);
      expect(env.hasPrivateData, isFalse);
      expect(env.toPrivateJson(), isNull);
    });

    test('voiture avec plaque : pièce privée présente, pays conservé', () {
      final d = ListingDraft()
        ..categoryId = 'voitures'
        ..privateData.plate = _secretPlate;
      final env = _envelope(d);
      expect(env.hasPrivateData, isTrue);
      final p = env.toPrivateJson()!;
      expect(p['plate'], _secretPlate);
      expect(p['plate_country'], 'FR');
    });

    test('VIN seul : pièce privée présente, pays conservé', () {
      final d = ListingDraft()
        ..categoryId = 'voitures'
        ..privateData.vin = _secretVin;
      final env = _envelope(d);
      expect(env.hasPrivateData, isTrue);
      final p = env.toPrivateJson()!;
      expect(p['vin'], _secretVin);
      expect(p.containsKey('plate'), isFalse);
      expect(p['plate_country'], 'FR');
    });

    test('identifiant privé seul (vélo) : pièce privée présente', () {
      final d = ListingDraft()
        ..categoryId = 'velos'
        ..registrationCountryApplies = false
        ..privateData.fields['frame_number'] = _secretFrame;
      final env = _envelope(d);
      expect(env.hasPrivateData, isTrue);
      final p = env.toPrivateJson()!;
      expect((p['identifiers'] as Map)['frame_number'], _secretFrame);
      expect(p.containsKey('plate_country'), isFalse);
    });

    test('valeurs vides ou espaces : ne comptent pas comme donnée privée', () {
      final d = ListingDraft()
        ..categoryId = 'voitures'
        ..privateData.plate = ''
        ..privateData.vin = '   '
        ..privateData.fields['frame_number'] = '';
      expect(_envelope(d).hasPrivateData, isFalse);
    });
  });

  group('Voie privée : séparée et indépendante', () {
    test('toPrivateJson() contient bien les valeurs privées', () {
      final env = _envelope();
      expect(env.hasPrivateData, isTrue);
      final p = env.toPrivateJson()!;
      expect(p['plate'], _secretPlate);
      expect(p['vin'], _secretVin);
      final ids = p['identifiers'] as Map;
      expect(ids['frame_number'], _secretFrame);
      expect(ids['marking_number'], _secretMarking);
    });

    test('toPrivateJson() renvoie une copie indépendante', () {
      final env = _envelope();
      final copy = env.toPrivateJson()!;
      copy['plate'] = 'MODIFIED';
      (copy['identifiers'] as Map)['frame_number'] = 'MODIFIED';
      final again = env.toPrivateJson()!;
      expect(again['plate'], _secretPlate);
      expect((again['identifiers'] as Map)['frame_number'], _secretFrame);
    });

    test('l\'instantané ne suit pas les modifications du brouillon', () {
      final d = _buildDraft();
      final env = _envelope(d);
      d.privateData.plate = 'CHANGEDAFTER';
      d.privateData.fields['frame_number'] = 'CHANGEDAFTER';
      d.brand = 'Changed';
      expect(env.toPrivateJson()!['plate'], _secretPlate);
      expect(env.draftJson['brand'], 'Trek');
      expect(env.toJsonString().contains('CHANGEDAFTER'), isFalse);
    });
  });

  group('Restauration : les données privées n\'entrent que par privateJson', () {
    test('sans privateJson : brouillon public seulement', () {
      final r = DraftEnvelope.restore(_envelope().toJsonString());
      expect(r.isUsable, isTrue);
      final d = r.draft!;
      expect(d.brand, 'Trek');
      expect(d.privateData.plate, isNull);
      expect(d.privateData.vin, isNull);
      expect(d.privateData.fields, isEmpty);
    });

    test('avec privateJson : données privées restaurées par ce seul canal', () {
      final env = _envelope();
      final text = env.toJsonString();
      _expectNoSecretValue(text);
      final r = DraftEnvelope.restore(text, privateJson: env.toPrivateJson());
      final d = r.draft!;
      expect(d.privateData.plate, _secretPlate);
      expect(d.privateData.vin, _secretVin);
      expect(d.privateData.fields['frame_number'], _secretFrame);
      expect(d.privateData.fields['marking_number'], _secretMarking);
    });

    test('clés privées injectées en clair : signalées, jamais réintégrées', () {
      final map = _envelope().toJson();
      final draftSection = Map<String, dynamic>.from(map['draft'] as Map);
      draftSection['plate'] = _injectedPlate;
      draftSection['identifiers'] = {'frame_number': _injectedFrame};
      draftSection['extra'] = [
        {'vin': _injectedVin},
      ];
      final specs = Map<String, dynamic>.from(draftSection['specs'] as Map);
      specs['marking_number'] = _injectedMarking;
      draftSection['specs'] = specs;
      map['draft'] = draftSection;

      final r = DraftEnvelope.restore(jsonEncode(map));
      expect(r.isUsable, isTrue);
      expect(r.status, DraftRestoreStatus.partial);
      expect(r.warnings, contains('draft.forbidden_key'));
      final d = r.draft!;
      expect(d.privateData.plate, isNull);
      expect(d.privateData.vin, isNull);
      expect(d.privateData.fields, isEmpty);
      expect(d.specs.containsKey('marking_number'), isFalse);
      final out = jsonEncode(d.toDraftJson()) + jsonEncode(d.toPublicJson());
     
      for (final s in _injected) {
        expect(
          out.contains(s),
          isFalse,
          reason: 'une valeur injectée est revenue',
        );
      }
    });

    test('avertissements : aucun contenu privé ni valeur du vendeur', () {
      final map = _envelope().toJson();
      final draftSection = Map<String, dynamic>.from(map['draft'] as Map);
      draftSection['plate'] = _injectedPlate;
      draftSection['year'] = _wrongYear;
      map['draft'] = draftSection;

      final r = DraftEnvelope.restore(
        jsonEncode(map),
        privateJson: <String, dynamic>{
          'plate': 98765,
          'vin': <String>[_wrongVin],
          'identifiers': _wrongIds,
        },
      );

      expect(
        r.warnings,
        containsAll([
          'year',
          'private.plate',
          'private.vin',
          'private.identifiers',
        ]),
      );

      final all = r.warnings.join(' ');
      final forbidden = [
        ..._secrets,
        ..._injected,
        _wrongYear,
        _wrongVin,
        _wrongIds,
        'Trek',
      ];

      for (final s in forbidden) {
        expect(
          all.contains(s),
          isFalse,
          reason: 'un avertissement cite une valeur',
        );
      }
    });

    test('photos restaurées : ni chemin local ni contenu', () {
      final d = _buildDraft();
      d.photos.add(
        DraftPhoto(
          id: 'ph-0123456789abcdef',
          localPath: _secretPath,
          previewBytes: Uint8List.fromList([201, 202, 203]),
          fileName: 'photo1.jpg',
        ),
      );

      final r = DraftEnvelope.restore(_envelope(d).toJsonString());
      final photos = r.draft!.photos;

      expect(photos.length, 1);
      expect(photos.first.id, 'ph-0123456789abcdef');
      expect(photos.first.fileName, 'photo1.jpg');
      expect(photos.first.localPath, isNull);
      expect(photos.first.previewBytes, isNull);
    });
  });
}

