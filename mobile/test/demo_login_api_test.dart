import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/core/api/bacatepat_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final role in ['siswa', 'guru']) {
    test('demo $role uses the existing API and stores only its authorized session', () async {
      FlutterSecureStorage.setMockInitialValues({});
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        expect(request.method, 'POST');
        expect(request.url.path, endsWith('/auth/demo/start'));
        expect(jsonDecode(request.body), {'role': role});
        return http.Response(jsonEncode({'data': {
          'token': 'isolated-$role-token',
          'user': {'id': 1, 'role': role, 'demo': {'active': true}},
        }}), 201, headers: {'content-type': 'application/json'});
      });
      final api = BacaTepatApi(client: client);
      expect((await api.startDemo(role))['role'], role);
      expect(calls, 1);
      expect(await BacaTepatApi.storage.read(key: api.storageKey), 'isolated-$role-token');
      client.close();
    });
  }

  test('mismatched demo role cannot persist a token', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final client = MockClient((_) async => http.Response(jsonEncode({'data': {
      'token': 'wrong-role-token',
      'user': {'id': 2, 'role': 'guru', 'demo': {'active': true}},
    }}), 201));
    final api = BacaTepatApi(client: client);
    await expectLater(api.startDemo('siswa'), throwsA(isA<ApiError>()));
    expect(await BacaTepatApi.storage.read(key: api.storageKey), isNull);
    client.close();
  });
}
