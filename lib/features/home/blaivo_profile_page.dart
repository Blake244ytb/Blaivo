import 'package:blaivo/features/home/blaivo_reviews_page.dart';
import 'package:blaivo/features/home/blaivo_profile_sections.dart';
import 'package:blaivo/features/home/home_widgets.dart';
import 'package:blaivo/features/home/profile_repository.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:blaivo/features/home/blaivo_route.dart';


const _bleuFonce = Color(0xFF072A5C);

const _bleuTexte = Color(0xFF0B3A75);

const _gris = Color(0xFF7C93B5);

const _etoile = Color(0xFFF5A623);

const _filet = Color(0xFFE6ECF4);



const _months = [

  'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet',

  'août', 'septembre', 'octobre', 'novembre', 'décembre',

];



String _memberSince(DateTime d) =>

    'Membre depuis ${_months[d.month - 1]} ${d.year}';



String _listingsText(int n) => n == 0

    ? 'Aucune annonce active'

    : n == 1

        ? '1 annonce active'

        : '$n annonces actives';



String _favoritesText(int n) => n == 0

    ? 'Aucun favori'

    : n == 1

        ? '1 véhicule'

        : '$n véhicules';



class BlaivoProfilePage extends StatefulWidget {

  const BlaivoProfilePage({

    super.key,

    this.repository = const NotConnectedProfileRepository(),

  });

  final ProfileRepository repository;



  @override

  State<BlaivoProfilePage> createState() => _BlaivoProfilePageState();

}



class _BlaivoProfilePageState extends State<BlaivoProfilePage> {

  late Future<UserProfile?> _future;



  @override

  void initState() {

    super.initState();

    _future = widget.repository.fetchMyProfile();

  }



  void _reload() {

    setState(() {

      _future = widget.repository.fetchMyProfile();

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



  /// Ouvre une page et recharge le profil au retour (si quelque chose a changé).

  void _push(Widget page) {

    Navigator.of(context)

        .push(blaivoRoute(builder: (_) => page))

        .then((_) {

      if (mounted) _reload();

    });

  }



    void _onTab(int index) {
    if (index == 0) {
      context.go('/');
    } else if (index == 1) {
      context.go('/parcourir');
    } else if (index == 2) {
      context.go('/vendre');
    } else if (index == 3) {
      context.go('/messages');
    }
  }



  Widget _loggedIn(UserProfile p) {

    final name = (p.displayName ?? '').trim();

    final hasRating = p.reviewCount > 0 && p.ratingAverage != null;

    return ListView(

      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),

      children: [

        Align(

          alignment: Alignment.centerRight,

          child: IconButton(

            onPressed: () =>

                _push(BlaivoSettingsPage(repository: widget.repository)),

            tooltip: 'Paramètres',

            icon: const Icon(Icons.settings_outlined,

                color: _bleuFonce, size: 28),

          ),

        ),

        Row(

          children: [

            _ProfileAvatar(url: p.avatarUrl),

            const SizedBox(width: 20),

            Expanded(

              child: Column(

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  Text(

                    name.isEmpty ? 'Profil à compléter' : name,

                    maxLines: 1,

                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(

                      fontSize: 28,

                      fontWeight: FontWeight.w800,

                      color: _bleuFonce,

                    ),

                  ),

                  const SizedBox(height: 4),

                  Text(

                    _memberSince(p.memberSince),

                    style: const TextStyle(fontSize: 16, color: _gris),

                  ),

                ],

              ),

            ),

          ],

        ),

        const SizedBox(height: 18),

        Row(

          children: [

            Expanded(

              child: InkWell(

                splashFactory: NoSplash.splashFactory,

                highlightColor: Colors.transparent,

                onTap: () => _push(BlaivoReviewsPage(

                  userId: p.id,

                  repository: widget.repository,

                  ratingAverage: p.ratingAverage,

                  reviewCount: p.reviewCount,

                )),

                child: Padding(

                  padding: const EdgeInsets.symmetric(vertical: 6),

                  child: Row(

                    children: [

                      Icon(

                        hasRating ? Icons.star : Icons.star_border,

                        color: hasRating ? _etoile : _gris,

                        size: 28,

                      ),

                      const SizedBox(width: 8),

                      Flexible(

                        child: Text(

                          hasRating

                              ? '${formatRating(p.ratingAverage!)} (${p.reviewCount} avis)'

                              : "Pas encore d'avis",

                          maxLines: 1,

                          overflow: TextOverflow.ellipsis,

                          style: const TextStyle(

                            fontSize: 17,

                            fontWeight: FontWeight.w700,

                            color: _bleuTexte,

                          ),

                        ),

                      ),

                    ],

                  ),

                ),

              ),

            ),

            Container(

              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),

              decoration: BoxDecoration(

                color: const Color(0xFFE9F1FB),

                borderRadius: BorderRadius.circular(999),

              ),

              child: Text(

                p.accountType.label,

                style: const TextStyle(

                  fontSize: 16,

                  fontWeight: FontWeight.w800,

                  color: Color(0xFF1F5FA8),

                ),

              ),

            ),

          ],

        ),

        const SizedBox(height: 14),

        const Divider(height: 1, color: _filet),

        _MenuRow(

          icon: Icons.assignment_ind_outlined,

          title: 'Mes annonces',

          subtitle: _listingsText(p.activeListingsCount),

          onTap: () =>

              _push(BlaivoMyListingsPage(repository: widget.repository)),

        ),

        _MenuRow(

          icon: Icons.favorite_border,

          title: 'Mes favoris',

          subtitle: _favoritesText(p.favoritesCount),

          onTap: () =>

              _push(BlaivoMyFavoritesPage(repository: widget.repository)),

        ),

        _MenuRow(

          icon: Icons.chat_bubble_outline,

          title: 'Mes messages',

          onTap: () => context.go('/messages'),

        ),

        _MenuRow(

          icon: Icons.person_outline,

          title: 'Mes informations',

          onTap: () => _push(

              BlaivoMyInfoPage(profile: p, repository: widget.repository)),

        ),

        _MenuRow(

          icon: Icons.settings_outlined,

          title: 'Paramètres',

          onTap: () =>

              _push(BlaivoSettingsPage(repository: widget.repository)),

        ),

        _MenuRow(

          icon: Icons.help_outline,

          title: 'Aide & Contact',

          onTap: () => _soon('Aide & Contact'),

        ),

        _MenuRow(

          icon: Icons.info_outline,

          title: 'À propos de Blaivo',

          onTap: () => _push(const BlaivoAboutPage()),

        ),

      ],

    );

  }



  Widget _loggedOut() {

    return ListView(

      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),

      children: [

        const Center(child: _ProfileAvatar(url: null)),

        const SizedBox(height: 18),

        const Text(

          "Vous n'êtes pas connecté",

          textAlign: TextAlign.center,

          style: TextStyle(

            fontSize: 24,

            fontWeight: FontWeight.w800,

            color: _bleuFonce,

          ),

        ),

        const SizedBox(height: 8),

        Text(

          widget.repository.isConnected

              ? 'Connectez-vous pour gérer vos annonces, vos favoris et vos messages.'

              : 'Les comptes ne sont pas encore connectés à Blaivo.',

          textAlign: TextAlign.center,

          style: const TextStyle(fontSize: 15, color: _gris),

        ),

        const SizedBox(height: 20),

        FilledButton(

          style: FilledButton.styleFrom(

            backgroundColor: _bleuFonce,

            minimumSize: const Size.fromHeight(50),

          ),

          onPressed: () => _soon('Connexion'),

          child: const Text('Se connecter'),

        ),

        const SizedBox(height: 10),

        OutlinedButton(

          style: OutlinedButton.styleFrom(

            minimumSize: const Size.fromHeight(50),

            foregroundColor: _bleuFonce,

          ),

          onPressed: () => _soon('Création de compte'),

          child: const Text('Créer un compte'),

        ),

        const SizedBox(height: 18),

        const Divider(height: 1, color: _filet),

        _MenuRow(

          icon: Icons.help_outline,

          title: 'Aide & Contact',

          onTap: () => _soon('Aide & Contact'),

        ),

        _MenuRow(

          icon: Icons.info_outline,

          title: 'À propos de Blaivo',

          onTap: () => _push(const BlaivoAboutPage()),

        ),

      ],

    );

  }



   @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        // Pas de base connectée = pas de profil à charger : on affiche
        // directement l'écran « non connecté », sans écran blanc.
        child: !widget.repository.isConnected
            ? _loggedOut()
            : FutureBuilder<UserProfile?>(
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
                          const Text('Impossible de charger votre profil.'),
                          TextButton(
                            onPressed: _reload,
                            child: const Text('Réessayer'),
                          ),
                        ],
                      ),
                    );
                  }
                  final profile = snap.data;
                  return profile == null ? _loggedOut() : _loggedIn(profile);
                },
              ),
      ),
      bottomNavigationBar: BlaivoBottomNavBar(currentIndex: 4, onTap: _onTab),
    );
  }

}



class _ProfileAvatar extends StatelessWidget {

  const _ProfileAvatar({required this.url});

  final String? url;



  @override

  Widget build(BuildContext context) {

    const fallback = Icon(Icons.person, size: 62, color: Color(0xFF2F5F94));

    final u = url;

    return Container(

      width: 92,

      height: 92,

      decoration: BoxDecoration(

        shape: BoxShape.circle,

        color: Colors.white,

        border: Border.all(color: _bleuTexte, width: 2.5),

      ),

      child: ClipOval(

        child: (u == null || u.isEmpty)

            ? fallback

            : Image.network(

                u,

                fit: BoxFit.cover,

                errorBuilder: (context, error, stack) => fallback,

              ),

      ),

    );

  }

}



class _MenuRow extends StatelessWidget {

  const _MenuRow({

    required this.icon,

    required this.title,

    required this.onTap,

    this.subtitle,

  });

  final IconData icon;

  final String title;

  final String? subtitle;

  final VoidCallback onTap;



  @override

  Widget build(BuildContext context) {

    return InkWell(

      splashFactory: NoSplash.splashFactory,

      highlightColor: Colors.transparent,

      onTap: onTap,

      child: Container(

        padding: const EdgeInsets.symmetric(vertical: 18),

        decoration: const BoxDecoration(

          border: Border(bottom: BorderSide(color: _filet)),

        ),

        child: Row(

          children: [

            Icon(icon, size: 30, color: _bleuFonce),

            const SizedBox(width: 20),

            Expanded(

              child: Column(

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  Text(

                    title,

                    style: const TextStyle(

                      fontSize: 18,

                      fontWeight: FontWeight.w800,

                      color: _bleuTexte,

                    ),

                  ),

                  if (subtitle != null) ...[

                    const SizedBox(height: 3),

                    Text(

                      subtitle!,

                      style: const TextStyle(fontSize: 14, color: _gris),

                    ),

                  ],

                ],

              ),

            ),

            const Icon(Icons.chevron_right, color: _bleuFonce),

          ],

        ),

      ),

    );

  }

}
