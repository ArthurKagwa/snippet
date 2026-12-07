import 'dart:convert';
import 'dart:io';

/// The live template and the etag that must be sent back with If-Match.
class RcSnapshot {
  const RcSnapshot({required this.etag, required this.template});

  final String etag;
  final Map<String, Object?> template;
}

class RcConflict implements Exception {
  const RcConflict(this.etag);

  final String? etag;
}

abstract class RemoteConfigApi {
  Future<RcSnapshot> fetch();

  /// Publishes [template]. Returns the new etag.
  Future<String> publish({
    required String ifMatch,
    required Map<String, Object?> template,
  });
}

abstract class AccessTokenSource {
  Future<String> token();
}

/// The Cloud Run metadata server. The runtime service account is the only
/// identity that should hold Remote Config admin.
class MetadataAccessToken implements AccessTokenSource {
  MetadataAccessToken({HttpClient? client}) : _client = client ?? HttpClient();

  final HttpClient _client;

  @override
  Future<String> token() async {
    final request = await _client.getUrl(
      Uri.parse(
        'http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/token',
      ),
    );
    request.headers.set('Metadata-Flavor', 'Google');
    final response = await request.close().timeout(const Duration(seconds: 5));
    final body = jsonDecode(await response.transform(utf8.decoder).join());
    if (body is! Map || body['access_token'] is! String) {
      throw StateError('metadata server did not return an access token');
    }
    return body['access_token'] as String;
  }
}

class FirebaseRemoteConfigApi implements RemoteConfigApi {
  FirebaseRemoteConfigApi({
    required this.projectId,
    AccessTokenSource? tokens,
    HttpClient? client,
  }) : _tokens = tokens ?? MetadataAccessToken(),
       _client = client ?? HttpClient();

  final String projectId;
  final AccessTokenSource _tokens;
  final HttpClient _client;

  Uri get _uri => Uri.parse(
    'https://firebaseremoteconfig.googleapis.com/v1/projects/$projectId/remoteConfig',
  );

  @override
  Future<RcSnapshot> fetch() async {
    final response = await _send('GET');
    final template = jsonDecode(await response.transform(utf8.decoder).join());
    if (response.statusCode != HttpStatus.ok || template is! Map) {
      throw StateError('Remote Config fetch failed (${response.statusCode})');
    }
    final etag = _etag(response);
    if (etag == null || etag.isEmpty) {
      throw StateError('Remote Config fetch returned no etag');
    }
    return RcSnapshot(
      etag: etag,
      template: Map<String, Object?>.from(template),
    );
  }

  @override
  Future<String> publish({
    required String ifMatch,
    required Map<String, Object?> template,
  }) async {
    final response = await _send(
      'PUT',
      ifMatch: ifMatch,
      body: jsonEncode(template),
    );
    final text = await response.transform(utf8.decoder).join();
    if (response.statusCode == HttpStatus.preconditionFailed) {
      throw RcConflict(_etag(response));
    }
    if (response.statusCode != HttpStatus.ok) {
      throw StateError('Remote Config publish failed (${response.statusCode})');
    }
    final etag = _etag(response);
    if (etag == null || etag.isEmpty) {
      throw StateError('Remote Config publish returned no etag: $text');
    }
    return etag;
  }

  Future<HttpClientResponse> _send(
    String method, {
    String? ifMatch,
    String? body,
  }) async {
    final request = await _client.openUrl(method, _uri);
    request.headers.set(
      HttpHeaders.authorizationHeader,
      'Bearer ${await _tokens.token()}',
    );
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (ifMatch != null) request.headers.set('If-Match', ifMatch);
    if (body != null) {
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      request.add(utf8.encode(body));
    }
    return request.close().timeout(const Duration(seconds: 20));
  }

  String? _etag(HttpClientResponse response) =>
      response.headers.value('etag') ?? response.headers.value('ETag');
}
