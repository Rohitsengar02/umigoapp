import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umigo/data/social_data.dart';
import 'package:umigo/screens/connect_screen.dart';
import 'package:umigo/state/app_state.dart';

void main() {
  testWidgets('Nice to meet you: follow and favourite the stranger', (t) async {
    SharedPreferences.setMockInitialValues({});
    await AppState.I.load();
    final s = creators.first;
    AppState.I.favHosts.remove(s.id);
    AppState.I.following.remove(s.id);
    await t.pumpWidget(MaterialApp(home: ConnectDoneScreen(stranger: s, seconds: 30)));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Nice to meet you!'), findsOneWidget);

    await t.tap(find.text('Favourite'));
    await t.pump(const Duration(milliseconds: 600));
    expect(AppState.I.favHosts.contains(s.id), isTrue);
    expect(find.text('In your favourites'), findsOneWidget);

    await t.tap(find.text('Follow'));
    await t.pump(const Duration(milliseconds: 600));
    expect(AppState.I.isFollowing(s.id), isTrue);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('the stranger call ends after 30 seconds on Nice to meet you', (t) async {
    SharedPreferences.setMockInitialValues({});
    await AppState.I.load();
    await t.pumpWidget(MaterialApp(home: ConnectCallScreen(stranger: creators.first)));
    await t.pump(const Duration(seconds: 3));
    expect(find.text('Next Person'), findsOneWidget);
    expect(find.text('Nice to meet you!'), findsNothing);
    await t.pump(const Duration(seconds: 28));
    await t.pump(const Duration(seconds: 1)); // page transition
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Nice to meet you!'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  test('a stranger call lasts 30 seconds', () => expect(kConnectCallSeconds, 30));
}
