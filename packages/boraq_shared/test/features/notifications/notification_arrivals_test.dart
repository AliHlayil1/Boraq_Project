import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:boraq_shared/features/notifications/data/repositories/supabase_notifications_repository.dart';
import 'package:boraq_test_support/fake_supabase.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers the real client like Supabase Realtime: messages are lists of
/// `[join reference, reference, topic, event, payload]`.
class _RealtimeServer {
  _RealtimeServer._(this._http) {
    _http.listen((request) async {
      final socket = _socket = await WebSocketTransformer.upgrade(request);
      socket.listen((data) => _answer(jsonDecode(data as String) as List));
    });
  }

  static Future<_RealtimeServer> start() async =>
      _RealtimeServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _http;
  final joins = StreamController<List<Object?>>.broadcast();
  final leaves = StreamController<List<Object?>>.broadcast();
  WebSocket? _socket;
  List<Object?>? _joined;

  String get url => 'http://127.0.0.1:${_http.port}';

  void _answer(List<Object?> message) {
    final [joinReference, reference, topic, event, payload] = message;
    var response = <String, Object?>{};
    if (event == 'phx_join') {
      _joined = message;
      final config = (payload! as Map)['config'] as Map;
      response = {
        'postgres_changes': [
          for (final change in config['postgres_changes'] as List)
            {...change as Map, 'id': 1},
        ],
      };
      joins.add(message);
    } else if (event == 'phx_leave') {
      leaves.add(message);
    }
    _socket!.add(
      jsonEncode([
        joinReference,
        reference,
        topic,
        'phx_reply',
        {'status': 'ok', 'response': response},
      ]),
    );
  }

  void sendInsert() => _socket!.add(
    jsonEncode([
      _joined![0],
      null,
      _joined![2],
      'postgres_changes',
      {
        'ids': [1],
        'data': {
          'schema': 'public',
          'table': 'notifications',
          'type': 'INSERT',
          'commit_timestamp': '2026-12-29T10:00:00Z',
          'columns': [
            {'name': 'id', 'type': 'uuid'},
          ],
          'record': {'id': 'n'},
          'errors': null,
        },
      },
    ]),
  );

  Future<void> drop() => _socket!.close();

  Future<void> stop() => _http.close(force: true);
}

void main() {
  late _RealtimeServer server;
  setUp(() async => server = await _RealtimeServer.start());
  tearDown(() => server.stop());

  test('tells of notifications that arrive, also after reconnecting', () async {
    final supabase = await FakeSupabase.signedIn(const {}, url: server.url);
    addTearDown(supabase.client.dispose);
    final arrivals = StreamIterator(
      SupabaseNotificationsRepository(supabase.client).watchArrivals(),
    );

    final joined = server.joins.stream.first;
    // Connecting counts, because some may have arrived before.
    expect(await arrivals.moveNext(), isTrue);
    final payload = (await joined)[4]! as Map;
    final change =
        ((payload['config'] as Map)['postgres_changes'] as List).single as Map;
    expect(change['event'], 'INSERT');
    expect(change['table'], 'notifications');
    expect(change['filter'], 'user_id=eq.user-1');
    // Without the user's own token the access rules would hide every row.
    expect(
      payload['access_token'],
      supabase.client.auth.currentSession!.accessToken,
    );

    server.sendInsert();
    expect(await arrivals.moveNext(), isTrue);

    await server.drop();
    expect(await arrivals.moveNext(), isTrue);
    server.sendInsert();
    expect(await arrivals.moveNext(), isTrue);

    final left = server.leaves.stream.first;
    await arrivals.cancel();
    await left;
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('watches nothing without a signed-in user', () async {
    final supabase = FakeSupabase(const {}, url: server.url);
    expect(
      await SupabaseNotificationsRepository(supabase.client)
          .watchArrivals()
          .isEmpty,
      isTrue,
    );
  });
}
