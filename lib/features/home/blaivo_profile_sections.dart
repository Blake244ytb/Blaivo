import 'package:blaivo/features/home/blaivo_browse_page.dart' show Listing;
import 'package:blaivo/features/home/profile_repository.dart';
import 'package:flutter/material.dart';

const _bleuFonce = Color.fromARGB(243, 7, 42, 92);
const _gris = Color(0xFF7C93B5);
const _filet = Color(0xFFE6ECF4);

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
  );
}

Future<bool?> _confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
}

class _SubPage extends StatelessWidget {
  const _SubPage({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _bleuFonce,
        elevation: 0,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: child,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: _gris),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: _bleuFonce,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _gris, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Liste d'annonces (Mes annonces / Mes favoris) ----------

class _ListingsView extends StatefulWidget {
  const _ListingsView({
    required this.isConnected,
    required this.loader,
    required this.icon,
    required this.notConnectedText,
    required this.emptyTitle,
    required this.emptyText,
  });
  final bool isConnected;
  final Future<List<Listing>> Function() loader;
  final IconData icon;
  final String notConnectedText;
  final String emptyTitle;
  final String emptyText;

  @override
  State<_ListingsView> createState() => _ListingsViewState();
}

class _ListingsViewState extends State<_ListingsView> {
  Future<List<Listing>>? _future;

  @override
  void initState() {
    super.initState();
    if (widget.isConnected) _future = widget.loader();
  }

  void _reload() {
    setState(() {
      _future = widget.loader();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isConnected) {
      return _Message(
        icon: widget.icon,
        title: 'Non connecté',
        text: widget.notConnectedText,
      );
    }
    return FutureBuilder<List<Listing>>(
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
                const Text('Impossible de charger la liste.'),
                TextButton(onPressed: _reload, child: const Text('Réessayer')),
              ],
            ),
          );
        }
        final items = snap.data ?? const <Listing>[];
        if (items.isEmpty) {
          return _Message(
            icon: widget.icon,
            title: widget.emptyTitle,
            text: widget.emptyText,
          );
        }
        return ListView(
          children: [
            for (final l in items) ...[
              ListTile(
                title: Text(l.title),
                subtitle: Text(l.city),
                trailing: Text(l.priceLabel),
              ),
              const Divider(height: 1, color: _filet),
            ],
          ],
        );
      },
    );
  }
}

class BlaivoMyListingsPage extends StatelessWidget {
  const BlaivoMyListingsPage({super.key, required this.repository});
  final ProfileRepository repository;

  @override
  Widget build(BuildContext context) {
    return _SubPage(
      title: 'Mes annonces',
      child: _ListingsView(
        isConnected: repository.isConnected,
        loader: repository.fetchMyListings,
        icon: Icons.assignment_ind_outlined,
        notConnectedText:
            "Les comptes ne sont pas encore connectés à Blaivo : vos annonces ne peuvent pas s'afficher.",
        emptyTitle: 'Aucune annonce',
        emptyText: 'Vos annonces publiées apparaîtront ici.',
      ),
    );
  }
}

class BlaivoMyFavoritesPage extends StatelessWidget {
  const BlaivoMyFavoritesPage({super.key, required this.repository});
  final ProfileRepository repository;

  @override
  Widget build(BuildContext context) {
    return _SubPage(
      title: 'Mes favoris',
      child: _ListingsView(
        isConnected: repository.isConnected,
        loader: repository.fetchMyFavorites,
        icon: Icons.favorite_border,
        notConnectedText:
            "Les comptes ne sont pas encore connectés à Blaivo : vos favoris ne peuvent pas s'afficher.",
        emptyTitle: 'Aucun favori',
        emptyText: 'Les annonces que vous enregistrez apparaîtront ici.',
      ),
    );
  }
}

// ---------- Mes informations ----------

class BlaivoMyInfoPage extends StatefulWidget {
  const BlaivoMyInfoPage({
    super.key,
    required this.profile,
    required this.repository,
  });
  final UserProfile profile;
  final ProfileRepository repository;

  @override
  State<BlaivoMyInfoPage> createState() => _BlaivoMyInfoPageState();
}

class _BlaivoMyInfoPageState extends State<BlaivoMyInfoPage> {
  late final TextEditingController _name;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.profile.displayName ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final msg = validateDisplayName(_name.text);
    if (msg != null) {
      setState(() => _error = msg);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await widget.repository
          .updateMyProfile(ProfileUpdate(displayName: _name.text.trim()));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ProfileNotConnected {
      if (mounted) {
        _snack(context, "Enregistrement impossible : Blaivo n'est pas encore connecté.");
      }
    } catch (_) {
      if (mounted) _snack(context, "L'enregistrement a échoué. Réessayez.");
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final connected = widget.repository.isConnected;
    return _SubPage(
      title: 'Mes informations',
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (!connected)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              color: const Color(0xFFFFF4D6),
              child: const Text(
                'Non connecté : vos informations ne peuvent pas être modifiées pour le moment.',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B4E00)),
              ),
            ),
          TextField(
            controller: _name,
            enabled: connected && !_saving,
            maxLength: maxDisplayNameLength,
            decoration: InputDecoration(
              labelText: 'Nom ou pseudonyme',
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Type de compte'),
            trailing: Text(
              widget.profile.accountType.label,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: _bleuFonce,
              ),
            ),
          ),
          const Divider(color: _filet),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Photo de profil'),
            subtitle: const Text('Disponible avec la connexion des comptes.'),
            trailing: TextButton(
              onPressed: () => _snack(
                context,
                'Le changement de photo arrive bientôt.',
              ),
              child: const Text('Changer'),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _bleuFonce,
              minimumSize: const Size.fromHeight(50),
            ),
            onPressed: connected && !_saving ? _save : null,
            child: Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
          ),
        ],
      ),
    );
  }
}

// ---------- Paramètres ----------

class BlaivoSettingsPage extends StatelessWidget {
  const BlaivoSettingsPage({super.key, required this.repository});
  final ProfileRepository repository;

  Future<void> _signOut(BuildContext context) async {
    final ok = await _confirm(
      context,
      title: 'Se déconnecter ?',
      text: 'Vous devrez vous reconnecter pour accéder à votre compte.',
      action: 'Se déconnecter',
    );
    if (ok != true || !context.mounted) return;
    try {
      await repository.signOut();
      if (context.mounted) Navigator.of(context).pop(true);
    } on ProfileNotConnected {
      if (context.mounted) {
        _snack(context, "Impossible : Blaivo n'est pas encore connecté.");
      }
    } catch (_) {
      if (context.mounted) _snack(context, 'La déconnexion a échoué.');
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final ok = await _confirm(
      context,
      title: 'Supprimer votre compte ?',
      text:
          'Votre compte et vos données personnelles seront supprimés. Cette action est définitive.',
      action: 'Supprimer mon compte',
    );
    if (ok != true || !context.mounted) return;
    try {
      await repository.deleteMyAccount();
      if (context.mounted) Navigator.of(context).pop(true);
    } on ProfileNotConnected {
      if (context.mounted) {
        _snack(context, "Impossible : Blaivo n'est pas encore connecté.");
      }
    } catch (_) {
      if (context.mounted) _snack(context, 'La suppression a échoué.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SubPage(
      title: 'Paramètres',
      child: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 16, 24, 6),
            child: Text(
              'Compte',
              style: TextStyle(fontWeight: FontWeight.w800, color: _gris),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: _bleuFonce),
            title: const Text('Se déconnecter'),
            onTap: () => _signOut(context),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Color(0xFFB3261E)),
            title: const Text(
              'Supprimer mon compte',
              style: TextStyle(color: Color(0xFFB3261E)),
            ),
            onTap: () => _deleteAccount(context),
          ),
          const Divider(color: _filet),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 10, 24, 6),
            child: Text(
              'Informations légales',
              style: TextStyle(fontWeight: FontWeight.w800, color: _gris),
            ),
          ),
          ListTile(
            title: const Text("Conditions d'utilisation"),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _snack(context, 'Bientôt disponible.'),
          ),
          ListTile(
            title: const Text('Politique de confidentialité'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _snack(context, 'Bientôt disponible.'),
          ),
        ],
      ),
    );
  }
}

// ---------- À propos ----------

class BlaivoAboutPage extends StatelessWidget {
  const BlaivoAboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _SubPage(
      title: 'À propos de Blaivo',
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tous vos véhicules, au même endroit.',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _bleuFonce,
              ),
            ),
            SizedBox(height: 14),
            Text(
              "Blaivo est une plateforme qui met en relation acheteurs, vendeurs, propriétaires et locataires de véhicules et de machines : voitures, motos, vélos, scooters, bateaux, camping-cars, utilitaires, camions, bus, machines agricoles et engins de chantier.",
              style: TextStyle(fontSize: 15, height: 1.45),
            ),
            SizedBox(height: 12),
            Text(
              "Blaivo n'est pas un concessionnaire : l'application est un intermédiaire entre les utilisateurs.",
              style: TextStyle(fontSize: 15, height: 1.45),
            ),
            SizedBox(height: 12),
            Text(
              'Lancement prévu en France et à Monaco.',
              style: TextStyle(fontSize: 15, height: 1.45, color: _gris),
            ),
          ],
        ),
      ),
    );
  }
}
