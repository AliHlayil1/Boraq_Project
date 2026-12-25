import 'dart:convert';

import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A real client whose requests are answered by [answers], keyed by the last
/// part of the path. A value is the JSON to return, or a [Response].
class FakeSupabase {
  FakeSupabase(this.answers);

  final Map<String, Object?> answers;
  final requests = <Request>[];

  late final client = SupabaseClient(
    'https://boraq.test',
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
