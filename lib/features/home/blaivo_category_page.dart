import 'package:blaivo/features/home/blaivo_browse_page.dart';
import 'package:blaivo/features/home/home_widgets.dart';
import 'package:blaivo/theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:blaivo/features/home/blaivo_route.dart';

/// Marques (voitures, motos, scooters) ou types (autres catégories).
/// Listes écrites dans le code pour l'instant : elles viendront de la base.
const _brandsByCategory = <String, List<String>>{
  'voitures': [
    'Abarth', 'Alfa Romeo', 'Aston Martin', 'Audi', 'Bentley', 'BMW',
    'Citroën', 'Cupra', 'Dacia', 'DS', 'Ferrari', 'Fiat', 'Ford', 'Honda',
    'Hyundai', 'Jeep', 'Kia', 'Lamborghini', 'Land Rover', 'Lexus',
    'Maserati', 'Mazda', 'McLaren', 'Mercedes-Benz', 'Mini', 'Mitsubishi',
    'Nissan', 'Opel', 'Peugeot', 'Porsche', 'Renault', 'Rolls-Royce',
    'Seat', 'Skoda', 'Smart', 'Suzuki', 'Tesla', 'Toyota', 'Volkswagen',
    'Volvo', 'Autres marques',
  ],
  'motos': [
    'BMW', 'Ducati', 'Harley-Davidson', 'Honda', 'Kawasaki', 'KTM',
    'Piaggio', 'Suzuki', 'Triumph', 'Vespa', 'Yamaha', 'Autres marques',
  ],
  'scooters': [
    'BMW', 'Honda', 'Kymco', 'Peugeot', 'Piaggio', 'Segway', 'Sym',
    'Vespa', 'Xiaomi', 'Yamaha', 'Autres marques',
  ],
  'velos': [
    'VTT', 'Vélos de route', 'Vélos de ville', 'Vélos électriques',
    'Gravel', 'Vélos enfant', 'Autres',
  ],
  'bateaux': [
    'Voiliers', 'Bateaux à moteur', 'Yachts', 'Semi-rigides', 'Jet-skis',
    'Péniches', 'Autres',
  ],
  'camping-cars': [
    'Profilés', 'Intégraux', 'Capucines', 'Vans aménagés',
    'Fourgons aménagés', 'Autres',
  ],
  'utilitaires': [
    'Fourgons', 'Camionnettes', 'Plateaux', 'Bennes', 'Frigorifiques',
    'Autres',
  ],
  'camions': [
    'Tracteurs routiers', 'Porteurs', 'Bennes', 'Frigorifiques',
    'Plateaux', 'Autres',
  ],
  'bus': ['Autocars', 'Bus urbains', 'Minibus', 'Autres'],
  'machines-agricoles': [
    'Tracteurs', 'Moissonneuses', 'Ensileuses', 'Remorques', 'Autres',
  ],
  'machines-chantier': [
    'Pelles', 'Chargeuses', 'Bulldozers', 'Grues', 'Nacelles', 'Autres',
  ],
};

const _bleuFonce = Color(0xFF072A5C);

// ---------- Page 1 : « Tous » + marques ou types ----------

class BlaivoCategoryPage extends StatelessWidget {
  const BlaivoCategoryPage({
    super.key,
    required this.category,
    required this.isAcheter,
    this.repository = const DemoListingRepository(),
  });
  final BlaivoCategory category;
  final bool isAcheter;
  final ListingRepository repository;

  void _open(BuildContext context, String? brand) {
    Navigator.of(context).push(
      blaivoRoute(

        builder: (_) => BlaivoListingsPage(

          category: category,

          brand: brand,

          isAcheter: isAcheter,

          repository: repository,

        ),

      ),

    );

  }



  @override

  Widget build(BuildContext context) {

    final items = _brandsByCategory[category.id] ?? const <String>[];

    return Scaffold(

      body: Column(

        children: [

          _BlueHeader(

            title: category.label,

            onBack: () => Navigator.of(context).maybePop(),

          ),

          Expanded(

            child: ListView(

              children: [

                _Row(

                  label: 'Tous',

                  leading: Icons.apps,

                  bold: true,

                  onTap: () => _open(context, null),

                ),

                for (final b in items)

                  _Row(label: b, onTap: () => _open(context, b)),

                if (items.isEmpty)

                  const Padding(

                    padding: EdgeInsets.all(24),

                    child: Text(

                      'Les choix de cette catégorie arrivent bientôt.',

                      textAlign: TextAlign.center,

                    ),

                  ),

              ],

            ),

          ),

        ],

      ),

      bottomNavigationBar: _bottomBar(context),

    );

  }

}



// ---------- Page 2 : liste des annonces ----------



class BlaivoListingsPage extends StatefulWidget {

  const BlaivoListingsPage({

    super.key,

    required this.category,

    required this.brand,

    required this.isAcheter,

    required this.repository,

  });

  final BlaivoCategory category;

  final String? brand; // null = « Tous »

  final bool isAcheter;

  final ListingRepository repository;



  @override

  State<BlaivoListingsPage> createState() => _BlaivoListingsPageState();

}



class _BlaivoListingsPageState extends State<BlaivoListingsPage> {

  int? _doors; // null = « Toutes »

  late Future<List<Listing>> _future;



  @override

  void initState() {

    super.initState();

    _load();

  }



  void _load() {

    // Les filtres (marque, portes) seront appliqués quand les annonces

    // auront ces champs. Pour l'instant, aucune base n'est connectée.

    _future = widget.repository.fetchListings(

      categoryId: widget.category.id,

      mode: widget.isAcheter ? ListingMode.acheter : ListingMode.louer,

    );

  }



  Widget _doorChips() {

    const options = <int?>[null, 2, 3, 4, 5];

    return SizedBox(

      height: 56,

      child: ListView(

        scrollDirection: Axis.horizontal,

        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),

        children: [

          for (final o in options)

            Padding(

              padding: const EdgeInsets.only(right: 8),

              child: ChoiceChip(

                label: Text(o == null ? 'Toutes' : '$o portes'),

                selected: _doors == o,

                onSelected: (_) => setState(() {

                  _doors = o;

                  _load();

                }),

              ),

            ),

        ],

      ),

    );

  }



  @override

  Widget build(BuildContext context) {

    return Scaffold(

      body: Column(

        children: [

          _BlueHeader(

            title: widget.brand ?? widget.category.label,

            onBack: () => Navigator.of(context).maybePop(),

          ),

          if (widget.category.id == 'voitures') _doorChips(),

          Expanded(

            child: FutureBuilder<List<Listing>>(

              future: _future,

              builder: (context, snap) {

                if (snap.connectionState != ConnectionState.done) {

                  return const Center(child: CircularProgressIndicator());

                }

                if (snap.hasError) {

                  return const Center(

                    child: Text('Impossible de charger les annonces.'),

                  );

                }

                final items = snap.data ?? const <Listing>[];

                if (items.isEmpty) {

                  return const Center(

                    child: Text('Aucune annonce pour le moment.'),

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

      bottomNavigationBar: _bottomBar(context),

    );

  }

}



// ---------- Éléments communs ----------



Widget _bottomBar(BuildContext context) {
  return BlaivoBottomNavBar(
    currentIndex: 1,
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
  );
}




class _BlueHeader extends StatelessWidget {

  const _BlueHeader({required this.title, required this.onBack});

  final String title;

  final VoidCallback onBack;



  @override

  Widget build(BuildContext context) {

    return Container(

      width: double.infinity,

      decoration: const BoxDecoration(

        color: _bleuFonce,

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

            onPressed: onBack,

            icon: const Icon(Icons.arrow_back, color: Colors.white),

          ),

          Expanded(

            child: Text(

              title,

              maxLines: 1,

              overflow: TextOverflow.ellipsis,

              style: const TextStyle(

                color: Colors.white,

                fontSize: 22,

                fontWeight: FontWeight.w700,

              ),

            ),

          ),

        ],

      ),

    );

  }

}



class _Row extends StatelessWidget {

  const _Row({

    required this.label,

    required this.onTap,

    this.leading,

    this.bold = false,

  });

  final String label;

  final VoidCallback onTap;

  final IconData? leading;

  final bool bold;



  @override

  Widget build(BuildContext context) {

    final scheme = Theme.of(context).colorScheme;

    return InkWell(

      splashFactory: NoSplash.splashFactory,

      highlightColor: Colors.transparent,

      onTap: onTap,

      child: Container(

        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),

        decoration: BoxDecoration(

          border: Border(

            bottom: BorderSide(color: scheme.outline.withValues(alpha: 0.18)),

          ),

        ),

        child: Row(

          children: [

            if (leading != null) ...[

              Icon(leading, color: scheme.primary, size: 22),

              const SizedBox(width: 14),

            ],

            Expanded(

              child: Text(

                label,

                style: TextStyle(

                  fontSize: 17,

                  fontWeight: bold ? FontWeight.w800 : FontWeight.w500,

                ),

              ),

            ),

            if (!bold)

              Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),

          ],

        ),

      ),

    );

  }

}
