import 'dart:io';

import 'package:shelf/shelf_io.dart';

import 'package:snippet_rc_admin/admin.dart';
import 'package:snippet_rc_admin/auth.dart';
import 'package:snippet_rc_admin/remote_config_api.dart';

/// Listens on $PORT. Cloud Run supplies the port and the runtime service
/// account. RC_AUDIENCE is this service's URL. RC_PROJECT_ID is the Firebase
/// project; GOOGLE_CLOUD_PROJECT is used when it is unset.
Future<void> main() async {
  final audience = Platform.environment['RC_AUDIENCE'] ?? '';
  final project =
      Platform.environment['RC_PROJECT_ID'] ??
      Platform.environment['GOOGLE_CLOUD_PROJECT'] ??
      '';
  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  final handler = AdminServer(
    api: FirebaseRemoteConfigApi(projectId: project),
    verifier: GoogleIdTokenVerifier(),
    audience: audience,
  );
  final server = await serve(handler.call, InternetAddress.anyIPv4, port);
  stdout.writeln('snippet-rc-admin listening on ${server.port}');
}
