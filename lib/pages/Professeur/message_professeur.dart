import 'package:flutter/material.dart';
import 'package:to_do_app/api/mobile_api.dart';
import '../Parent/message_parent.dart';

class MessagesProfesseurPage extends StatefulWidget {
  const MessagesProfesseurPage({
    super.key,
    this.onUnreadCountChanged,
  });

  final ValueChanged<int>? onUnreadCountChanged;

  @override
  State<MessagesProfesseurPage> createState() => _MessagesProfesseurPageState();
}

class _MessagesProfesseurPageState extends State<MessagesProfesseurPage> {
  static const Color primary = Color(0xff25324B);
  static const Color accent = Color(0xff356AE6);
  static const Color background = Color(0xffF5F7FB);

  final MobileApi _api = MobileApi();

  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  String? _error;

  int get _unreadCount =>
      _messages.where((message) => message['lu'] != true).length;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await _api.teacherMessages();

      final records = response['messages'];

      if (!mounted) return;

      setState(() {
        _messages = records is List
            ? records
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
            : [];
        _loading = false;
      });

// Transmettre le nombre de messages non lus au dashboard.
      widget.onUnreadCountChanged?.call(_unreadCount);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openMessage(Map<String, dynamic> message) async {
    final id = int.tryParse(message['id'].toString());

    if (id == null) return;

    try {
      final detail = await _api.teacherMessage(id);

      if (!mounted) return;

      // Afficher le détail du message.
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MessageDetailPage(message: detail),
        ),
      );

      // Actualiser la boîte après consultation.
      await _loadMessages();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d’ouvrir le message : $e')),
      );
    }
  }

  String _formatDate(dynamic value) {
    if (value == null) return '';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return value.toString();

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year} à '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Messages',
                        style: TextStyle(
                          color: primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (_unreadCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xffFFF0E8),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$_unreadCount non lu(s)',
                          style: const TextStyle(
                            color: Color(0xffD65B2B),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    IconButton(
                      onPressed: _loadMessages,
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                const Text(
                  'Consultez vos communications et messages reçus.',
                  style: TextStyle(
                    color: Color(0xff667085),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Direction')),
                        body: const SafeArea(
                          child: MessagesParentPage(isParent: false),
                        ),
                      ),
                    ));
                    if (mounted) await _loadMessages();
                  },
                  icon: const Icon(Icons.chat_outlined),
                  label: const Text('Contacter la direction'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: accent),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 45,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 15),
              const Text(
                'Impossible de charger les messages',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xff667085),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _loadMessages,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    if (_messages.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadMessages,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 100),
            Icon(
              Icons.mark_email_read_outlined,
              size: 75,
              color: Color(0xffAAB5C7),
            ),
            SizedBox(height: 20),
            Center(
              child: Text(
                'Aucun message',
                style: TextStyle(
                  color: primary,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            SizedBox(height: 10),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 35),
              child: Text(
                'Les communications de la direction apparaîtront ici.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xff667085),
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadMessages,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _messages.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final message = _messages[index];
          final isUnread = message['lu'] != true;

          return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () => _openMessage(message),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: isUnread
                        ? accent.withValues(alpha: .35)
                        : const Color(0xffE8ECF3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 23,
                      backgroundColor: accent.withValues(alpha: .09),
                      child: Icon(
                        isUnread
                            ? Icons.mark_email_unread_rounded
                            : Icons.mark_email_read_rounded,
                        color: accent,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  message['expediteur']?.toString() ??
                                      'Administration',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              if (isUnread)
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            message['sujet']?.toString() ?? 'Sans sujet',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: primary,
                              fontSize: 13,
                              fontWeight:
                                  isUnread ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            message['contenu']?.toString() ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xff667085),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Text(
                            _formatDate(message['envoyeLe']),
                            style: const TextStyle(
                              color: Color(0xff98A2B3),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xff98A2B3),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class MessageDetailPage extends StatefulWidget {
  const MessageDetailPage({
    super.key,
    required this.message,
  });

  final Map<String, dynamic> message;

  @override
  State<MessageDetailPage> createState() => _MessageDetailPageState();
}

class _MessageDetailPageState extends State<MessageDetailPage> {
  static const Color primary = Color(0xff25324B);
  static const Color accent = Color(0xff356AE6);

  final MobileApi _api = MobileApi();
  bool _markingAsRead = false;

  @override
  void initState() {
    super.initState();
    _markAsRead();
  }

  Future<void> _markAsRead() async {
    if (widget.message['lu'] == true) return;

    final id = int.tryParse(widget.message['id'].toString());

    if (id == null) return;

    setState(() => _markingAsRead = true);

    try {
      await _api.markTeacherMessageAsRead(id);
    } catch (_) {
      // Le contenu reste consultable même si le marquage échoue.
    }

    if (!mounted) return;

    setState(() => _markingAsRead = false);
  }

  String _formatDate(dynamic value) {
    if (value == null) return '';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return value.toString();

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year} à '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;

    return Scaffold(
      backgroundColor: const Color(0xffF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: primary,
        elevation: 0,
        title: const Text(
          'Détail du message',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    radius: 23,
                    backgroundColor: Color(0xffEAF1FF),
                    child: Icon(
                      Icons.mail_outline_rounded,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message['expediteur']?.toString() ?? 'Administration',
                      style: const TextStyle(
                        color: primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                message['sujet']?.toString() ?? 'Sans sujet',
                style: const TextStyle(
                  color: primary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _formatDate(message['envoyeLe']),
                style: const TextStyle(
                  color: Color(0xff98A2B3),
                  fontSize: 11,
                ),
              ),
              const Divider(height: 30),
              Text(
                message['contenu']?.toString() ?? '',
                style: const TextStyle(
                  color: Color(0xff475467),
                  fontSize: 14,
                  height: 1.8,
                ),
              ),
              const SizedBox(height: 25),
              if (_markingAsRead)
                const Row(
                  children: [
                    SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accent,
                      ),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Mise à jour du statut...',
                      style: TextStyle(
                        color: Color(0xff667085),
                        fontSize: 11,
                      ),
                    ),
                  ],
                )
              else
                const Row(
                  children: [
                    Icon(
                      Icons.done_all_rounded,
                      color: Color(0xff16A36A),
                      size: 18,
                    ),
                    SizedBox(width: 7),
                    Text(
                      'Message consulté',
                      style: TextStyle(
                        color: Color(0xff16A36A),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
