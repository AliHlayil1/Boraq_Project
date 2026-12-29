import 'dart:convert';

import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A real client whose requests are answered by [answers], keyed by the last
/// part of the path. A value is the JSON to return, or a [Response].
class FakeSupabase {
  FakeSupabase(this.answers, {this.url = 'https://boraq.test'});

  /// Signs in as `user-1` first.
  static Future<FakeSupabase> signedIn(
    Map<String, Object?> answers, {
    String url = 'https://boraq.test',
  }) async {
    final server = FakeSupabase({'token': token, ...answers}, url: url);
    await server.client.auth.signInWithPassword(
      email: 'admin@example.com',
      password: 'secret',
    );
    return server;
  }

  /// What the server answers to a successful sign-in.
  static final token = _createToken();

  static Map<String, Object?> _createToken() {
    String part(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    final expiry =
        DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
        1000;
    return {
      'access_token':
          '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
          '${part({'sub': 'user-1', 'exp': expiry})}.${part('signature')}',
      'token_type': 'bearer',
      'expires_in': 3600,
      'refresh_token': 'refresh',
      'user': {
        'id': 'user-1',
        'email': 'admin@example.com',
        'aud': 'authenticated',
        'app_metadata': <String, Object?>{},
        'user_metadata': <String, Object?>{},
        'created_at': '2026-12-26T10:00:00Z',
      },
    };
  }

  final Map<String, Object?> answers;

  /// Only live updates really connect to it.
  final String url;
  final requests = <Request>[];

  late final client = SupabaseClient(
    url,
    'publishable-key',
    authOptions: const AuthClientOptions(
      autoRefreshToken: false,
      authFlowType: AuthFlowType.implicit,
    ),
    httpClient: MockClient((request) async {
      requests.add(request);
      final answer = answers[request.url.pathSegments.last];
      if (answer is Response) return answer;
      return Response.bytes(
        utf8.encode(jsonEncode(answer)),
        200,
        headers: {
          'content-type': 'application/json; charset=utf-8',
          'content-range': '0-0/3',
        },
        request: request,
      );
    }),
  );

  Request requestTo(String name) =>
      requests.lastWhere((request) => request.url.pathSegments.last == name);

  static Response error(int status, Map<String, Object?> body) => Response(
    jsonEncode(body),
    status,
    headers: {
      'content-type': 'application/json; charset=utf-8',
      'x-supabase-api-version': '2024-01-01',
    },
    request: Request('GET', Uri.parse('https://boraq.test')),
  );
}
