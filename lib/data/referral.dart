import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../safety/legal.dart' show kSiteUrl;
import '../state/app_state.dart';

/// Refer & earn: what each side gets, and the most friends one person is paid for.
/// The cap is also enforced by the token server (REFERRAL_MAX).
const kReferrerCoins = 100;
const kFriendCoins = 50;
const kReferralMax = 50;

/// Someone who joined with my code.
class ReferredFriend {
  final String id, name;
  final int at; // epoch ms
  const ReferredFriend(this.id, this.name, this.at);

  static ReferredFriend? parse(String s) {
    final p = s.split('|');
    return p.length == 3 ? ReferredFriend(p[0], p[1], int.tryParse(p[2]) ?? 0) : null;
  }

  @override
  String toString() => '$id|${name.replaceAll('|', ' ')}|$at';
}

/// Invite codes are worked out from the user id (UMI + 4 letters + a check letter), so
/// nobody has to register one and typing mistakes are caught offline.
/// server/token-server/referrals.js has the same maths; keep the two in step.
class ReferralCode {
  static const _abc = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no I, O, 0, 1

  static String of(String userId) {
    final n = int.tryParse(RegExp(r'^u(\d{6})$').firstMatch(userId)?.group(1) ?? '');
    if (n == null) return '';
    var x = (n * 477211 + 123457) % 1048576;
    final d = <int>[];
    for (var i = 0; i < 4; i++) {
      d.add(x % 32);
      x ~/= 32;
    }
    return 'UMI${d.map((v) => _abc[v]).join()}${_abc[_check(d)]}';
  }

  static int _check(List<int> d) => (d[0] + d[1] * 3 + d[2] * 5 + d[3] * 7 + 11) % 32;

  static String clean(String s) => s.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  static bool isValid(String code) {
    if (code.length != 8 || !code.startsWith('UMI')) return false;
    final d = [for (final c in code.substring(3).split('')) _abc.indexOf(c)];
    return !d.contains(-1) && d[4] == _check(d);
  }
}

class Referral {
  static String get myCode => ReferralCode.of(AppState.I.userId);
  static String get link => '$kSiteUrl/?ref=$myCode';
  static String get message => 'Join me on Umigo! Use my invite code $myCode when you sign up and get $kFriendCoins bonus coins: $link';

  /// The code in the link this web page was opened with (`?ref=UMI...`), or ''.
  static String get codeFromLink {
    if (!kIsWeb) return '';
    final c = ReferralCode.clean(Uri.base.queryParameters['ref'] ?? '');
    return ReferralCode.isValid(c) && c != myCode ? c : '';
  }

  /// Why [code] can't be used at sign-up, or '' when it is fine (or empty).
  static String problem(String code) {
    if (code.isEmpty) return '';
    if (!ReferralCode.isValid(code)) return 'That invite code is not right. Check it or leave it empty.';
    if (code == myCode) return 'You cannot use your own invite code.';
    if (AppState.I.inviteUsed) return 'This phone already used an invite code.';
    return '';
  }

  /// Tells the server whose code I used, then collects friends who joined with mine and
  /// pays me for the new ones. The claim is repeated on every start (the server ignores
  /// repeats), so it still arrives after a spell offline or a server restart.
  /// Returns how many new friends were paid, or null when the server can't be reached.
  static Future<int?> sync({http.Client? client}) async {
    final st = AppState.I;
    final base = st.tokenUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty || !st.loggedIn) return null;
    final c = client ?? http.Client();
    final me = st.userId;
    Future<http.Response> post(String path, Map<String, Object> body) =>
        c.post(Uri.parse('$base$path'), headers: {'content-type': 'application/json'}, body: jsonEncode(body)).timeout(const Duration(seconds: 30));
    try {
      if (st.invitedBy.isNotEmpty) {
        await post('/referral/claim', {'code': st.invitedBy, 'userId': me, 'name': st.firstName});
      }
      final r = await post('/referral/friends', {'userId': me});
      if (r.statusCode != 200 || st.userId != me) return null; // the account was deleted meanwhile
      final list = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['friends'] as List;
      return st.addReferredFriends([for (final f in list) ReferredFriend('${f['id']}', '${f['name']}', (f['at'] as num).toInt())]);
    } catch (_) {
      return null;
    } finally {
      if (client == null) c.close();
    }
  }
}
