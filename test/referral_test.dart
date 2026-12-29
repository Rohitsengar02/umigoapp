import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umigo/data/referral.dart';
import 'package:umigo/screens/refer_screen.dart';
import 'package:umigo/state/app_state.dart';

final st = AppState.I;

Future<void> _fresh() async {
  SharedPreferences.setMockInitialValues({'uid': 'u123456'});
  await st.wipeLocalAccount();
  SharedPreferences.setMockInitialValues({'uid': 'u123456'});
  st
    ..inviteUsed = false
    ..userId = 'u123456'
    ..tokenUrl = ''
    ..loggedIn = true
    ..name = 'Rohit S'
    ..coins = 0;
}

void main() {
  test('codes match the server and catch typing mistakes', () {
    expect(ReferralCode.of('u123456'), 'UMIB2RP4'); // same value in server/token-server/referrals.test.js
    expect(ReferralCode.isValid('UMIB2RP4'), isTrue);
    expect(ReferralCode.isValid('UMIB2RP5'), isFalse);
    expect(ReferralCode.isValid('UMIC2RP4'), isFalse);
    expect(ReferralCode.isValid(''), isFalse);
    expect(ReferralCode.clean(' umi-b2rp4 '), 'UMIB2RP4');
  });

  test('an invite code works once per phone, never your own', () async {
    await _fresh();
    final friend = ReferralCode.of('u200002');
    expect(Referral.problem('UMIB2RP4'), isNotEmpty);
    expect(Referral.problem(friend), isEmpty);
    st.useInvite(friend);
    st.useInvite(friend);
    expect(st.coins, kFriendCoins);
    await st.wipeLocalAccount();
    expect(st.invitedBy, isEmpty);
    expect(Referral.problem(friend), isNotEmpty);
  });

  test('sync sends my claim and pays once per friend', () async {
    await _fresh();
    st
      ..tokenUrl = 'http://x'
      ..useInvite(ReferralCode.of('u200002'))
      ..coins = 0;
    final calls = <String>[];
    final c = MockClient((r) async {
      calls.add('${r.url.path} ${r.body}');
      return http.Response(
        jsonEncode({
          'friends': [
            {'id': 'u300003', 'name': 'Neha', 'at': 1},
          ],
        }),
        200,
      );
    });
    expect(await Referral.sync(client: c), 1);
    expect(await Referral.sync(client: c), 0);
    expect(st.coins, kReferrerCoins);
    expect(calls.first, contains('/referral/claim'));
    expect(calls.first, contains(ReferralCode.of('u200002')));
    expect(await Referral.sync(client: MockClient((_) async => http.Response('', 404))), isNull);
    st.addReferredFriends([for (var i = 0; i < 80; i++) ReferredFriend('f$i', 'x', 1)]);
    expect(st.coins, kReferralMax * kReferrerCoins);
  });

  testWidgets('the profile button opens the refer screen', (t) async {
    await _fresh();
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: ReferCard(onTap: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const ReferScreen()))),
          ),
        ),
      ),
    );
    await t.pump(const Duration(seconds: 2));
    await t.tap(find.text('Refer your friend'));
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    expect(find.byType(ReferScreen), findsOneWidget);
    expect(find.text('UMIB2RP4'), findsOneWidget);
    await t.tap(find.text('Copy'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Copied'), findsOneWidget);
    st.addReferredFriends([const ReferredFriend('u300003', 'Neha', 1798000000000)]);
    await t.pump();
    await t.drag(find.byType(ListView), const Offset(0, -900));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Neha'), findsOneWidget);
    expect(find.text('100 earned', skipOffstage: false), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
