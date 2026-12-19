import 'package:blaivo/features/home/home_widgets.dart';
import 'package:blaivo/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:blaivo/features/home/blaivo_browse_page.dart';
import 'package:blaivo/features/home/blaivo_category_page.dart';
import 'package:blaivo/features/home/blaivo_collection_page.dart';
import 'package:blaivo/features/home/blaivo_route.dart';

class BlaivoHomePage extends StatefulWidget {
  const BlaivoHomePage({super.key});

  @override
  State<BlaivoHomePage> createState() => _BlaivoHomePageState();
}

class _BlaivoHomePageState extends State<BlaivoHomePage> {
  int _bottomIndex = 0;
  bool _isAcheter = true;

  static const _idByLabel = <String, String>{
    'Voitures': 'voitures',
    'Motos': 'motos',
    'Vélos': 'velos',
    'Scooters': 'scooters',
    'Bateaux': 'bateaux',
    'Camping-cars': 'camping-cars',
    'Utilitaires': 'utilitaires',
    'Machines': 'machines-agricoles',
  };

  void _openCategory(String label) {
    final id = _idByLabel[label] ?? label;
    BlaivoCategory? found;
    for (final c in blaivoCategories) {
      if (c.id == id) found = c;
    }
    final category = found;
    if (category == null) {
      _showComingSoon(label);
      return;
    }
    Navigator.of(context).push(
      blaivoRoute(
        builder: (_) => BlaivoCategoryPage(
          category: category,
          isAcheter: _isAcheter,
        ),
      ),
    );
  }

  void _openCollection(
    String title,
    String collection, {
    String? subtitle,
    String? categoryId,
  }) {
    Navigator.of(context).push(
      blaivoRoute(
        builder: (_) => BlaivoCollectionPage(
          title: title,
          subtitle: subtitle,
          collection: collection,
          categoryId: categoryId,
          isAcheter: _isAcheter,
        ),
      ),
    );
  }

  static const _typeCollections = <String, String>{
    'Neuf': 'neuf',
    'Occasion': 'occasion',
    'Automatiques': 'automatiques',
    'Manuelles': 'manuelles',
    'Essence': 'essence',
    'Diesel': 'diesel',
    'Hybrides': 'hybrides',
    'Électriques': 'electriques',
    'Leasing': 'leasing',
    'Citadines': 'citadines',
    'SUV': 'suv',
    'Premium': 'premium',
    'Week-end': 'week-end',
    'Longue durée': 'longue-duree',
  };

  void _openType(String label) {
    const asCategory = {'Utilitaires', 'Motos', 'Camping-cars', 'Bateaux'};
    if (asCategory.contains(label)) {
      _openCategory(label);
      return;
    }
    final key = _typeCollections[label];
    if (key == null) {
      _showComingSoon(label);
      return;
    }
    final isDuration = key == 'week-end' || key == 'longue-duree';
    _openCollection(label, key, categoryId: isDuration ? null : 'voitures');
  }

  void _openRecent() {
    _openCollection(
      _isAcheter ? 'Annonces récentes' : 'Locations récentes',
      'recentes',
    );
  }

  void _showComingSoon(String featureLabel) {
    debugPrint('Coming soon tapped: $featureLabel');
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Fonctionnalité à venir (démo) : $featureLabel'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final categories = <({String label, IconData icon})>[
      (label: 'Voitures', icon: Icons.directions_car_filled),
      (label: 'Motos', icon: Icons.two_wheeler),
      (label: 'Vélos', icon: Icons.pedal_bike),
      (label: 'Scooters', icon: Icons.electric_scooter),
      (label: 'Bateaux', icon: Icons.sailing),
      (label: 'Vans', icon: Icons.airport_shuttle),
      (label: 'Utilitaires', icon: Icons.local_shipping),
      (label: 'Machines', icon: Icons.agriculture),
      (label: 'Chantier', icon: Icons.construction),
      (label: 'Bus', icon: Icons.directions_bus),
    ];

    final listingDemos = <({String image, String title, String price, String city, String meta, String badge})>[
      (image: 'assets/images/French_city_car_vehicle_listing_photo_blue_1793147456856.jpg', title: 'BMW Série 3', price: '32 900 €', city: 'Paris (75011)', meta: '2021 • 78 000 km', badge: 'Acheter'),
      (image: 'assets/images/French_city_car_vehicle_listing_photo_blue_1793147456856.jpg', title: 'Mercedes GLC', price: '54 900 €', city: 'Nice (06000)', meta: '2022 • 45 000 km', badge: 'Acheter'),
      (image: 'assets/images/sport_motorcycle_on_street_photo_black_1793147457389.jpg', title: 'Yamaha MT-07', price: '6 200 €', city: 'Monaco', meta: '2020 • 12 500 km', badge: 'Acheter'),
      (image: 'assets/images/camper_van_road_trip_vehicle_photo_white_1793147459692.jpg', title: 'Van aménagé compact', price: '89 €/jour', city: 'Cannes (06400)', meta: '4 places • Assurance incluse', badge: 'Louer'),
      (image: 'assets/images/sailing_yacht_harbor_photo_blue_1793147460221.jpg', title: 'Bateau à moteur 7m', price: '250 €/jour', city: 'Antibes (06600)', meta: '7 m • 8 pers.', badge: 'Louer'),
      (image: 'assets/images/construction_excavator_machinery_photo_yellow_1793147459137.jpg', title: 'Mini-pelle 1,8T', price: '160 €/jour', city: 'Marseille (13008)', meta: '2020 • 2 480 h', badge: 'Louer'),
      (image: 'assets/images/farm_tractor_agriculture_machine_photo_green_1793147458479.jpg', title: 'Tracteur agricole 110ch', price: '28 500 €', city: 'Avignon (84000)', meta: '2017 • 6 900 h', badge: 'Acheter'),
    ];

    final petitsBudgets = listingDemos.where((e) => e.badge == 'Acheter').take(4).toList();
    final annoncesRecentes = listingDemos;

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
    );

    return Scaffold(
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                color: const Color(0xFF072A5C),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md + MediaQuery.of(context).padding.top,
                    AppSpacing.md,
                    6,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const BlaivoLogoLockup(),
                          const Spacer(),
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _showComingSoon('Notifications'),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFF0B4582),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.notifications, color: Colors.white, size: 24),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      BlaivoSearchBar(onTap: () => _showComingSoon('Recherche')),
                      const SizedBox(height: 10),
                      BlaivoSegmentedSwitch(
                        leftLabel: 'Acheter',
                        rightLabel: 'Louer',
                        isLeftSelected: _isAcheter,
                        onChanged: (isAcheter) => setState(() => _isAcheter = isAcheter),
                      ),
                      const SizedBox(height: 16),
                      BlaivoHeaderCategories(
                        onSelected: (cat) {
                          if (cat == 'Plus') {
                            context.go('/parcourir');
                          } else {
                            _openCategory(cat);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -1),
                child: Container(
                  color: const Color(0xFF072A5C),
                  child: Container(
                    height: 27,
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 0,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  scrollDirection: Axis.horizontal,
                  itemBuilder: (context, index) {
                    final item = categories[index];
                    return BlaivoCategoryIconItem(label: item.label, icon: item.icon, onTap: () => _showComingSoon(item.label));
                  },
                  separatorBuilder: (context, index) => const SizedBox(width: 10),
                  itemCount: categories.length,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(height: 0, color: const Color(0xFF072A5C)),
                      Container(
                        height: 0,
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    child: BlaivoHeroCard(
                      imageAssetPath: 'assets/images/French_city_car_vehicle_listing_photo_blue_1793147456856.jpg',
                      title: 'Trouvez le véhicule\nqui vous correspond',
                      subtitle: _isAcheter ? 'Acheter • Vente • Location' : 'Louer • Location courte durée',
                      onTap: () => context.go('/parcourir'),
                    ),
                  ),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
                child: BlaivoSectionHeader(
                  title: 'Suggestions pour vous',
                  trailingLabel: 'Voir tout',
                  onTrailingTap: () => _showComingSoon('Suggestions'),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, 12, AppSpacing.md, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: BlaivoSuggestionCard(
                        imageAssetPath: 'assets/images/French_city_car_vehicle_listing_photo_blue_1793147456856.jpg',
                        title: _isAcheter ? 'Petits budgets' : 'Citadines',
                        subtitle: _isAcheter ? "Jusqu'à 10 000 €" : 'Dès 35 €/jour',
                        onTap: () => _isAcheter
                            ? _openCollection('Petits budgets', 'petits-budgets',
                                subtitle: "Jusqu'à 10 000 €")
                            : _openCollection('Citadines', 'citadines',
                                subtitle: 'Dès 35 €/jour', categoryId: 'voitures'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BlaivoSuggestionCard(
                        imageAssetPath: 'assets/images/French_city_car_vehicle_listing_photo_blue_1793147456856.jpg',
                        title: _isAcheter ? 'Bateaux & Yachts' : 'Location de bateaux',
                        subtitle: _isAcheter ? "Côte d'Azur • Monaco" : 'À la journée • Monaco',
                        onTap: () => _openCategory('Bateaux'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
                child: const BlaivoSectionHeader(title: 'Catégories populaires'),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, 14, AppSpacing.md, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        BlaivoPopularTile(label: 'Voitures', icon: Icons.directions_car_outlined, onTap: () => _openCategory('Voitures')),
                        BlaivoPopularTile(label: 'Motos', icon: Icons.two_wheeler, onTap: () => _openCategory('Motos')),
                        BlaivoPopularTile(label: 'Vélos', icon: Icons.pedal_bike, onTap: () => _openCategory('Vélos')),
                        BlaivoPopularTile(label: 'Scooters', icon: Icons.electric_scooter, onTap: () => _openCategory('Scooters')),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        BlaivoPopularTile(label: 'Bateaux', icon: Icons.directions_boat_outlined, onTap: () => _openCategory('Bateaux')),
                        BlaivoPopularTile(label: 'Camping-cars', icon: Icons.airport_shuttle_outlined, onTap: () => _openCategory('Camping-cars')),
                        BlaivoPopularTile(label: 'Utilitaires', icon: Icons.local_shipping_outlined, onTap: () => _openCategory('Utilitaires')),
                        BlaivoPopularTile(label: 'Machines', icon: Icons.construction, onTap: () => _openCategory('Machines')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
                child: BlaivoSectionHeader(
                  title: _isAcheter ? 'Annonces récentes' : 'Locations récentes',
                  trailingLabel: 'Voir tout',
                  onTrailingTap: _openRecent,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 258,
                child: Builder(builder: (context) {
                  const rentals = <List<String>>[
                    ['BMW Série 3', '89 €/jour', 'Paris (75011)'],
                    ['Mercedes GLC', '129 €/jour', 'Nice (06000)'],
                    ['Renault Clio', '39 €/jour', 'Lyon (69003)'],
                    ['Peugeot 208', '45 €/jour', 'Marseille (13001)'],
                  ];
                  final count = _isAcheter ? annoncesRecentes.length : rentals.length;
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.md, 12, AppSpacing.md, 0),
                    scrollDirection: Axis.horizontal,
                    itemCount: count + 1,
                    separatorBuilder: (context, index) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      if (index == count) {
                        return InkWell(
                          splashFactory: NoSplash.splashFactory,
                          highlightColor: Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          onTap: _openRecent,
                          child: SizedBox(
                            width: 110,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF0B4582)),
                                  child: const Icon(Icons.arrow_forward, color: Colors.white),
                                ),
                                const SizedBox(height: 8),
                                Text('Voir plus', style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        );
                      }
                      if (!_isAcheter) {
                        final r = rentals[index];
                        return BlaivoListingCard(
                          imageAssetPath: 'assets/images/French_city_car_vehicle_listing_photo_blue_1793147456856.jpg',
                          title: r[0],
                          priceLabel: r[1],
                          city: r[2],
                          badgeLabel: 'Louer',
                          onTap: () => _showComingSoon('Location'),
                        );
                      }
                      final demo = annoncesRecentes[index];
                      return BlaivoListingCard(
                        imageAssetPath: demo.image,
                        title: demo.title,
                        priceLabel: demo.price,
                        city: demo.city,
                        badgeLabel: demo.badge,
                        onTap: () => _showComingSoon('Annonce'),
                      );
                    },
                  );
                }),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
                child: const BlaivoSectionHeader(title: 'Parcourir par type'),
              ),
            ),
            SliverToBoxAdapter(
              child: Builder(builder: (context) {
                final items = _isAcheter
                    ? ['Neuf', 'Occasion', 'Automatiques', 'Manuelles', 'Essence']
                    : ['Citadines', 'SUV', 'Électriques', 'Premium', 'Utilitaires', 'Motos'];
                return SizedBox(
                  height: 172,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.md, 12, AppSpacing.md, 0),
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    separatorBuilder: (context, index) => const SizedBox(width: 12),
                    itemBuilder: (context, index) => BlaivoCollectionCard(
                      imageAssetPath: 'assets/images/French_city_car_vehicle_listing_photo_blue_1793147456856.jpg',
                      title: items[index],
                      subtitle: 'Voir les annonces',
                      onTap: () => _openType(items[index]),
                    ),
                  ),
                );
              }),
            ),
            SliverToBoxAdapter(
              child: Builder(builder: (context) {
                final items = _isAcheter
                    ? ['Diesel', 'Hybrides', 'Électriques', 'Leasing']
                    : ['Week-end', 'Longue durée', 'Camping-cars', 'Bateaux'];
                return SizedBox(
                  height: 172,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.md, 12, AppSpacing.md, 0),
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    separatorBuilder: (context, index) => const SizedBox(width: 12),
                    itemBuilder: (context, index) => BlaivoCollectionCard(
                      imageAssetPath: 'assets/images/French_city_car_vehicle_listing_photo_blue_1793147456856.jpg',
                      title: items[index],
                      subtitle: 'Voir les annonces',
                      onTap: () => _openType(items[index]),
                    ),
                  ),
                );
              }),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xl),
                child: Text(
                  'Contenu de démonstration (aucune annonce réelle pour le moment).',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ),
          ],
        ),
      ),
     
             bottomNavigationBar: BlaivoBottomNavBar(
        currentIndex: _bottomIndex,
        onTap: (index) {
          const labels = ['Accueil', 'Parcourir', 'Vendre', 'Messages', 'Profil'];
          if (index == 1) {
            context.go('/parcourir');
          } else if (index == 2) {
            context.go('/vendre');
          } else if (index == 3) {
            context.go('/messages');
          } else if (index == 4) {
            context.go('/profil');
          } else if (index != 0) {
            _showComingSoon(labels[index]);
          }
        },
      ),
    );
  }
}
