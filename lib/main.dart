import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'api/authentification.dart';
import 'routes/app_routes.dart';
import 'service/session_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SessionStartup());
}

Future<String> sessionInitialRoute({
  SessionService sessionService = const SessionService(),
  AuthenticationApi? authenticationApi,
  bool resetDebugSession = false,
}) async {
  final refreshToken = await sessionService.refreshToken();
  if (resetDebugSession && refreshToken != null && refreshToken.isNotEmpty) {
    await (authenticationApi ??
            AuthenticationApi(sessionService: sessionService))
        .logout();
    return AppRoutes.login;
  }
  final user = await sessionService.currentUser();
  if (refreshToken != null && refreshToken.isNotEmpty && user != null) {
    return AppRoutes.dashboardFor(user);
  }
  return AppRoutes.login;
}

class SessionStartup extends StatefulWidget {
  const SessionStartup({
    super.key,
    this.resetDebugSession = kDebugMode,
    this.authenticationApi,
  });

  final bool resetDebugSession;
  final AuthenticationApi? authenticationApi;

  @override
  State<SessionStartup> createState() => _SessionStartupState();
}

class _SessionStartupState extends State<SessionStartup> {
  late Future<String> _initialRoute;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _initialRoute = sessionInitialRoute(
      resetDebugSession: widget.resetDebugSession,
      authenticationApi: widget.authenticationApi,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _initialRoute,
      builder: (context, snapshot) {
        if (snapshot.hasData) return MyApp(initialRoute: snapshot.data!);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: Center(
              child: snapshot.hasError
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Impossible de déconnecter la session précédente.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.error.toString(),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: () => setState(_load),
                            child: const Text('Réessayer'),
                          ),
                        ],
                      ),
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        );
      },
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.initialRoute = AppRoutes.login});
  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      initialRoute: initialRoute,
      getPages: AppRoutes.pages(),
    );
  }
}
