import 'dart:convert';

import 'package:http/http.dart' as http;

import '../state/app_state.dart';

/// Reports and account deletion go to the Umigo server (server/token-server),
/// which keeps a review queue for moderators. Calls never throw: a report is
/// also kept on the phone until it is sent.
class SafetyApi {
  static String get _base => AppState.I.tokenUrl.trim().replaceAll(RegExp(r'/+$'), '');

  /// [kind]: live, user, reel, post, chat, message.
  static Future<bool> report({required String kind, required String targetId, String targetName = '', required String reason, String text = ''}) async {
    if (_base.isEmpty) return false;
    try {
      final r = await http
          .post(
            Uri.parse('$_base/report'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({
              'kind': kind,
              'targetId': targetId,
              'targetName': targetName,
              'reason': reason,
              'text': text.length > 500 ? text.substring(0, 500) : text,
              'reporterId': AppState.I.userId,
            }),
          )
          .timeout(const Duration(seconds: 20));
      return r.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// Asks the server to delete everything it holds for this user (bans, reports
  /// they filed, live thumbnails). Returns false when the server could not be reached.
  static Future<bool> deleteAccount() async {
    if (_base.isEmpty) return false;
    try {
      final r = await http
          .post(Uri.parse('$_base/account/delete'), headers: {'content-type': 'application/json'}, body: jsonEncode({'userId': AppState.I.userId}))
          .timeout(const Duration(seconds: 30));
      return r.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}
