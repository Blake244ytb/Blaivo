import 'package:blaivo/features/home/home_widgets.dart';
import 'package:blaivo/theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:blaivo/features/home/blaivo_route.dart';

const _bleuFonce = Color(0xFF072A5C);
const _bleu = Color(0xFF0B4582);
const _bleuVif = Color(0xFF1685E8);
const _gris = Color(0xFF5B6B85);

// ---------- Modèles ----------

class Conversation {
  const Conversation({
    required this.id,
    required this.name,
    required this.lastMessage,
    this.username,
    this.lastMessageAt,
    this.unreadCount = 0,
    this.isOfficial = false,
  });
  final String id;
  final String name;
  final String? username; // pseudo, pour la recherche
  final String lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final bool isOfficial;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.sentAt,
    required this.isMine,
  });
  final String id;
  final String text;
  final DateTime sentAt;
  final bool isMine;
}

// ---------- Dépôt (futur point de connexion à la base) ----------

class MessagingNotConnected implements Exception {
  const MessagingNotConnected();
}

abstract class MessagingRepository {
  bool get isConnected;
  Future<List<Conversation>> fetchConversations();
  Future<List<ChatMessage>> fetchMessages(String conversationId);
  Future<void> sendMessage(String conversationId, String text);
  Future<void> markAsRead(String conversationId);

  /// Doit masquer la conversation pour l'utilisateur seulement.
  Future<void> hideConversations(List<String> ids);
}

/// Aucune base connectée : rien n'est inventé, rien ne s'enregistre.
class NotConnectedMessagingRepository implements MessagingRepository {
  const NotConnectedMessagingRepository();

  @override
  bool get isConnected => false;
  @override
  Future<List<Conversation>> fetchConversations() async => const [];
  @override
  Future<List<ChatMessage>> fetchMessages(String conversationId) async =>
      const [];
  @override
  Future<void> sendMessage(String conversationId, String text) =>
      throw const MessagingNotConnected();
  @override
  Future<void> markAsRead(String conversationId) =>
      throw const MessagingNotConnected();
  @override
  Future<void> hideConversations(List<String> ids) =>
      throw const MessagingNotConnected();
}

// ---------- Aides de date ----------

String _two(int n) => n.toString().padLeft(2, '0');
String _hhmm(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _listTime(DateTime d) {
  final now = DateTime.now();
  if (_sameDay(d, now)) return _hhmm(d);
  if (_sameDay(d, now.subtract(const Duration(days: 1)))) return 'Hier';
  return '${_two(d.day)}/${_two(d.month)}';
}

String _dayLabel(DateTime d) {
  final now = DateTime.now();
  if (_sameDay(d, now)) return "Aujourd'hui";
  if (_sameDay(d, now.subtract(const Duration(days: 1)))) return 'Hier';
  return '${_two(d.day)}/${_two(d.month)}/${d.year}';
}

// ---------- Écran Messages ----------

class BlaivoMessagesPage extends StatefulWidget {
  const BlaivoMessagesPage({
    super.key,
    this.repository = const NotConnectedMessagingRepository(),
  });
  final MessagingRepository repository;

  @override
  State<BlaivoMessagesPage> createState() => _BlaivoMessagesPageState();
}

class _BlaivoMessagesPageState extends State<BlaivoMessagesPage> {
  /// Entrée officielle affichée tant que la base n'en fournit pas :
  /// sans heure, sans compteur, sans faux message.
  static const _officialFallback = Conversation(
    id: 'blaivo-assistance',
    name: 'Blaivo Assistance',
    lastMessage: 'Non connecté pour le moment',
    isOfficial: true,
  );

  bool _onlyUnread = false;
  String _query = '';
  bool _editing = false;
  final Set<String> _selected = {};
  List<Conversation> _items = const [];
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.repository.fetchConversations();
      if (!mounted) return;
      setState(() {
        _items = r;
        _loading = false;
        _error = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  List<Conversation> get _all {
    final official = _items.where((c) => c.isOfficial).toList();
    final others = _items.where((c) => !c.isOfficial).toList();
    return [
      if (official.isEmpty) _officialFallback else ...official,
      ...others,
    ];
  }

  int get _unreadConversations => _all.where((c) => c.unreadCount > 0).length;

  List<Conversation> get _visible {
    final q = _query.trim().toLowerCase();
    return _all.where((c) {
      if (_onlyUnread && c.unreadCount == 0) return false;
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) ||
          (c.username ?? '').toLowerCase().contains(q);
    }).toList();
  }

  bool get _hasDeletable => _all.any((c) => !c.isOfficial);

  void _toggleEdit() {
    if (_editing) {
      setState(() {
        _editing = false;
        _selected.clear();
      });
    } else if (!_hasDeletable) {
      _snack('Aucune conversation à supprimer.');
    } else {
      setState(() => _editing = true);
    }
  }

  Future<void> _deleteSelected() async {
    final ids = _selected.toList();
    if (ids.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ids.length == 1
            ? 'Supprimer cette conversation ?'
            : 'Supprimer ${ids.length} conversations ?'),
        content: const Text(
            'Elle sera masquée de votre liste. Les autres participants la conservent.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.repository.hideConversations(ids);
      if (!mounted) return;
      setState(() {
        _items = _items.where((c) => !ids.contains(c.id)).toList();
        _selected.clear();
        _editing = false;
      });
    } on MessagingNotConnected {
      _snack("Suppression impossible : la messagerie n'est pas encore connectée.");
    } catch (_) {
      _snack('Suppression impossible. Réessayez plus tard.');
    }
  }

  void _open(Conversation c) {
    if (_editing) {
      if (c.isOfficial) return;
      setState(() {
        if (!_selected.add(c.id)) _selected.remove(c.id);
      });
      return;
    }
    Navigator.of(context)
    .push(blaivoRoute(
      builder: (_) => BlaivoChatPage(
        conversation: c,
        repository: widget.repository,
      ),
    ))
    .then((_) => _load());
  }

  String get _emptyText {
    if (_query.trim().isNotEmpty) return 'Aucune conversation trouvée.';
    return _onlyUnread
        ? 'Aucun message non lu.'
        : 'Aucune conversation pour le moment.';
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: _bleuFonce,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md + 4,
              MediaQuery.of(context).padding.top + AppSpacing.md,
              AppSpacing.md,
              18,
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Messages',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _editing
                    ? TextButton(
                        onPressed: _toggleEdit,
                        child: const Text(
                          'Terminé',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : IconButton(
                        onPressed: _toggleEdit,
                        tooltip: 'Gérer les conversations',
                        icon: const _PencilSquareIcon(),
                      ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                _Pill(
                  label: 'Tous',
                  selected: !_onlyUnread,
                  onTap: () => setState(() => _onlyUnread = false),
                ),
                const SizedBox(width: 12),
                _Pill(
                  label: 'Non lus ($_unreadConversations)',
                  selected: _onlyUnread,
                  onTap: () => setState(() => _onlyUnread = true),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
            child: SizedBox(
              height: 40,
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Rechercher par nom ou pseudo',
                  hintStyle: const TextStyle(fontSize: 14, color: _gris),
                  prefixIcon: const Icon(Icons.search, size: 20, color: _gris),
                  filled: true,
                  fillColor: const Color(0xFFF1F4F9),
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                for (final c in visible) ...[
                  _ConversationTile(
                    c: c,
                    editing: _editing,
                    selected: _selected.contains(c.id),
                    onTap: () => _open(c),
                  ),
                  const Divider(height: 1, indent: 20, endIndent: 20),
                ],
                if (visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      _emptyText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _gris),
                    ),
                  ),
                if (!widget.repository.isConnected)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Text(
                      "Messagerie non connectée : vos conversations apparaîtront ici quand Blaivo sera relié à sa base de données.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: _gris),
                    ),
                  ),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                if (_error)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: Text(
                        'Impossible de charger vos conversations.',
                        style: TextStyle(color: _gris),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_editing)
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _bleuFonce,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: _selected.isEmpty ? null : _deleteSelected,
                child: Text(
                  _selected.isEmpty
                      ? 'Sélectionnez des conversations'
                      : 'Supprimer (${_selected.length})',
                ),
              ),
            ),
                    BlaivoBottomNavBar(
            currentIndex: 3,
            onTap: (index) {
              if (index == 0) {
                context.go('/');
              } else if (index == 1) {
                context.go('/parcourir');
              } else if (index == 2) {
                context.go('/vendre');
              } else if (index == 4) {
                context.go('/profil');
              }
            },
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? _bleuFonce : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? _bleuFonce : const Color(0xFFD5DCE8),
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : _bleuFonce,
            ),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.c, this.radius = 32});
  final Conversation c;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initial = c.name.isEmpty ? '?' : c.name[0].toUpperCase();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: c.isOfficial ? _bleuFonce : const Color(0xFFE3ECF8),
          child: c.isOfficial
              ? Icon(Icons.groups, color: Colors.white, size: radius * 1.05)
              : Text(
                  initial,
                  style: TextStyle(
                    color: _bleuFonce,
                    fontSize: radius * 0.7,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
        if (c.isOfficial)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: radius * 0.75,
              height: radius * 0.75,
              decoration: BoxDecoration(
                color: _bleuVif,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Icon(Icons.check, color: Colors.white, size: radius * 0.45),
            ),
          ),
      ],
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.c,
    required this.editing,
    required this.selected,
    required this.onTap,
  });
  final Conversation c;
  final bool editing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
        child: Row(
          children: [
            if (editing && !c.isOfficial) ...[
              Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: selected ? _bleuFonce : _gris,
              ),
              const SizedBox(width: 12),
            ],
            _Avatar(c: c),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _bleuFonce,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    c.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, color: _gris),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (c.lastMessageAt != null)
                  Text(
                    _listTime(c.lastMessageAt!),
                    style: const TextStyle(fontSize: 14, color: _gris),
                  ),
                if (c.unreadCount > 0) ...[
                  const SizedBox(height: 6),
                  Container(
                    constraints: const BoxConstraints(minWidth: 26),
                    height: 26,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _bleu,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${c.unreadCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (!editing) const Icon(Icons.chevron_right, color: _gris),
          ],
        ),
      ),
    );
  }
}

// ---------- Écran de discussion ----------

class BlaivoChatPage extends StatefulWidget {
  const BlaivoChatPage({
    super.key,
    required this.conversation,
    required this.repository,
  });
  final Conversation conversation;
  final MessagingRepository repository;

  @override
  State<BlaivoChatPage> createState() => _BlaivoChatPageState();
}

class _BlaivoChatPageState extends State<BlaivoChatPage> {
  final _controller = TextEditingController();
  List<ChatMessage> _messages = const [];
  bool _loading = true;
  bool _error = false;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final m = await widget.repository.fetchMessages(widget.conversation.id);
      if (!mounted) return;
      setState(() {
        _messages = [...m]..sort((a, b) => a.sentAt.compareTo(b.sentAt));
        _loading = false;
        _error = false;
      });
      if (widget.repository.isConnected && widget.conversation.unreadCount > 0) {
        try {
          await widget.repository.markAsRead(widget.conversation.id);
        } catch (_) {}
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.repository.sendMessage(widget.conversation.id, text);
      _controller.clear();
      await _load();
    } on MessagingNotConnected {
      _snack("Envoi impossible : la messagerie n'est pas encore connectée.");
    } catch (_) {
      _snack("Le message n'a pas pu être envoyé.");
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// Messages + séparateurs de date, du plus récent au plus ancien.
  List<Object> get _entries {
    final out = <Object>[];
    DateTime? last;
    for (final m in _messages) {
      if (last == null || !_sameDay(last, m.sentAt)) {
        out.add(_dayLabel(m.sentAt));
      }
      out.add(m);
      last = m.sentAt;
    }
    return out.reversed.toList();
  }

  @override
  Widget build(BuildContext context) {
    final connected = widget.repository.isConnected;
    final entries = _entries;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: _bleuFonce,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.sm,
              MediaQuery.of(context).padding.top + AppSpacing.sm,
              AppSpacing.md,
              14,
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                _Avatar(c: widget.conversation, radius: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.conversation.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!connected)
            Container(
              width: double.infinity,
              color: const Color(0xFFFFF4D6),
              padding: const EdgeInsets.all(12),
              child: const Text(
                "Messagerie non connectée : aucun message ne peut être envoyé ou reçu pour le moment.",
                style: TextStyle(fontSize: 13, color: Color(0xFF6B4E00)),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error
                    ? const Center(
                        child: Text('Impossible de charger la discussion.'),
                      )
                    : entries.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(32),
                              child: Text(
                                'Aucun message pour le moment.',
                                style: TextStyle(color: _gris),
                              ),
                            ),
                          )
                        : ListView.builder(
                            reverse: true,
                            padding: const EdgeInsets.all(16),
                            itemCount: entries.length,
                            itemBuilder: (context, i) {
                              final e = entries[i];
                              if (e is String) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  child: Center(
                                    child: Text(
                                      e,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: _gris,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              return _Bubble(m: e as ChatMessage);
                            },
                          ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: connected,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: connected
                            ? 'Écrire un message…'
                            : 'Messagerie non connectée',
                        filled: true,
                        fillColor: const Color(0xFFF1F4F9),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: _bleuFonce),
                    onPressed: connected && !_sending ? _send : null,
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.m});
  final ChatMessage m;

  @override
  Widget build(BuildContext context) {
    final mine = m.isMine;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 7),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.76,
        ),
        decoration: BoxDecoration(
          color: mine ? _bleuFonce : const Color(0xFFEAF0F8),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              m.text,
              style: TextStyle(
                fontSize: 15,
                color: mine ? Colors.white : _bleuFonce,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _hhmm(m.sentAt),
              style: TextStyle(
                fontSize: 11,
                color: mine ? Colors.white70 : _gris,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// ---------- Icône « écrire / gérer » (carré ouvert + crayon) ----------

class _PencilSquareIcon extends StatelessWidget {
  const _PencilSquareIcon({this.size = 30, this.color = Colors.white});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PencilSquarePainter(color)),
    );
  }
}

class _PencilSquarePainter extends CustomPainter {
  _PencilSquarePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 30);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    const r = 5.0;
    // Carré dont le coin haut-droit est ouvert.
    final square = Path()
      ..moveTo(15, 6)
      ..lineTo(3 + r, 6)
      ..arcToPoint(const Offset(3, 6 + r),
          radius: const Radius.circular(r), clockwise: false)
      ..lineTo(3, 27 - r)
      ..arcToPoint(const Offset(3 + r, 27),
          radius: const Radius.circular(r), clockwise: false)
      ..lineTo(24 - r, 27)
      ..arcToPoint(const Offset(24, 27 - r),
          radius: const Radius.circular(r), clockwise: false)
      ..lineTo(24, 16);
    canvas.drawPath(square, paint);

    // Crayon en diagonale (pointe en bas à gauche).
    final pencil = Path()
      ..moveTo(10, 22)
      ..lineTo(10.77, 17.83)
      ..lineTo(20.32, 8.28)
      ..lineTo(23.72, 11.68)
      ..lineTo(14.17, 21.23)
      ..close();
    canvas.drawPath(pencil, paint);

    // Trait de séparation près de la gomme.
    canvas.drawLine(const Offset(18.2, 10.4), const Offset(21.6, 13.8), paint);
  }

  @override
  bool shouldRepaint(covariant _PencilSquarePainter old) => old.color != color;
}
