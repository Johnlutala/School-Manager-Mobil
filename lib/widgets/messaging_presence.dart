import 'dart:async';

import 'package:flutter/widgets.dart';

import '../api/mobile_api.dart';

class MessagingPresence extends StatefulWidget {
  const MessagingPresence({super.key, required this.child, this.api});

  final Widget child;
  final MobileApi? api;

  @override
  State<MessagingPresence> createState() => _MessagingPresenceState();
}

class _MessagingPresenceState extends State<MessagingPresence>
    with WidgetsBindingObserver {
  late final MobileApi _api = widget.api ?? MobileApi();
  Timer? _timer;
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) _start();
  }

  void _start() {
    if (_timer != null) return;
    _signal();
    _timer = Timer.periodic(const Duration(seconds: 25), (_) => _signal());
  }

  Future<void> _signal() async {
    if (_pending) return;
    _pending = true;
    try {
      await _api.signalMessagingPresence();
    } catch (error) {
      debugPrint('Impossible de signaler la présence : $error');
    } finally {
      _pending = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
