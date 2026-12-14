import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:to_do_app/api/mobile_api.dart';
import 'package:to_do_app/widgets/messaging_presence.dart';

class _PresenceApi extends MobileApi {
  int calls = 0;

  @override
  Future<Map<String, dynamic>> signalMessagingPresence() async {
    calls++;
    return {};
  }
}

void main() {
  testWidgets('signale seulement une application au premier plan',
      (tester) async {
    final api = _PresenceApi();
    await tester.pumpWidget(
      MaterialApp(home: MessagingPresence(api: api, child: const SizedBox())),
    );
    await tester.pump();
    expect(api.calls, 1);
    await tester.pump(const Duration(seconds: 25));
    expect(api.calls, 2);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 50));
    expect(api.calls, 2);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(api.calls, 3);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30));
    expect(api.calls, 3);
  });
}
