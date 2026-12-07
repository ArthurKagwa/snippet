import 'dart:io';
import 'dart:typed_data';

/// Bytes fetched for a wordmark, before the app checks the image.
class LogoDownload {
  const LogoDownload({required this.contentType, required this.bytes});

  final String contentType;
  final Uint8List bytes;
}

/// Loads a wordmark. Tests substitute a fake; the app uses [HttpLogoClient].
abstract class LogoClient {
  Future<LogoDownload?> fetch(Uri url);
}

/// HTTPS GET that does not follow redirects, so a storage URL cannot bounce
/// the download onto some other host.
class HttpLogoClient implements LogoClient {
  HttpLogoClient({HttpClient? client}) : _client = client ?? HttpClient();

  final HttpClient _client;

  @override
  Future<LogoDownload?> fetch(Uri url) async {
    try {
      final request = await _client
          .getUrl(url)
          .timeout(const Duration(seconds: 8));
      request.followRedirects = false;
      final response = await request.close().timeout(
        const Duration(seconds: 8),
      );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        return null;
      }
      final type = response.headers.contentType?.mimeType ?? '';
      final builder = BytesBuilder(copy: false);
      var total = 0;
      await for (final chunk in response) {
        total += chunk.length;
        if (total > 512 * 1024) return null;
        builder.add(chunk);
      }
      return LogoDownload(contentType: type, bytes: builder.takeBytes());
    } catch (_) {
      return null;
    }
  }
}
