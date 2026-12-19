import 'dart:convert';

import 'package:blaivo/features/home/draft_envelope.dart';
import 'package:flutter_test/flutter_test.dart';

// Tests de draft_envelope.dart. Aucun code de production n'est modifié.
// _toInt() est privé : il est testé par ses effets, via deux entrées publiques
// (la position des photos à la restauration, et identification_screen).

Map<String, dynamic> _photo(
  String id,
  Object? position, {
  bool cover = false,
}) =>
    {
      'id': id,
      'file_name': '$id.jpg',
      'position': position,
      'is_cover': cover,
    };

String _text(List<Map<String, dynamic>> photos) => jsonEncode({
      'schema_version': 1,
      'local_id': 'abc123',
      'owner_ref': 'device',
      'created_at': '2026-12-17T10:00:00.000Z',
      'updated_at': '2026-12-17T10:00:00.000Z',
      'draft': <String, dynamic>{},
      'photos': photos,
    });

List<String> _order(DraftRestoreResult r) =>
    [for (final p in r.draft!.photos) p.id];

class _PositionCase {
  const _PositionCase(this.label, this.value, this.order, this.warns);
  final String label;
  final Object? value;
  final List<String> order;
  final bool warns;
}

void main() {
  // Disposition : p0 (position 0), px (position testée), p2 (position 1).
  // Si la valeur testée est acceptée, elle décide de la place de px.
  // Si elle est refusée, px prend son rang dans la liste (1) et un
  // avertissement « photos.position » est émis.
  group('Position des photos (_toInt via restore)', () {
    final cases = <_PositionCase>[
      const _PositionCase('3 (entier)', 3, ['p0', 'p2', 'px'], false),
      const _PositionCase('3.0', 3.0, ['p0', 'p2', 'px'], false),
      const _PositionCase('-2.0', -2.0, ['px', 'p0', 'p2'], false),
      const _PositionCase('0.5 (décimal)', 0.5, ['p0', 'px', 'p2'], true),
      const _PositionCase('2.7 (décimal)', 2.7, ['p0', 'px', 'p2'], true),
      const _PositionCase('1e300 (trop grand)', 1e300, ['p0', 'px', 'p2'], true),
      const _PositionCase('"3" (texte)', '3', ['p0', 'px', 'p2'], true),
      const _PositionCase('null (absent)', null, ['p0', 'px', 'p2'], false),
    ];
    for (final c in cases) {
      test('position ${c.label}', () {
        final r = DraftEnvelope.restore(
          _text([_photo('p0', 0), _photo('px', c.value), _photo('p2', 1)]),
        );
        expect(r.isUsable, isTrue);
        expect(_order(r), c.order);
        expect(r.warnings.contains('photos.position'), c.warns);
      });
    }
  });

  group('identification_screen (_toInt via DraftFormState.fromJson)', () {
    const acceptedScreens = <Object>[1, 1.0, 0, 0.0];
    for (final v in acceptedScreens) {
      test('accepté : $v', () {
        final warnings = <String>[];
        final state = DraftFormState.fromJson(
          {'identification_screen': v},
          warnings: warnings,
        );
        expect(state.identificationScreen, (v as num).toInt());
        expect(warnings, isEmpty);
      });
    }

    final rejectedScreens = <Object?>[
      0.5,
      2.7,
      double.nan,
      double.infinity,
      double.negativeInfinity,
      1e300,
      '1',
      2,
      -1,
    ];
    for (final v in rejectedScreens) {
      test('refusé : $v', () {
        final warnings = <String>[];
        final state = DraftFormState.fromJson(
          {'identification_screen': v},
          warnings: warnings,
        );
        expect(state.identificationScreen, 0);
        expect(state.step, 'identification');
        expect(warnings, contains('form_state.identification_screen'));
      });
    }

    test('absent : écran 0, sans avertissement', () {
      final warnings = <String>[];
      final state = DraftFormState.fromJson(
        <String, dynamic>{},
        warnings: warnings,
      );
      expect(state.identificationScreen, 0);
      expect(warnings, isEmpty);
    });

    test('section absente (null) : valeurs par défaut', () {
      final warnings = <String>[];
      final state = DraftFormState.fromJson(null, warnings: warnings);
      expect(state.step, 'identification');
      expect(state.furthestStep, 'identification');
      expect(state.identificationScreen, 0);
      expect(warnings, isEmpty);
    });
  });

  group('Non-régression : photos et état du formulaire', () {
    test('cas normal : couverture en première position, ordre inchangé', () {
      final r = DraftEnvelope.restore(
        _text([
          _photo('a', 0, cover: true),
          _photo('b', 1),
          _photo('c', 2),
        ]),
      );
      expect(r.status, DraftRestoreStatus.complete);
      expect(_order(r), ['a', 'b', 'c']);
      expect(r.warnings, isEmpty);
    });

    test('couverture marquée sur une autre photo : remontée en tête', () {
      final r = DraftEnvelope.restore(
        _text([
          _photo('a', 0),
          _photo('b', 1, cover: true),
          _photo('c', 2),
        ]),
      );
      expect(_order(r), ['b', 'a', 'c']);
      expect(r.warnings, contains('photos.cover_reordered'));
    });

    test('plusieurs couvertures : une seule conservée, avertissement', () {
      final r = DraftEnvelope.restore(
        _text([
          _photo('a', 0, cover: true),
          _photo('b', 1, cover: true),
          _photo('c', 2),
        ]),
      );
      expect(_order(r), ['a', 'b', 'c']);
      expect(r.warnings, contains('photos.multiple_cover'));
    });

    test('identifiants en double : ignorés et signalés', () {
      final r = DraftEnvelope.restore(
        _text([_photo('a', 0), _photo('a', 1), _photo('b', 2)]),
      );
      expect(_order(r), ['a', 'b']);
      expect(r.warnings, contains('photos.duplicate'));
    });

    test('anciens (local-12) et nouveaux (ph-…) identifiants acceptés', () {
      final r = DraftEnvelope.restore(
        _text([
          _photo('local-12', 0),
          _photo('ph-0123456789abcdef', 1),
        ]),
      );
      expect(_order(r), ['local-12', 'ph-0123456789abcdef']);
      expect(r.warnings, isEmpty);
    });

    test('état du formulaire valide : conservé tel quel', () {
      final warnings = <String>[];
      final state = DraftFormState.fromJson(
        {
          'step': 'photos',
          'furthest_step': 'price',
          'identification_screen': 1,
        },
        warnings: warnings,
      );
      expect(state.step, 'photos');
      expect(state.furthestStep, 'price');
      expect(state.identificationScreen, 1);
      expect(warnings, isEmpty);
    });
  });
}
