import 'package:blaivo/features/home/home_widgets.dart';
import 'package:blaivo/theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:blaivo/features/home/blaivo_category_page.dart';
import 'package:blaivo/features/home/blaivo_route.dart';

// ---------- 1. MODÈLES ----------

enum ListingMode { acheter, louer }

class BlaivoCategory {
  const BlaivoCategory(this.id, this.label, this.icon);
  final String id;
  final String label;
  final IconData icon;

  /// Dessin de la catégorie. Fichier à ajouter dans assets/images/
  String get imagePath => 'assets/images/cat_$id.png';
}

class Listing {
  const Listing({
    required this.id,
    required this.title,
    required this.priceLabel,
    required this.city,
    required this.categoryId,
    required this.mode,
  });
  final String id;
  final String title;
  final String priceLabel;
  final String city;
  final String categoryId;
  final ListingMode mode;
}

const blaivoCategories = <BlaivoCategory>[
  BlaivoCategory('voitures', 'Voitures', Icons.directions_car_outlined),
  BlaivoCategory('motos', 'Motos', Icons.two_wheeler),
  BlaivoCategory('velos', 'Vélos', Icons.pedal_bike),
  BlaivoCategory('scooters', 'Scooters', Icons.electric_scooter),
  BlaivoCategory('bateaux', 'Bateaux & Yachts', Icons.directions_boat_outlined),
  BlaivoCategory('camping-cars', 'Camping-cars & Vans', Icons.airport_shuttle_outlined),
  BlaivoCategory('utilitaires', 'Utilitaires', Icons.local_shipping_outlined),
  BlaivoCategory('camions', 'Camions', Icons.local_shipping),
  BlaivoCategory('bus', 'Bus', Icons.directions_bus_outlined),
  BlaivoCategory('machines-agricoles', 'Machines agricoles', Icons.agriculture_outlined),
  BlaivoCategory('machines-chantier', 'Machines de chantier', Icons.construction),
];

// ---------- 2. DÉPÔT (futur point de connexion à la base) ----------

abstract class ListingRepository {
  /// categoryId : null = toutes les catégories.
  /// collection : clé stable (ex. 'petits-budgets', 'neuf', 'diesel').
  Future<List<Listing>> fetchListings({
    required String? categoryId,
    String? collection,
    required ListingMode mode,
  });
}

/// Aucune base connectée : renvoie une liste vide.
class DemoListingRepository implements ListingRepository {
  const DemoListingRepository();

  @override
  Future<List<Listing>> fetchListings({
    required String? categoryId,
    String? collection,
    required ListingMode mode,
  }) async {
    return const [];
  }
}

// ---------- 3. CARTE CATÉGORIE (dessin + nom + flèche) ----------

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.onTap});
  final BlaivoCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const bleu = Color(0xFF0B4582);
    return Material(
      color: Colors.white,
      elevation: 1.5,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        onTap: onTap,
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                color: const Color(0xFFEAF2FC),
                padding: const EdgeInsets.all(6),
                child: Image.asset(
                  category.imagePath,
                  fit: BoxFit.contain,
                  // Tant que le dessin n'existe pas : icône de secours.
                  errorBuilder: (context, error, stack) => Center(
                    child: Icon(category.icon, size: 44, color: bleu),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      category.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF072A5C),
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 20, color: Color(0xFF072A5C)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- 4. ÉCRAN ----------

class BlaivoBrowsePage extends StatefulWidget {
  const BlaivoBrowsePage({
    super.key,
    this.initialCategory,
    this.repository = const DemoListingRepository(),
  });
  final String? initialCategory;
  final ListingRepository repository;

  @override
  State<BlaivoBrowsePage> createState() => _BlaivoBrowsePageState();
}

class _BlaivoBrowsePageState extends State<BlaivoBrowsePage> {
  bool _isAcheter = true;
  BlaivoCategory? _category;
  Future<List<Listing>>? _listings;

  @override
  void initState() {
    super.initState();
    for (final c in blaivoCategories) {
      if (c.id == widget.initialCategory) _category = c;
    }
    _reload();
  }

  void _reload() {
    final c = _category;
    _listings = c == null
        ? null
        : widget.repository.fetchListings(
            categoryId: c.id,
            mode: _isAcheter ? ListingMode.acheter : ListingMode.louer,
          );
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

  Widget _results() {
    return FutureBuilder<List<Listing>>(
      future: _listings,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Impossible de charger les annonces.')),
          );
        }
        final items = snap.data ?? const [];
        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Aucune annonce pour le moment.')),
          );
        }
        return Column(
          children: [
            for (final l in items)
              ListTile(
                title: Text(l.title),
                subtitle: Text(l.city),
                trailing: Text(l.priceLabel),
                onTap: () => _soon('Annonce'),
              ),
          ],
        );
      },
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
              AppSpacing.md,
              MediaQuery.of(context).padding.top + AppSpacing.md,
              AppSpacing.md,
              14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Parcourir les catégories',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                BlaivoSearchBar(onTap: () => _soon('Recherche')),
                const SizedBox(height: 10),
                Container(
  height: 44,
  padding: const EdgeInsets.all(3),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(999),
  ),
  child: Row(
    children: [
      for (final entry in const [(true, 'Acheter'), (false, 'Louer')])
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() {
              _isAcheter = entry.$1;
              _reload();
            }),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _isAcheter == entry.$1
                   ? Theme.of(context).colorScheme.primary
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                entry.$2,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: _isAcheter == entry.$1
                      ? Colors.white
                      : const Color(0xFF072A5C),
                ),
              ),
            ),
          ),
        ),
    ],
  ),
),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                if (_category != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                      label: Text(_category!.label),
                      onDeleted: () => setState(() {
                        _category = null;
                        _reload();
                      }),
                    ),
                  ),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.08,
                  children: [
                    for (final c in blaivoCategories)
                      _CategoryTile(
                        category: c,
                        onTap: () => Navigator.of(context).push(
 blaivoRoute(
    builder: (_) => BlaivoCategoryPage(
      category: c,
      isAcheter: _isAcheter,
      repository: widget.repository,
    ),
  ),
),
                      ),
                  ],
                ),
                if (_category != null) ...[
                  const SizedBox(height: 20),
                  BlaivoSectionHeader(title: 'Annonces : ${_category!.label}'),
                  _results(),
                ],
              ],
            ),
          ),
        ],
      ),
           bottomNavigationBar: BlaivoBottomNavBar(
        currentIndex: 1,
        onTap: (index) {
          if (index == 0) {
            context.go('/');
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
