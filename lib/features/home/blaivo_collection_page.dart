import 'package:blaivo/features/home/blaivo_browse_page.dart';
import 'package:blaivo/features/home/home_widgets.dart';
import 'package:blaivo/theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Page de liste pour une sélection de l'accueil
/// (Petits budgets, Annonces récentes, Neuf, Diesel…).
class BlaivoCollectionPage extends StatefulWidget {
  const BlaivoCollectionPage({
    super.key,
    required this.title,
    required this.collection,
    required this.isAcheter,
    this.subtitle,
    this.categoryId,
    this.repository = const DemoListingRepository(),
  });
  final String title;
  final String? subtitle;
  final String collection;
  final String? categoryId; // null = toutes les catégories
  final bool isAcheter;
  final ListingRepository repository;

  @override
  State<BlaivoCollectionPage> createState() => _BlaivoCollectionPageState();
}

class _BlaivoCollectionPageState extends State<BlaivoCollectionPage> {
  late Future<List<Listing>> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<List<Listing>> _fetch() => widget.repository.fetchListings(
        categoryId: widget.categoryId,
        collection: widget.collection,
        mode: widget.isAcheter ? ListingMode.acheter : ListingMode.louer,
      );

  void _reload() {
    setState(() {
      _future = _fetch();
    });
  }

  void _soon(String label) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label : bientôt disponible'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFF072A5C),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.sm,
              MediaQuery.of(context).padding.top + AppSpacing.sm,
              AppSpacing.md,
              16,
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (widget.subtitle != null)
                        Text(
                          widget.subtitle!,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Listing>>(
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
                        const Text('Impossible de charger les annonces.'),
                        TextButton(
                          onPressed: _reload,
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  );
                }
                final items = snap.data ?? const <Listing>[];
                if (items.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'Aucune annonce pour le moment.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView(
                  children: [
                    for (final l in items)
                      ListTile(
                        title: Text(l.title),
                        subtitle: Text(l.city),
                        trailing: Text(l.priceLabel),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
            bottomNavigationBar: BlaivoBottomNavBar(
        currentIndex: 0,
        onTap: (index) {
          if (index == 0) {
            context.go('/');
          } else if (index == 1) {
            context.go('/parcourir');
          } else if (index == 2) {
            context.go('/vendre');
          } else if (index == 3) {
            context.go('/messages');
          } else if (index == 4) {
            context.go('/profil');
          }
        },
      ),
    );
  }
}
