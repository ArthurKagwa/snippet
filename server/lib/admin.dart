import 'dart:convert';
import 'dart:io';

import 'package:rc_contract/rc_contract.dart';
import 'package:shelf/shelf.dart';

import 'auth.dart';
import 'remote_config_api.dart';

class AdminServer {
  AdminServer({
    required this.api,
    required this.verifier,
    required this.audience,
  });

  final RemoteConfigApi api;
  final IdTokenVerifier verifier;
  final String audience;

  Future<Response> call(Request request) async {
    final path = request.requestedUri.path;
    if (request.method == 'GET' && path == '/healthz') {
      return _json(200, {'ok': true, 'configured': audience.isNotEmpty});
    }
    if (audience.isEmpty) {
      return _json(503, {'error': 'RC_AUDIENCE is not set'});
    }
    final token = bearerToken(request.headers['authorization']);
    if (token == null)
      return _json(401, {'error': 'sign in with a Google ID token'});
    final caller = await verifier.verify(token, audience: audience);
    if (caller == null) return _json(401, {'error': 'ID token was rejected'});

    if (request.method == 'GET' && path == '/v1/remote-config') {
      final snapshot = await api.fetch();
      return _json(200, {'etag': snapshot.etag, 'backup': snapshot.template});
    }
    if (request.method == 'POST' && path == '/v1/remote-config') {
      return _update(request, caller);
    }
    return _json(404, {'error': 'not found'});
  }

  Future<Response> _update(Request request, Caller caller) async {
    final Object? body;
    try {
      body = jsonDecode(await request.readAsString());
    } on FormatException {
      return _json(400, {'error': 'body must be JSON'});
    }
    if (body is! Map) return _json(400, {'error': 'body must be an object'});
    final parameters = body['parameters'];
    if (parameters is! Map) {
      return _json(400, {'error': 'parameters must be an object'});
    }
    final dryRun = body['dryRun'] == true;
    final ifMatch = body['ifMatch'];
    if (ifMatch != null && ifMatch is! String) {
      return _json(400, {'error': 'ifMatch must be a string'});
    }

    final RcSnapshot snapshot;
    try {
      snapshot = await api.fetch();
    } catch (e) {
      return _json(502, {'error': 'could not read Remote Config'});
    }
    if (ifMatch is String && ifMatch != snapshot.etag) {
      return _json(412, {
        'error': 'etag does not match',
        'etag': snapshot.etag,
      });
    }
    final PatchResult patched;
    try {
      patched = patchTemplate(
        snapshot.template,
        Map<String, Object?>.from(parameters),
      );
    } on Object {
      return _json(400, {'error': 'parameters could not be applied'});
    }
    if (patched is PatchRejected) {
      return _json(400, {'errors': patched.errors, 'etag': snapshot.etag});
    }
    final ready = patched as PatchReady;
    final result = <String, Object?>{
      'dryRun': dryRun || ready.unchanged,
      'unchanged': ready.unchanged,
      'etag': snapshot.etag,
      'diff': ready.diff,
      'backup': snapshot.template,
      'caller': caller.email ?? caller.subject,
    };
    if (dryRun || ready.unchanged) return _json(200, result);

    stdout.writeln(
      jsonEncode({
        'severity': 'NOTICE',
        'message': 'remote config backup',
        'etag': snapshot.etag,
        'template': snapshot.template,
      }),
    );
    try {
      final published = await api.publish(
        ifMatch: snapshot.etag,
        template: ready.template,
      );
      result['publishedEtag'] = published;
      result['dryRun'] = false;
      return _json(200, result);
    } on RcConflict catch (e) {
      return _json(412, {
        'error': 'etag does not match',
        'etag': e.etag ?? snapshot.etag,
        'backup': snapshot.template,
      });
    } catch (e) {
      return _json(502, {
        'error': 'publish failed',
        'etag': snapshot.etag,
        'backup': snapshot.template,
      });
    }
  }
}

Response _json(int status, Object body) => Response(
  status,
  body: jsonEncode(body),
  headers: {'content-type': 'application/json'},
);
