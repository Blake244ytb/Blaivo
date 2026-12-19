import 'package:blaivo/features/home/profile_repository.dart';
import 'package:flutter/material.dart';

const _bleuFonce = Color(0xFF072A5C);
const _gris = Color(0xFF7C93B5);
const _etoile = Color(0xFFF5A623);

String _two(int n) => n.toString().padLeft(2, '0');
String _date(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';

class BlaivoReviewsPage extends StatefulWidget {
  const BlaivoReviewsPage({
    super.key,
    required this.userId,
    required this.repository,
    this.ratingAverage,
    this.reviewCount = 0,
  });
  final String userId;
  final ProfileRepository repository;
  final double? ratingAverage;
  final int reviewCount;

  @override
  State<BlaivoReviewsPage> createState() => _BlaivoReviewsPageState();
}

class _BlaivoReviewsPageState extends State<BlaivoReviewsPage> {
  late Future<List<Review>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.repository.fetchReviews(widget.userId);
  }

  void _reload() {
    setState(() {
      _future = widget.repository.fetchReviews(widget.userId);
    });
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _report(Review r) async {
    final reason = await showModalBottomSheet<ReviewReportReason>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Signaler cet avis',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
            for (final x in ReviewReportReason.values)
              ListTile(
                title: Text(x.label),
                onTap: () => Navigator.of(ctx).pop(x),
              ),
          ],
        ),
      ),
    );
    if (reason == null) return;
    try {
      await widget.repository.reportReview(reviewId: r.id, reason: reason);
      _snack('Merci, votre signalement a été envoyé.');
    } on ProfileNotConnected {
      _snack("Signalement impossible : Blaivo n'est pas encore connecté.");
    } catch (_) {
      _snack("Le signalement n'a pas pu être envoyé. Réessayez.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final avg = widget.ratingAverage;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _bleuFonce,
        elevation: 0,
        title: const Text('Avis', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: FutureBuilder<List<Review>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Impossible de charger les avis.'),
                  TextButton(
                    onPressed: _reload,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }
          final reviews = snap.data ?? const <Review>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              if (avg != null && widget.reviewCount > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: [
                      Text(
                        formatRating(avg),
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          color: _bleuFonce,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Stars(value: avg, size: 22),
                          Text(
                            '${widget.reviewCount} avis',
                            style: const TextStyle(color: _gris),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (reviews.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    "Aucun avis pour le moment.\nLes avis proviennent uniquement de ventes ou de locations confirmées.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _gris, height: 1.4),
                  ),
                )
              else
                for (final r in reviews)
                  _ReviewTile(review: r, onReport: () => _report(r)),
            ],
          );
        },
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.value, required this.size});
  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            value >= i
                ? Icons.star
                : (value >= i - 0.5 ? Icons.star_half : Icons.star_border),
            color: _etoile,
            size: size,
          ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.onReport});
  final Review review;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final comment = (review.comment ?? '').trim();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE6ECF4))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.authorName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _bleuFonce,
                  ),
                ),
              ),
              IconButton(
                onPressed: onReport,
                tooltip: 'Signaler',
                icon: const Icon(Icons.flag_outlined, color: _gris),
              ),
            ],
          ),
          Row(
            children: [
              _Stars(value: review.rating.toDouble(), size: 18),
              const SizedBox(width: 8),
              Text(
                '${review.kind.label} · ${_date(review.createdAt)}',
                style: const TextStyle(fontSize: 13, color: _gris),
              ),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(comment, style: const TextStyle(fontSize: 15, height: 1.35)),
          ],
        ],
      ),
    );
  }
}
