import 'dart:convert';
import 'dart:io';

/// A Google account that presented a valid ID token.
class Caller {
  const Caller(this.subject, [this.email]);

  final String subject;
  final String? email;
}

abstract class IdTokenVerifier {
  Future<Caller?> verify(String token, {required String audience});
}

/// Checks a Google ID token with Google's tokeninfo endpoint.
class GoogleIdTokenVerifier implements IdTokenVerifier {
  GoogleIdTokenVerifier({HttpClient? client})
    : _client = client ?? HttpClient();

  final HttpClient _client;

  @override
  Future<Caller?> verify(String token, {required String audience}) async {
    if (token.isEmpty || audience.isEmpty) return null;
    try {
      final request = await _client
          .getUrl(
            Uri.https('oauth2.googleapis.com', '/tokeninfo', {
              'id_token': token,
            }),
          )
          .timeout(const Duration(seconds: 8));
      final response = await request.close().timeout(
        const Duration(seconds: 8),
      );
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != HttpStatus.ok) return null;
      final json = jsonDecode(body);
      if (json is! Map) return null;
      if (json['aud'] != audience) return null;
      final issuer = json['iss'];
      if (issuer != 'accounts.google.com' &&
          issuer != 'https://accounts.google.com') {
        return null;
      }
      final verified = json['email_verified'];
      if (verified != true && verified != 'true') return null;
      final expiry = int.tryParse('${json['exp']}');
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      if (expiry == null || expiry <= now) return null;
      final subject = json['sub'];
      if (subject is! String || subject.isEmpty) return null;
      final email = json['email'];
      return Caller(subject, email is String ? email : null);
    } catch (_) {
      return null;
    }
  }
}

/// Bearer token from `Authorization`, or null.
String? bearerToken(String? header) {
  if (header == null) return null;
  final parts = header.trim().split(' ');
  if (parts.length != 2 || parts[0].toLowerCase() != 'bearer') return null;
  final token = parts[1].trim();
  return token.isEmpty ? null : token;
}
