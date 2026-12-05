import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coastwatch/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const base = 'https://api.example.test';
  const sessionKey = 'session:$base';
  const vault = FlutterSecureStorage();
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'base': base});
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  Future<void> save() => vault.write(
    key: sessionKey,
    value: jsonEncode({
      'token': 'opaque-token',
      'email': 'stale@example.test',
      'role': 'ADMIN',
    }),
  );
  CoastStore store(FutureOr<http.Response> Function(http.Request) handler) =>
      CoastStore(prefs, client: MockClient((r) async => await handler(r)));
  http.Response data(http.Request r) => http.Response(
    r.url.path.endsWith('/news') ? '{"articles":[],"state":"READY"}' : '[]',
    200,
  );

  test('no stored token never authenticates or contacts server', () async {
    final d = store((_) => throw StateError('unexpected request'));
    await d.init();
    expect(d.signed, false);
    d.dispose();
  });
  test('credentials cannot silently create a demo session', () async {
    await prefs.remove('base');
    final d = store((_) => throw StateError('unexpected request'))..base = '';
    await d.init();
    for (final register in [true, false]) {
      await expectLater(
        d.enter('new@example.test', 'password123', register: register),
        throwsStateError,
      );
      expect(d.signed, isFalse);
      expect(d.email, isEmpty);
    }
    d.enterDemo();
    expect(d.email, 'fisher@demo.invalid');
    d.dispose();
  });

  test('saved role is ignored until server validates token', () async {
    await save();
    final response = Completer<http.Response>();
    final d = store((r) {
      if (r.url.path.endsWith('/session')) {
        expect(r.headers['Authorization'], 'Bearer opaque-token');
        return response.future;
      }
      return data(r);
    });
    final ready = d.init();
    await Future<void>.delayed(Duration.zero);
    expect(d.signed, false);
    response.complete(
      http.Response('{"email":"fisher@example.test","role":"COMMUNITY"}', 200),
    );
    await ready;
    expect(d.signed, true);
    expect(d.admin, false);
    expect(d.email, 'fisher@example.test');
    await Future<void>.delayed(Duration.zero);
    d.dispose();
  });
  test('expired or revoked token is removed', () async {
    await save();
    final d = store((_) => http.Response('', 401));
    await d.init();
    expect(d.signed, false);
    expect(await vault.read(key: sessionKey), isNull);
    d.dispose();
  });
  test(
    'network failure preserves credentials but never authenticates',
    () async {
      await save();
      final d = store((_) => throw http.ClientException('offline'));
      await expectLater(d.init(), throwsA(isA<http.ClientException>()));
      expect(d.signed, false);
      expect(d.token, isEmpty);
      expect(await vault.read(key: sessionKey), isNotNull);
      d.dispose();
    },
  );
  test('corrupt saved session is removed safely', () async {
    await vault.write(key: sessionKey, value: 'not json');
    final d = store((_) => throw StateError('unexpected request'));
    await d.init();
    expect(d.signed, false);
    expect(await vault.read(key: sessionKey), isNull);
    d.dispose();
  });
  test('login persists token and logout clears it even when offline', () async {
    final d = store((r) {
      if (r.url.path.endsWith('/login')) {
        return http.Response(
          '{"token":"new-token","email":"fisher@example.test","role":"COMMUNITY"}',
          200,
        );
      }
      if (r.url.path.endsWith('/logout')) {
        expect(r.headers['Authorization'], 'Bearer new-token');
        throw http.ClientException('offline');
      }
      return data(r);
    });
    await d.init();
    await d.enter('fisher@example.test', 'password');
    expect(d.signed, true);
    expect(
      jsonDecode((await vault.read(key: sessionKey))!)['token'],
      'new-token',
    );
    await d.leave();
    expect(d.signed, false);
    expect(await vault.read(key: sessionKey), isNull);
    expect(d.mine, isEmpty);
    d.dispose();
  });
  test('401 on an authenticated request clears session immediately', () async {
    await save();
    final d = store((r) {
      if (r.url.path.endsWith('/session')) {
        return http.Response(
          '{"email":"fisher@example.test","role":"COMMUNITY"}',
          200,
        );
      }
      if (r.url.path.endsWith('/reports') && r.method == 'POST')
        return http.Response('', 401);
      return data(r);
    });
    await d.init();
    await expectLater(d.api('POST', '/reports', {}), throwsA(isA<ApiError>()));
    expect(d.signed, false);
    expect(await vault.read(key: sessionKey), isNull);
    d.dispose();
  });
}
