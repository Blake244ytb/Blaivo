import 'package:blaivo/features/home/sell_controller.dart';
import 'package:blaivo/features/home/sell_models.dart';
import 'package:blaivo/features/home/sell_rules.dart';
import 'package:blaivo/features/home/sell_widgets.dart';
import 'package:flutter/material.dart';
import 'package:blaivo/features/home/rental_rules.dart';

// ---------- Étape 8 : vérification et publication ----------
// L'aperçu (_ListingPreview) ne fait que LIRE le brouillon.
// La publication passe uniquement par controller.publish(), donc par
// SellServices (« non connecté » pour l'instant). Aucune requête ici.

// Noms d'affichage des catégories (à regrouper avec blaivoCategories à l'audit).
const Map<String, String> _categoryNames = {
  'voitures': 'Voitures',
  'motos': 'Motos',
  'scooters': 'Scooters',
  'utilitaires': 'Utilitaires',
  'camions': 'Camions',
  'bus': 'Bus',
  'camping-cars': 'Camping-cars & Vans',
  'velos': 'Vélos',
};

String _groupInt(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('\u00A0');
    b.write(s[i]);
  }
  return b.toString();
}

String? _specText(SellFieldRule f, Object? v) {
  if (v == null) return null;
  switch (f.type) {
    case SellFieldType.choice:
    case SellFieldType.intChoice:
      for (final ch in f.choices) {
        if (ch.value == v.toString()) return ch.label;
      }
      return null;
    case SellFieldType.yesNo:
      if (v is! bool) return null;
      return v ? 'Oui' : 'Non';
    case SellFieldType.integer:
      if (v is! num) return null;
      final t = _groupInt(v.toInt());
      return f.unit == null ? t : '$t\u00A0${f.unit}';
    case SellFieldType.decimal:
      if (v is! num) return null;
      final t = v.toString().replaceAll('.', ',');
      return f.unit == null ? t : '$t\u00A0${f.unit}';
    case SellFieldType.text:
      final t = v.toString().trim();
      return t.isEmpty ? null : t;
  }
}

/// Texte d'un champ : si « Autre » est choisi, on montre la précision saisie.
String? _fieldText(SellFieldRule f, Map<String, Object> specs) {
  final v = specs[f.key];
  if (f.otherDetail && v == 'other') {
    final detail = specs['${f.key}_other'];
    if (detail is String && detail.trim().isNotEmpty) {
      return 'Autre : ${detail.trim()}';
    }
  }
  return _specText(f, v);
}

class SellReviewStep extends StatelessWidget {
  const SellReviewStep({super.key, required this.controller});
  final SellController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final issues = c.allIssues;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SellStepHeading(
          number: 8,
          title: 'Vérification et publication',
          subtitle: "Relisez votre annonce telle qu'un acheteur la verra.",
        ),
        const SizedBox(height: 16),
        if (issues.isNotEmpty) ...[
          _IssuesToFix(controller: c, issues: issues),
          const SizedBox(height: 16),
        ],
        const SellBox(
          text:
              "Aperçu : votre plaque d'immatriculation n'est jamais affichée dans l'annonce.",
          icon: Icons.lock_outline,
        ),
        const SizedBox(height: 14),
        _ListingPreview(controller: c),
        const SizedBox(height: 22),
        _PublishSection(controller: c),
      ],
    );
  }
}

// ---------- Ce qui reste à corriger ----------

class _IssuesToFix extends StatelessWidget {
  const _IssuesToFix({required this.controller, required this.issues});
  final SellController controller;
  final Map<SellStep, List<String>> issues;

  @override
  Widget build(BuildContext context) {
    const fg = Color(0xFFB3261E);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'À corriger avant de publier :',
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          for (final e in issues.entries)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Étape ${e.key.number} · ${e.key.title}',
                          style: const TextStyle(
                            color: fg,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        for (final m in e.value)
                          Text(
                            '• $m',
                            style: const TextStyle(
                              color: fg,
                              fontSize: 14,
                              height: 1.3,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (controller.canJumpTo(e.key))
                    TextButton(
                      onPressed: () => controller.jumpTo(e.key),
                      child: const Text('Corriger'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---------- Aperçu de l'annonce (lecture seule) ----------

class _ListingPreview extends StatelessWidget {
  const _ListingPreview({required this.controller});
  final SellController controller;

  void _openGallery(BuildContext context, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => SellPreviewGalleryPage(
          photos: List<DraftPhoto>.of(controller.draft.photos),
          initialIndex: index,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final d = c.draft;
    final photos = d.photos;
    final rule = c.rule;

    final title = [(d.brand ?? '').trim(), (d.model ?? '').trim()]
        .where((s) => s.isNotEmpty)
        .join(' ');
    final subtitleParts = <String>[
      if (d.year != null) '${d.year}',
      if (d.mileageKm != null) '${_groupInt(d.mileageKm!)}\u00A0km',
      if (d.fuel != null) d.fuel!.label,
    ];

        final rows = <MapEntry<String, String>>[
      if (d.year != null) MapEntry('Année', '${d.year}'),
      if (d.mileageKm != null)
        MapEntry('Kilométrage', '${_groupInt(d.mileageKm!)}\u00A0km'),
      if (d.fuel != null) MapEntry('Carburant', d.fuel!.label),
      if ((rule?.showsRegistrationCountry ?? true) &&
          sellCountryByCode(d.registrationCountry) != null)
        MapEntry(
          "Pays d'immatriculation",
          sellCountryByCode(d.registrationCountry)!.name,
        ),
      for (final f in c.visibleIdentifierFields)
        if (!f.isPrivate && _fieldText(f, d.specs) != null)
MapEntry(f.previewLabel ?? f.label, _fieldText(f, d.specs)!),
      for (final f in c.visibleFields)
        if (_fieldText(f, d.specs) != null)
MapEntry(f.previewLabel ?? f.label, _fieldText(f, d.specs)!),
    ];

    final equipmentWidgets = <Widget>[];
    if (rule != null) {
       for (final g in c.visibleEquipmentGroups) {
        final labels = [
          for (final i in g.items)
            if (d.equipment.contains(i.key)) i.label,
        ];
        if (labels.isEmpty) continue;
        equipmentWidgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  g.label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: sellGrey,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final l in labels) _Pill(l)],
                ),
              ],
            ),
          ),
        );
      }
    }

    // « Autre équipement » : affiché avec le texte saisi par le vendeur.
    if (d.equipment.contains('other')) {
      final otherText = d.otherEquipment.trim();
      equipmentWidgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Autre équipement',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: sellGrey,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                otherText.isEmpty ? 'Non précisé' : otherText,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: otherText.isEmpty ? sellGrey : sellTextBlue,
                ),
              ),
            ],
          ),
        ),
      );
    }
    
            final locCode = d.locationCountry ?? d.registrationCountry;
    final locCountry = sellCountryByCode(locCode);
    final city = d.city.trim();
    final postal = d.postalCode.trim();
    final cityLine = [postal, city].where((s) => s.isNotEmpty).join(' ');
    final location = city.isEmpty
        ? null
        : (locCode != 'FR' && locCountry != null)
            ? '$cityLine, ${locCountry.name}'
            : cityLine;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: sellLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Cover(photos: photos, onOpen: (i) => _openGallery(context, i)),
                    if (photos.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  for (var i = 0; i < _thumbSlots; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: i < photos.length
                          ? AspectRatio(
                              aspectRatio: 1,
                              child: _Thumb(
                                photo: photos[i],
                                extra: (i == _thumbSlots - 1 &&
                                        photos.length > _thumbSlots)
                                    ? photos.length - _thumbSlots
                                    : 0,
                                onTap: () => _openGallery(context, i),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeader(
                  '${photos.length} photo${photos.length > 1 ? 's' : ''}',
                  onEdit: () => c.jumpTo(SellStep.photos),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (_categoryNames[d.categoryId] != null)
                            _Pill(_categoryNames[d.categoryId]!),
                          if (d.kind != null) _Pill(d.kind!.label, accent: true),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => c.jumpTo(SellStep.identification),
                      child: const Text('Modifier'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  title.isEmpty ? 'Titre non renseigné' : title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: sellTextBlue,
                  ),
                ),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitleParts.join(' · '),
                    style: const TextStyle(fontSize: 15, color: sellGrey),
                  ),
                ],
                const SizedBox(height: 14),
                _PriceBlock(draft: d, onEdit: () => c.jumpTo(SellStep.price)),
                if (location != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 20,
                        color: sellBlue,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          location,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: sellTextBlue,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => c.jumpTo(SellStep.location),
                        child: const Text('Modifier'),
                      ),
                    ],
                  ),
                ] else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => c.jumpTo(SellStep.location),
                      child: const Text('Ajouter la localisation'),
                    ),
                  ),
                const Divider(height: 28, color: sellLine),
                _SectionHeader(
                  'Caractéristiques',
                  onEdit: () => c.jumpTo(SellStep.characteristics),
                ),
                if (rows.isEmpty)
                  const Text(
                    'Aucune caractéristique renseignée.',
                    style: TextStyle(color: sellGrey),
                  )
                else
                  for (final r in rows) _InfoRow(label: r.key, value: r.value),
                                  if (d.kind == ListingKind.location) ...[
                  const Divider(height: 28, color: sellLine),
                  _AvailabilitySummary(
                    draft: d,
                    onEdit: () => c.jumpTo(SellStep.price),
                  ),
                ],
                if (equipmentWidgets.isNotEmpty) ...[
                  const Divider(height: 28, color: sellLine),
                  _SectionHeader(
                    'Équipements et options',
                    onEdit: () => c.jumpTo(SellStep.equipment),
                  ),
                  ...equipmentWidgets,
                ],
                const Divider(height: 28, color: sellLine),
                _SectionHeader(
                  'Description',
                  onEdit: () => c.jumpTo(SellStep.description),
                ),
                Text(
                  d.description.trim().isEmpty
                      ? 'Aucune description.'
                      : d.description.trim(),
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color:
                        d.description.trim().isEmpty ? sellGrey : sellTextBlue,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.photos, required this.onOpen});
  final List<DraftPhoto> photos;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty || photos.first.previewBytes == null) {
      return const AspectRatio(
        aspectRatio: 4 / 3,
        child: ColoredBox(
          color: Color(0xFFF1F4F9),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.image_outlined, size: 44, color: sellGrey),
                SizedBox(height: 6),
                Text('Aucune photo', style: TextStyle(color: sellGrey)),
              ],
            ),
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: () => onOpen(0),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(
              photos.first.previewBytes!,
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xCC072A5C),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '1 / ${photos.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceBlock extends StatelessWidget {
  const _PriceBlock({required this.draft, required this.onEdit});
  final ListingDraft draft;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final isRental = draft.kind == ListingKind.location;
    if (!isRental) {
      final p = draft.priceCents;
      return Row(
        children: [
          Expanded(
            child: Text(
              p == null ? 'Prix non renseigné' : formatEuroCents(p),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: sellBlue,
              ),
            ),
          ),
          TextButton(onPressed: onEdit, child: const Text('Modifier')),
        ],
      );
    }
    final rates = draft.rentalRates;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tarifs de location',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: sellGrey,
                ),
              ),
              const SizedBox(height: 6),
              if (rates.isEmpty)
                const Text(
                  'Aucun tarif renseigné',
                  style: TextStyle(fontSize: 15, color: sellGrey),
                ),
              for (final r in rates)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.unit.label,
                          style: const TextStyle(
                            fontSize: 15,
                            color: sellTextBlue,
                          ),
                        ),
                      ),
                      Text(
                        r.priceCents == null
                            ? '—'
                            : '${formatEuroCents(r.priceCents!)} / ${r.unit.unitName}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: sellBlue,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        TextButton(onPressed: onEdit, child: const Text('Modifier')),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, {this.onEdit});
  final String title;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: sellTextBlue,
            ),
          ),
        ),
        if (onEdit != null)
          TextButton(onPressed: onEdit, child: const Text('Modifier')),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, color: sellGrey),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: sellTextBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.accent = false});
  final String text;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent ? sellTurquoise : const Color(0xFFE8F2FB),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: accent ? Colors.white : sellTextBlue,
        ),
      ),
    );
  }
}

// ---------- Publication (jamais simulée) ----------

class _PublishSection extends StatelessWidget {
  const _PublishSection({required this.controller});
  final SellController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final state = c.publishState;
    final publishing = state == PublishState.publishing;
    final msg = c.publishMessage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!c.services.publisher.isConnected) ...[
          const SellBox(
            text:
                "La publication n'est pas encore disponible : Blaivo n'est pas encore connecté. Votre annonce n'est ni enregistrée ni publiée.",
            tone: SellTone.warning,
            icon: Icons.cloud_off_outlined,
          ),
          const SizedBox(height: 14),
        ],
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: publishing ? null : c.publish,
            style: FilledButton.styleFrom(
              backgroundColor: sellBlue,
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: publishing
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Publier mon annonce',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
          ),
        ),
        if (state == PublishState.published) ...[
          const SizedBox(height: 14),
          const SellBox(text: 'Votre annonce a été publiée.'),
        ] else if (msg != null) ...[
          const SizedBox(height: 14),
          SellBox(
            text: msg,
            tone: (state == PublishState.rejected ||
                    state == PublishState.failed)
                ? SellTone.error
                : SellTone.warning,
          ),
        ],
      ],
    );
  }
}

// ---------- Galerie de l'aperçu (lecture seule, sans suppression) ----------

class SellPreviewGalleryPage extends StatefulWidget {
  const SellPreviewGalleryPage({
    super.key,
    required this.photos,
    this.initialIndex = 0,
  });
  final List<DraftPhoto> photos;
  final int initialIndex;

  @override
  State<SellPreviewGalleryPage> createState() => _SellPreviewGalleryPageState();
}

class _SellPreviewGalleryPageState extends State<SellPreviewGalleryPage> {
  late final PageController _pages;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _pages = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Fermer',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
                Expanded(
                  child: Text(
                    '${_index + 1} / ${photos.length}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: photos.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) {
                  final bytes = photos[i].previewBytes;
                  return InteractiveViewer(
                    key: ValueKey(photos[i].id),
                    minScale: 1,
                    maxScale: 4,
                    child: Center(
                      child: bytes != null
                          ? Image.memory(bytes, fit: BoxFit.contain)
                          : const Icon(
                              Icons.image_outlined,
                              color: Colors.white54,
                              size: 64,
                            ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
const int _thumbSlots = 4;

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.photo,
    required this.extra,
    required this.onTap,
  });
  final DraftPhoto photo;

  /// Nombre de photos masquées (0 = pas de compteur).
  final int extra;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bytes = photo.previewBytes;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bytes != null)
              Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true)
            else
              const ColoredBox(color: Color(0xFFF1F4F9)),
            if (extra > 0)
              Container(
                color: const Color(0x99072A5C),
                alignment: Alignment.center,
                child: Text(
                  '+$extra',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AvailabilitySummary extends StatelessWidget {
  const _AvailabilitySummary({required this.draft, required this.onEdit});
  final ListingDraft draft;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final days = draft.availability;
    final blocked = draft.blockedPeriods;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader('Disponibilités', onEdit: onEdit),
        if (days.isEmpty)
          const Text(
            'Aucun jour de disponibilité renseigné.',
            style: TextStyle(color: sellGrey),
          ),
        for (final a in days)
          _InfoRow(
            label: a.day.label,
            value: (a.startMinutes != null && a.endMinutes != null)
                ? '${minutesToHHMM(a.startMinutes)} – ${minutesToHHMM(a.endMinutes)}'
                : 'Horaires à renseigner',
          ),
        if (blocked.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text(
            'Indisponible',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: sellGrey,
            ),
          ),
          for (final p in blocked)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Du ${formatDateFr(p.start)} au ${formatDateFr(p.end)}',
                style: const TextStyle(fontSize: 15, color: sellTextBlue),
              ),
            ),
        ],
      ],
    );
  }
}
