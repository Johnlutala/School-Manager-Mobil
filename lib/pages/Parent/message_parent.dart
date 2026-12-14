import 'package:flutter/material.dart';

import '../../api/mobile_api.dart';
import '../Admin/admin_style.dart';
import '../dashboard_shell.dart';
import 'dart:async';

const _green = Color(0xff075E54);
const _greenLight = Color(0xffDCF8C6);
const _chatBackground = Color(0xffEFEAE2);
const _textDark = Color(0xff25324B);
const _muted = Color(0xff667085);

class MessagesParentPage extends StatefulWidget {
  const MessagesParentPage({super.key, this.api, this.isParent = true});

  final MobileApi? api;
  final bool isParent;

  @override
  State<MessagesParentPage> createState() => _MessagesParentPageState();
}

class _MessagesParentPageState extends State<MessagesParentPage> {
  late final MobileApi _api = widget.api ?? MobileApi();

  late Future<Map<String, dynamic>> _schools = _loadSchools();

  Future<Map<String, dynamic>> _loadSchools() => widget.isParent
      ? _api.parentMessageSchools()
      : _api.schoolMessageSchools();

  Map<String, dynamic>? _selectedSchool;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _schools,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Center(
            child: CircularProgressIndicator(
              color: widget.isParent ? AdminStyle.primary : _green,
            ),
          );
        }

        if (snapshot.hasError) {
          return DashboardError(
            message: snapshot.error.toString(),
            retry: () {
              setState(() {
                _schools = _loadSchools();
              });
            },
          );
        }

        final schools = dashboardRecords(snapshot.data!, ['ecoles']);

        if (schools.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Aucune école associée à votre compte pour le moment.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final school =
            _selectedSchool ?? (schools.length == 1 ? schools.first : null);

        if (school != null) {
          final id = int.tryParse(school['id']?.toString() ?? '');

          if (id == null) {
            return const Center(
              child: Text('Identifiant de l’école invalide.'),
            );
          }

          return _Conversation(
            key: ValueKey(id),
            api: _api,
            isParent: widget.isParent,
            schoolId: id,
            schoolName:
                dashboardText(school, ['nom'], fallback: 'Établissement'),
            onBack: schools.length > 1
                ? () => setState(() => _selectedSchool = null)
                : null,
          );
        }

        return _SchoolList(
          schools: schools,
          isParent: widget.isParent,
          onSelect: (school) {
            setState(() => _selectedSchool = school);
          },
        );
      },
    );
  }
}

// =====================================================
// LISTE DES ÉTABLISSEMENTS
// =====================================================

class _SchoolList extends StatelessWidget {
  const _SchoolList({
    required this.schools,
    required this.isParent,
    required this.onSelect,
  });

  final List<Map<String, dynamic>> schools;
  final bool isParent;
  final ValueChanged<Map<String, dynamic>> onSelect;

  @override
  Widget build(BuildContext context) {
    final primary = isParent ? AdminStyle.primary : _green;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          color: primary,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Messagerie',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Échangez directement avec la direction.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: schools.length,
            separatorBuilder: (_, __) => const Divider(
              height: 1,
              indent: 82,
            ),
            itemBuilder: (context, index) {
              final school = schools[index];

              final name = dashboardText(
                school,
                ['nom'],
                fallback: 'Établissement',
              );

              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  radius: 27,
                  backgroundColor: primary.withValues(alpha: .12),
                  child: Icon(
                    Icons.school_rounded,
                    color: primary,
                    size: 27,
                  ),
                ),
                title: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: _textDark,
                  ),
                ),
                subtitle: const Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Text(
                    'Direction · Ouvrir la conversation',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 12,
                    ),
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: _muted,
                ),
                onTap: () => onSelect(school),
              );
            },
          ),
        ),
      ],
    );
  }
}

// =====================================================
// CONVERSATION
// =====================================================

class _Conversation extends StatefulWidget {
  const _Conversation({
    super.key,
    required this.api,
    required this.schoolId,
    required this.schoolName,
    required this.isParent,
    this.onBack,
  });

  final MobileApi api;
  final int schoolId;
  final String schoolName;
  final bool isParent;
  final VoidCallback? onBack;

  @override
  State<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<_Conversation> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  late Future<Map<String, dynamic>> _messages = _loadMessages();

  Future<Map<String, dynamic>> _loadMessages() => widget.isParent
      ? widget.api.parentMessages(widget.schoolId)
      : widget.api.schoolMessages(widget.schoolId);

  bool _sending = false;

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();

    _refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) {
        if (!mounted || _sending) return;

        setState(() {
          _messages = _loadMessages();
        });
      },
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _messages = _loadMessages();
    });
  }

  Future<void> _send() async {
    final content = _controller.text.trim();

    if (content.isEmpty || _sending) return;

    setState(() => _sending = true);

    try {
      if (widget.isParent) {
        await widget.api.sendParentMessage(widget.schoolId, content);
      } else {
        await widget.api.sendSchoolMessage(widget.schoolId, content);
      }

      if (!mounted) return;

      _controller.clear();

      setState(() {
        _messages = _loadMessages();
      });
    } catch (error, stackTrace) {
      debugPrint('ERREUR ENVOI MESSAGE PARENT : $error');
      debugPrint('$stackTrace');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Envoi impossible : $error'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));

    if (words.isEmpty || words.first.isEmpty) return 'E';

    if (words.length == 1) {
      return words.first.substring(0, 1).toUpperCase();
    }

    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final primary = widget.isParent ? AdminStyle.primary : _green;
    return Column(
      children: [
        // EN-TÊTE
        Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          color: primary,
          child: Row(
            children: [
              if (widget.onBack != null)
                IconButton(
                  onPressed: widget.onBack,
                  icon: const Icon(
                    Icons.arrow_back,
                    color: Colors.white,
                  ),
                ),
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white,
                child: Text(
                  _initials(widget.schoolName),
                  style: TextStyle(
                    color: primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.schoolName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: Color(0xffA5E6C5),
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Direction',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Actualiser',
                onPressed: _sending ? null : _reload,
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),

        // ZONE DES MESSAGES
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color:
                  widget.isParent ? const Color(0xffF0F2F5) : _chatBackground,
            ),
            child: FutureBuilder<Map<String, dynamic>>(
              future: _messages,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done &&
                    !snapshot.hasData) {
                  return Center(
                    child: CircularProgressIndicator(color: primary),
                  );
                }

                if (snapshot.hasError) {
                  return DashboardError(
                    message: snapshot.error.toString(),
                    retry: _reload,
                  );
                }

                final messages = dashboardRecords(snapshot.data!, ['messages']);

                if (messages.isEmpty) {
                  return Center(
                    child: Container(
                      margin: const EdgeInsets.all(25),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .85),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.waving_hand_rounded,
                            color: primary,
                            size: 35,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Bienvenue dans votre messagerie !',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _textDark,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 7),
                          const Text(
                            'Envoyez votre premier message à la direction de votre établissement.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _muted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 16,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[messages.length - 1 - index];

                    return _MessageBubble(
                      message: message,
                      mine: message['deParent'] == true,
                      isParent: widget.isParent,
                    );
                  },
                );
              },
            ),
          ),
        ),

        // BARRE DE SAISIE
        Container(
          color: const Color(0xffF7F7F7),
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
          child: SafeArea(
            top: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: const Color(0xffE4E7EC),
                      ),
                    ),
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      enabled: !_sending,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 10000,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Écrire un message...',
                        hintStyle: TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                        counterText: '',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  width: 48,
                  child: IconButton(
                    onPressed: _sending ? null : _send,
                    style: IconButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade400,
                      shape: const CircleBorder(),
                    ),
                    icon: _sending
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// =====================================================
// BULLE DE MESSAGE
// =====================================================

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.isParent,
  });

  final Map<String, dynamic> message;
  final bool mine;
  final bool isParent;

  @override
  Widget build(BuildContext context) {
    final content = dashboardText(
      message,
      ['contenu'],
      fallback: '',
    );

    final date = DateTime.tryParse(
      message['envoyeLe']?.toString() ?? '',
    )?.toLocal();

    final time = date == null
        ? ''
        : '${date.hour.toString().padLeft(2, '0')}:'
            '${date.minute.toString().padLeft(2, '0')}';

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .78,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(12, 9, 10, 7),
        decoration: BoxDecoration(
          color: mine
              ? (isParent ? const Color(0xffDDE9F4) : _greenLight)
              : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(15),
            topRight: const Radius.circular(15),
            bottomLeft: Radius.circular(mine ? 15 : 4),
            bottomRight: Radius.circular(mine ? 4 : 15),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .045),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                content,
                style: const TextStyle(
                  color: _textDark,
                  fontSize: 14.5,
                  height: 1.4,
                ),
              ),
            ),
            if (time.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    time,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 10,
                    ),
                  ),
                  if (mine) ...[
                    const SizedBox(width: 4),
                    Icon(
                      message['luParEcole'] == true
                          ? Icons.done_all_rounded
                          : Icons.done_rounded,
                      size: 15,
                      color: message['luParEcole'] == true
                          ? const Color(0xff34B7F1)
                          : _muted,
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
