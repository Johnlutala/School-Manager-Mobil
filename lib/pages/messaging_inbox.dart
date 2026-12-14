import 'dart:async';

import 'package:flutter/material.dart';

import '../api/mobile_api.dart';
import '../service/session_service.dart';
import 'Parent/message_parent.dart';
import 'Professeur/message_professeur.dart';

class MessageBell extends StatefulWidget {
  const MessageBell({super.key});

  @override
  State<MessageBell> createState() => _MessageBellState();
}

class _MessageBellState extends State<MessageBell> {
  final _api = MobileApi();
  Timer? _timer;
  int _unread = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_loading) return;
    _loading = true;
    try {
      final data = await _api.messageConversations();
      if (mounted) setState(() => _unread = (data['nonLus'] as num).toInt());
    } catch (error) {
      debugPrint(
          'Impossible de charger les notifications de messagerie : $error');
    } finally {
      _loading = false;
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Messagerie',
        onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const MessagingInboxPage(),
          ));
          if (mounted) await _refresh();
        },
        icon: Badge(
          isLabelVisible: _unread > 0,
          label: Text(_unread > 99 ? '99+' : '$_unread'),
          child: const Icon(Icons.notifications_none_rounded,
              color: Color(0xffF5A000), size: 25),
        ),
      );
}

class MessagingInboxPage extends StatefulWidget {
  const MessagingInboxPage({super.key, this.api, this.isAdmin = false});

  final MobileApi? api;
  final bool isAdmin;

  @override
  State<MessagingInboxPage> createState() => _MessagingInboxPageState();
}

class _MessagingInboxPageState extends State<MessagingInboxPage> {
  late final _api = widget.api ?? MobileApi();
  Timer? _timer;
  List<Map<String, dynamic>> _conversations = [];
  int _legacy = 0;
  bool _loading = true;
  bool _pending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_pending) return;
    _pending = true;
    try {
      final data = await _api.messageConversations();
      final items = data['conversations'];
      if (items is! List || data['anciensMessagesNonLus'] is! num) {
        throw const FormatException('Réponse de messagerie invalide.');
      }
      if (items.any((item) =>
          item is! Map<String, dynamic> ||
          item['type'] is! String ||
          item['personneId'] is! num ||
          item['ecoleId'] is! num ||
          item['nom'] is! String ||
          item['ecole'] is! String ||
          item['dernierMessage'] is! String ||
          item['nonLus'] is! num)) {
        throw const FormatException('Conversation invalide.');
      }
      if (mounted) {
        setState(() {
          _conversations = items.cast<Map<String, dynamic>>();
          _legacy = (data['anciensMessagesNonLus'] as num).toInt();
          _loading = false;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    } finally {
      _pending = false;
    }
  }

  Future<void> _startConversation() async {
    final user = await const SessionService().currentUser();
    if (!mounted) return;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Compte utilisateur introuvable.')),
      );
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Contacter la direction')),
        body: MessagesParentPage(isParent: user.dashboardRole == 'parent'),
      ),
    ));
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xffF7F8FA),
        appBar: AppBar(
          title: const Text('Messagerie'),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xff202B3C),
        ),
        floatingActionButton: widget.isAdmin
            ? null
            : FloatingActionButton(
                onPressed: _startConversation,
                tooltip: 'Contacter la direction',
                child: const Icon(Icons.edit_outlined),
              ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Impossible de charger la messagerie : $_error',
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: _refresh,
                            child: const Text('Réessayer'),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        if (_legacy > 0)
                          ListTile(
                            title: const Text('Messages précédents'),
                            subtitle: Text('$_legacy non lu(s)'),
                            onTap: () async {
                              await Navigator.of(context)
                                  .push(MaterialPageRoute<void>(
                                builder: (_) => Scaffold(
                                  appBar: AppBar(
                                      title: const Text('Messages précédents')),
                                  body: const SafeArea(
                                      child: MessagesProfesseurPage()),
                                ),
                              ));
                              if (mounted) await _refresh();
                            },
                          ),
                        if (_conversations.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(32),
                            child: Column(
                              children: [
                                Icon(Icons.forum_outlined,
                                    size: 40, color: Color(0xff8490A1)),
                                SizedBox(height: 12),
                                Text('Aucune conversation.'),
                              ],
                            ),
                          ),
                        for (final item in _conversations)
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 6),
                            leading: const CircleAvatar(
                              radius: 25,
                              backgroundColor: Color(0xffE8EEF5),
                              child: Icon(Icons.person_outline,
                                  color: Color(0xff193B64)),
                            ),
                            title: Text(
                              '${item['nom']} · ${item['ecole']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Text('${item['dernierMessage']}',
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                            trailing: (item['nonLus'] as num).toInt() > 0
                                ? Badge(label: Text('${item['nonLus']}'))
                                : null,
                            onTap: () async {
                              await Navigator.of(context)
                                  .push(MaterialPageRoute<void>(
                                builder: (_) => _ConversationPage(
                                  api: _api,
                                  item: item,
                                  showStatus: widget.isAdmin,
                                ),
                              ));
                              if (mounted) await _refresh();
                            },
                          ),
                      ],
                    ),
                  ),
      );
}

class _ConversationPage extends StatefulWidget {
  const _ConversationPage({
    required this.api,
    required this.item,
    required this.showStatus,
  });
  final MobileApi api;
  final Map<String, dynamic> item;
  final bool showStatus;

  @override
  State<_ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<_ConversationPage> {
  final _text = TextEditingController();
  Timer? _timer;
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _pending = false;
  bool _sending = false;
  bool? _recipientOnline;
  String? _error;

  String get _type => widget.item['type'] as String;
  int get _personId => (widget.item['personneId'] as num).toInt();
  int get _schoolId => (widget.item['ecoleId'] as num).toInt();

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_pending || _sending) return;
    _pending = true;
    try {
      final data =
          await widget.api.messageConversation(_type, _personId, _schoolId);
      if (data['messages'] is! List) {
        throw const FormatException('Réponse invalide.');
      }
      final items = data['messages'] as List;
      if (items.any((item) =>
          item is! Map<String, dynamic> ||
          item['contenu'] is! String ||
          item['deMoi'] is! bool ||
          (item['luParDestinataire'] != null &&
              item['luParDestinataire'] is! bool))) {
        throw const FormatException('Message invalide.');
      }
      final online = data['destinataireEnLigne'];
      if (online != null && online is! bool) {
        throw const FormatException('Statut de présence invalide.');
      }
      if (mounted) {
        setState(() {
          _messages = items.cast<Map<String, dynamic>>();
          _recipientOnline = online as bool?;
          _loading = false;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    } finally {
      _pending = false;
    }
  }

  Future<void> _send() async {
    final content = _text.text.trim();
    if (content.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.api
          .sendConversationMessage(_type, _personId, _schoolId, content);
      if (mounted) _text.clear();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Envoi impossible : $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        await _refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xff202B3C),
          title: Text('${widget.item['nom']} · ${widget.item['ecole']}'),
        ),
        backgroundColor: const Color(0xffF0F2F5),
        body: Column(children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text('Chargement impossible : $_error',
                                  textAlign: TextAlign.center),
                            ),
                            TextButton(
                                onPressed: _refresh,
                                child: const Text('Réessayer')),
                          ],
                        ),
                      )
                    : _messages.isEmpty
                        ? const Center(
                            child:
                                Text('Aucun message dans cette conversation.'),
                          )
                        : ListView.builder(
                            reverse: true,
                            padding: const EdgeInsets.all(16),
                            itemCount: _messages.length,
                            itemBuilder: (_, index) {
                              final message =
                                  _messages[_messages.length - 1 - index];
                              final mine = message['deMoi'] == true;
                              return Align(
                                alignment: mine
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.sizeOf(context).width * 0.78,
                                  ),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: mine
                                        ? const Color(0xffDDE9F4)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('${message['contenu']}'),
                                      if (widget.showStatus && mine) ...[
                                        const SizedBox(height: 4),
                                        _MessageStatus(
                                          read: message['luParDestinataire'] ==
                                              true,
                                          online: _recipientOnline == true,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      enabled: !_sending,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 10000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Écrire un message',
                        counterText: '',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    tooltip: 'Envoyer',
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xff193B64),
                      foregroundColor: Colors.white,
                    ),
                    icon: _sending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ]),
      );
}

class _MessageStatus extends StatelessWidget {
  const _MessageStatus({required this.read, required this.online});

  final bool read;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final label = read
        ? 'Lu'
        : online
            ? 'Destinataire connecté'
            : 'Envoyé';
    return Semantics(
      label: label,
      child: Icon(
        read || online ? Icons.done_all_rounded : Icons.done_rounded,
        size: 16,
        color: read ? const Color(0xff34B7F1) : const Color(0xff667085),
      ),
    );
  }
}
