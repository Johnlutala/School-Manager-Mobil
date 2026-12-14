import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_app/api/authentification.dart';
import 'package:to_do_app/api/mobile_api.dart';
import 'package:to_do_app/main.dart';
import 'package:to_do_app/models/user.dart';
import 'package:to_do_app/routes/app_routes.dart';
import 'package:to_do_app/service/session_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'TOKEN': 'expired',
      'REFRESH_TOKEN': 'refresh',
      'USER': 'saved-user',
      'unrelated': 'keep',
    });
  });

  test('restores the saved dashboard after restarting until logout', () async {
    const user = AppUser(
      id: '1',
      username: 'parent',
      firstname: '',
      lastname: '',
      roles: ['ROLE_PARENT'],
      espace: 'parent',
    );
    const session = SessionService();
    await session.saveSession('expired', user);
    await session.saveRefreshToken('refresh');
    expect(await sessionInitialRoute(), AppRoutes.dashboardParent);

    await session.clear();
    expect(await sessionInitialRoute(), AppRoutes.login);
  });

  test('does not restore an incomplete session', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('REFRESH_TOKEN');
    expect(await sessionInitialRoute(), AppRoutes.login);
  });

  test('debug startup revokes a saved session before opening login', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return http.Response('', 204);
    });
    addTearDown(client.close);

    expect(
      await sessionInitialRoute(
        resetDebugSession: true,
        authenticationApi: AuthenticationApi(client: client),
      ),
      AppRoutes.login,
    );
    expect(requests, hasLength(1));
    expect(requests.single.url.path, '/api/v1/auth/logout-device');
    expect(jsonDecode(requests.single.body), {'refreshToken': 'refresh'});
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('TOKEN'), isNull);
    expect(prefs.getString('REFRESH_TOKEN'), isNull);
  });

  test('renews at the login API route and retries the original POST', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path == '/api/v1/auth/refresh') {
        expect(jsonDecode(request.body), {'refreshToken': 'refresh'});
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'accessToken': 'renewed'},
          }),
          200,
        );
      }
      if (request.headers['authorization'] == 'Bearer expired') {
        return http.Response('{"code":"1"}', 401);
      }
      return http.Response('{"code":"0","data":{"ok":true}}', 200);
    });
    addTearDown(client.close);
    final result = await MobileApi(client: client).post(
      '/test',
      body: {'value': 42},
    );
    expect(result['ok'], isTrue);
    expect(requests.map((r) => r.url.path), [
      '/api/test',
      '/api/v1/auth/refresh',
      '/api/test',
    ]);
    expect(jsonDecode(requests.last.body), {'value': 42});
    expect(requests.last.headers['authorization'], 'Bearer renewed');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('TOKEN'), 'renewed');
    expect(prefs.getString('REFRESH_TOKEN'), 'refresh');
    expect(prefs.getString('USER'), 'saved-user');
  });

  test('only refreshes once for simultaneous requests', () async {
    final refreshStarted = Completer<void>();
    final releaseRefresh = Completer<void>();
    var refreshCount = 0;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/auth/refresh') {
        refreshCount++;
        if (!refreshStarted.isCompleted) refreshStarted.complete();
        await releaseRefresh.future;
        return http.Response(
          '{"code":"0","data":{"tokens":{"accessToken":"new","refreshToken":"rotated"}}}',
          200,
        );
      }
      if (request.headers['authorization'] == 'Bearer expired') {
        return http.Response('{"code":"1"}', 401);
      }
      return http.Response('{"code":"0","data":{"ok":true}}', 200);
    });
    addTearDown(client.close);
    final first = MobileApi(client: client).get('/one');
    final second = MobileApi(client: client).get('/two');
    await refreshStarted.future;
    releaseRefresh.complete();
    final results = await Future.wait([first, second]);
    expect(results.every((result) => result['ok'] == true), isTrue);
    expect(refreshCount, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('TOKEN'), 'new');
    expect(prefs.getString('REFRESH_TOKEN'), 'rotated');
  });

  test('recovers when the access token is missing but refresh token exists',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('TOKEN');
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/auth/refresh') {
        return http.Response('{"data":{"accessToken":"new"}}', 200);
      }
      expect(request.headers['authorization'], 'Bearer new');
      return http.Response('{"data":{"ok":true}}', 200);
    });
    addTearDown(client.close);
    expect((await MobileApi(client: client).get('/test'))['ok'], isTrue);
  });

  test('preserves session when renewal fails temporarily', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/auth/refresh') {
        return http.Response('{"message":"indisponible"}', 503);
      }
      return http.Response('{"code":"1"}', 401);
    });
    addTearDown(client.close);
    await expectLater(
      MobileApi(client: client).get('/test'),
      throwsA(isA<MobileApiException>().having(
        (error) => error.message,
        'message',
        contains('503'),
      )),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('TOKEN'), 'expired');
    expect(prefs.getString('REFRESH_TOKEN'), 'refresh');
    expect(prefs.getString('unrelated'), 'keep');
  });

  test('requests login when the refresh token has expired', () async {
    final client = MockClient((request) async =>
        http.Response('{"code":"1","message":"Expiré"}', 401));
    addTearDown(client.close);
    await expectLater(
      MobileApi(client: client).get('/test'),
      throwsA(isA<MobileApiException>().having(
        (error) => error.message,
        'message',
        contains('reconnecter'),
      )),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('unrelated'), 'keep');
  });

  test('does not restore a session after logout during renewal', () async {
    final refreshStarted = Completer<void>();
    final releaseRefresh = Completer<void>();
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/auth/refresh') {
        refreshStarted.complete();
        await releaseRefresh.future;
        return http.Response('{"data":{"accessToken":"new"}}', 200);
      }
      return http.Response('{"code":"1"}', 401);
    });
    addTearDown(client.close);
    final result = MobileApi(client: client).get('/test');
    final expectation = expectLater(result, throwsA(isA<MobileApiException>()));
    await refreshStarted.future;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    releaseRefresh.complete();
    await expectation;
    expect(prefs.getString('TOKEN'), isNull);
  });

  test('revokes the refresh token before clearing the session', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/auth/logout-device');
      expect(jsonDecode(request.body), {'refreshToken': 'refresh'});
      return http.Response('{"code":"0"}', 200);
    });
    addTearDown(client.close);
    await AuthenticationApi(client: client).logout();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('TOKEN'), isNull);
    expect(prefs.getString('REFRESH_TOKEN'), isNull);
  });

  test('keeps the session when server logout fails', () async {
    final client = MockClient((request) async => http.Response('{}', 503));
    addTearDown(client.close);
    await expectLater(
      AuthenticationApi(client: client).logout(),
      throwsA(isA<AuthenticationException>()),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('TOKEN'), 'expired');
    expect(prefs.getString('REFRESH_TOKEN'), 'refresh');
  });
}
