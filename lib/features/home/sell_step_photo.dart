import 'package:blaivo/features/home/sell_controller.dart';
import 'package:blaivo/features/home/sell_models.dart';
import 'package:blaivo/features/home/sell_widgets.dart';
import 'package:flutter/material.dart';

// ---------- Étape 4 : photos ----------

class SellPhotosStep extends StatelessWidget {
  const SellPhotosStep({super.key, required this.controller});
  final SellController controller;

  void _openGallery(BuildContext context, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => SellPhotoGalleryPage(
          controller: controller,
          initialIndex: index,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final photos = c.draft.photos;
    final count = photos.length;
    const slots = SellLimits.visiblePhotoSlots;
    final hidden = count > slots ? count - slots : 0;
    final message = c.photoMessage;
    final canAdd = c.canAddPhotos && !c.isPickingPhotos;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SellStepHeading(
          number: 4,
          title: 'Photos',
          subtitle:
              'Ajoutez un maximum de photos pour augmenter le nombre de contacts.',
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 124,
          child: Row(
            children: [
              Expanded(
                child: _AddTile(
                  enabled: canAdd,
                  busy: c.isPickingPhotos,
                  atLimit: !c.canAddPhotos,
                  onTap: c.pickPhotos,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: _CounterTile(count: count)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            for (var i = 0; i < slots; i++)
              if (i < count)
                _PhotoTile(
                  photo: photos[i],
                  isCover: i == 0,
                  extraCount: i == slots - 1 ? hidden : 0,
                  onOpen: () => _openGallery(context, i),
                  onDelete: () => c.removePhoto(photos[i].id),
                )
              else
                _EmptySlot(onTap: canAdd ? c.pickPhotos : null),
          ],
        ),
        if (message != null) ...[
          const SizedBox(height: 14),
          SellBox(text: message, tone: SellTone.warning),
        ],
        const SizedBox(height: 16),
        SellBox(
          text:
              'Ajoutez au moins ${SellLimits.minPhotos} photos pour publier votre annonce. Nous recommandons ${SellLimits.recommendedPhotos} photos pour une meilleure visibilité.',
        ),
        const SizedBox(height: 22),
        const Text(
          'Nos conseils',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: sellTextBlue,
          ),
        ),
        const SizedBox(height: 10),
        const _Tip('Montrez votre véhicule sous plusieurs angles'),
        const _Tip("Prenez des photos de l'intérieur et de l'extérieur"),
        const _Tip('Privilégiez une bonne luminosité'),
      ],
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: sellBlue, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 15, color: sellTextBlue),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({
    required this.enabled,
    required this.busy,
    required this.atLimit,
    required this.onTap,
  });
  final bool enabled;
  final bool busy;
  final bool atLimit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = enabled ? sellTextBlue : sellGrey;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: CustomPaint(
        foregroundPainter: _DashedBorderPainter(
          color: enabled ? const Color(0xFF1F5FA8) : sellGrey,
          radius: 16,
        ),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: enabled ? const Color(0xFFE8F2FB) : const Color(0xFFF1F4F9),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                busy ? Icons.hourglass_empty : Icons.add_a_photo_outlined,
                size: 38,
                color: color,
              ),
              const SizedBox(height: 8),
              Text(
                atLimit
                    ? 'Limite atteinte'
                    : busy
                        ? 'Ouverture…'
                        : 'Ajouter des photos',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CounterTile extends StatelessWidget {
  const _CounterTile({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashedBorderPainter(color: sellGrey, radius: 16),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFF7F9FC),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.directions_car_outlined, size: 34, color: sellBlue),
            const SizedBox(height: 6),
            Text(
              '$count/${SellLimits.maxPhotos}',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: sellBlue,
              ),
            ),
            Text(
              'minimum ${SellLimits.minPhotos} · ${SellLimits.recommendedPhotos} conseillées',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: sellGrey),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        foregroundPainter: _DashedBorderPainter(color: sellGrey, radius: 14),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF7F9FC),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Center(
            child: Icon(Icons.add, size: 30, color: sellGrey),
          ),
        ),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.isCover,
    required this.extraCount,
    required this.onOpen,
    required this.onDelete,
  });
  final DraftPhoto photo;
  final bool isCover;

  /// Nombre de photos masquées (0 = pas de compteur sur cette vignette).
  final int extraCount;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final bytes = photo.previewBytes;
    return GestureDetector(
      onTap: onOpen,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bytes != null)
              Image.memory(
                bytes,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => const _BrokenPhoto(),
              )
            else
              const _BrokenPhoto(),
            if (extraCount > 0)
              Container(
                color: const Color(0x99072A5C),
                alignment: Alignment.center,
                child: Text(
                  '+$extraCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              )
            else
              Positioned(
                top: 6,
                right: 6,
                child: GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Color(0xCC072A5C),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 17, color: Colors.white),
                  ),
                ),
              ),
            if (isCover)
              Positioned(
                left: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: sellTurquoise,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Couverture',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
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

class _BrokenPhoto extends StatelessWidget {
  const _BrokenPhoto();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFF1F4F9),
      child: Center(child: Icon(Icons.image_outlined, color: sellGrey)),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    for (final metric in path.computeMetrics()) {
      double d = 0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

// ---------- Galerie plein écran ----------

class SellPhotoGalleryPage extends StatefulWidget {
  const SellPhotoGalleryPage({
    super.key,
    required this.controller,
    this.initialIndex = 0,
  });
  final SellController controller;
  final int initialIndex;

  @override
  State<SellPhotoGalleryPage> createState() => _SellPhotoGalleryPageState();
}

class _SellPhotoGalleryPageState extends State<SellPhotoGalleryPage> {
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

  void _delete(String id) {
    widget.controller.removePhoto(id);
    if (widget.controller.draft.photos.isEmpty && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final photos = widget.controller.draft.photos;
        if (photos.isEmpty) {
          return const Scaffold(backgroundColor: Colors.black);
        }
        final current = _index >= photos.length ? photos.length - 1 : _index;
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
                        '${current + 1} / ${photos.length}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Supprimer cette photo',
                      onPressed: () => _delete(photos[current].id),
                      icon: const Icon(Icons.delete_outline, color: Colors.white),
                    ),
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
                if (current == 0)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Photo de couverture',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
