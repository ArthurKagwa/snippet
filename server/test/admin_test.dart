import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:snippet_rc_admin/admin.dart';
import 'package:snippet_rc_admin/auth.dart';
import 'package:snippet_rc_admin/remote_config_api.dart';
import 'package:test/test.dart';

void main() {
  late _Api api;
  late AdminServer server;

  setUp(() {
    api = _Api({
      'parameters': {
        'announcement': {
          'defaultValue': {'value': 'old'},
          'valueType': 'STRING',
          'description': 'Short message for users; empty means none.',
        },
        'min_android_build': {
          'defaultValue': {'value': '14'},
          'valueType': 'STRING',
        },
        'verse_calendar': {
          'defaultValue': {'value': '{}'},
          'valueType': 'JSON',
        },
        'card_styles': {
          'defaultValue': {'value': '{"order":["vigil"]}'},
          'conditionalValues': {
            'marker_text_android': {'value': '{"order":["vigil"]}'},
          },
          'valueType': 'JSON',
        },
      },
    });
    server = AdminServer(
      api: api,
      verifier: _Verifier(),
      audience: 'https://svc.example',
    );
  });

  test('a missing or bad token is rejected and nothing is fetched', () async {
    final open = await server.call(_request('POST', body: {'parameters': {}}));
    expect(open.statusCode, 401);
    expect(api.fetches, 0);

    final bad = await server.call(
      _request(
        'POST',
        token: 'nope',
        body: {
          'parameters': {'announcement': 'Hi'},
        },
      ),
    );
    expect(bad.statusCode, 401);
    expect(api.publishes, 0);
  });

  test('dry-run returns the backup and diff and does not publish', () async {
    final response = await server.call(
      _request(
        'POST',
        token: 'good',
        body: {
          'dryRun': true,
          'parameters': {
            'announcement': 'Peace to you this Christmas.',
            'verse_calendar': {'2026-12-25': 'LUK 2:10-11'},
          },
        },
      ),
    );
    expect(response.statusCode, 200);
    final json = jsonDecode(await response.readAsString()) as Map;
    expect(json['dryRun'], isTrue);
    expect(json['etag'], '"1"');
    expect(json['backup'], api.original);
    expect(
      (json['diff'] as Map).keys,
      containsAll(['announcement', 'verse_calendar']),
    );
    expect(api.publishes, 0);
    expect((api.template['parameters'] as Map)['min_android_build'], {
      'defaultValue': {'value': '14'},
      'valueType': 'STRING',
    });
  });

  test('a frozen key and a bad reference are rejected', () async {
    final frozen = await server.call(
      _request(
        'POST',
        token: 'good',
        body: {
          'parameters': {'min_android_build': '99'},
        },
      ),
    );
    expect(frozen.statusCode, 400);
    expect(api.publishes, 0);

    final bad = await server.call(
      _request(
        'POST',
        token: 'good',
        body: {
          'parameters': {
            'verse_calendar': {'2026-12-25': 'John 1:14'},
          },
        },
      ),
    );
    expect(bad.statusCode, 400);
    expect(api.publishes, 0);
  });

  test('publish sends If-Match and a stale ifMatch is a 412', () async {
    final stale = await server.call(
      _request(
        'POST',
        token: 'good',
        body: {
          'ifMatch': '"other"',
          'parameters': {'announcement': 'Hello'},
        },
      ),
    );
    expect(stale.statusCode, 412);
    expect(api.publishes, 0);

    final response = await server.call(
      _request(
        'POST',
        token: 'good',
        body: {
          'dryRun': false,
          'parameters': {'announcement': 'Hello there'},
        },
      ),
    );
    expect(response.statusCode, 200);
    final json = jsonDecode(await response.readAsString()) as Map;
    expect(json['publishedEtag'], '"2"');
    expect(api.lastMatch, '"1"');
    expect(api.publishes, 1);
    final stored = (api.template['parameters'] as Map)['announcement'] as Map;
    expect((stored['defaultValue'] as Map)['value'], 'Hello there');
    final minimum =
        (api.template['parameters'] as Map)['min_android_build'] as Map;
    expect((minimum['defaultValue'] as Map)['value'], '14');
  });

  test('a weak theme and an off-host logo are rejected', () async {
    final theme = await server.call(
      _request(
        'POST',
        token: 'good',
        body: {
          'parameters': {
            'app_theme': {
              'primary': '#FFFFFF',
              'accent': '#FFFFFF',
              'background': '#FFFFFF',
              'surface': '#FFFFFF',
            },
          },
        },
      ),
    );
    expect(theme.statusCode, 400);

    final logo = await server.call(
      _request(
        'POST',
        token: 'good',
        body: {
          'parameters': {
            'app_logo': {'url': 'https://example.com/logo.png'},
          },
        },
      ),
    );
    expect(logo.statusCode, 400);
    expect(api.publishes, 0);
  });
}

Request _request(String method, {String? token, Object? body}) {
  return Request(
    method,
    Uri.parse('https://svc.example/v1/remote-config'),
    headers: {
      if (token != null) 'authorization': 'Bearer $token',
      'content-type': 'application/json',
    },
    body: body == null ? null : jsonEncode(body),
  );
}

class _Verifier implements IdTokenVerifier {
  @override
  Future<Caller?> verify(String token, {required String audience}) async {
    if (token == 'good' && audience == 'https://svc.example') {
      return const Caller('sub', 'arthur@example.com');
    }
    return null;
  }
}

class _Api implements RemoteConfigApi {
  _Api(this.template) : original = jsonDecode(jsonEncode(template));

  Map<String, Object?> template;
  final Map original;
  String etag = '"1"';
  int fetches = 0;
  int publishes = 0;
  String? lastMatch;

  @override
  Future<RcSnapshot> fetch() async {
    fetches++;
    return RcSnapshot(
      etag: etag,
      template: jsonDecode(jsonEncode(template)) as Map<String, Object?>,
    );
  }

  @override
  Future<String> publish({
    required String ifMatch,
    required Map<String, Object?> template,
  }) async {
    if (ifMatch != etag) throw RcConflict(etag);
    publishes++;
    lastMatch = ifMatch;
    this.template = template;
    etag = '"2"';
    return etag;
  }
}
