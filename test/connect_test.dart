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

  testWidgets('at 20s left the time-ending card shows, and the call ends on Nice to meet you', (t) async {
    SharedPreferences.setMockInitialValues({});
    await AppState.I.load();
    await t.pumpWidget(MaterialApp(home: ConnectCallScreen(stranger: creators.first)));
    await t.pump(const Duration(seconds: 3));
    expect(find.text('Next Person'), findsNothing);
    expect(find.bySemanticsLabel('End call'), findsOneWidget);
    expect(find.bySemanticsLabel('Gifts'), findsOneWidget);
    expect(find.text('Enjoying the conversation?'), findsNothing);
    await t.pump(const Duration(seconds: kConnectCallSeconds - kConnectWarnSeconds - 2));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('Enjoying the conversation?'), findsOneWidget);
    expect(find.text('Extend +2 Minutes'), findsOneWidget);
    await t.pump(const Duration(seconds: 20));
    await t.pump(const Duration(seconds: 1)); // page transition
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Nice to meet you!'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('extending adds two minutes for 20 coins', (t) async {
    SharedPreferences.setMockInitialValues({});
    await AppState.I.load();
    AppState.I.coins = 100;
    await t.pumpWidget(MaterialApp(home: ConnectCallScreen(stranger: creators.first)));
    await t.pump(const Duration(seconds: kConnectCallSeconds - kConnectWarnSeconds + 1));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.text('Extend +2 Minutes'));
    await t.pump(const Duration(milliseconds: 300));
    expect(AppState.I.coins, 100 - kConnectExtendCoins);
    expect(find.text('Enjoying the conversation?'), findsNothing);
    // the old end time passes and the call keeps going
    await t.pump(const Duration(seconds: 30));
    expect(find.text('Nice to meet you!'), findsNothing);
    // going back ends the call on Nice to meet you
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Nice to meet you!'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Nice to meet you puts Continue Chat above Next Person', (t) async {
    SharedPreferences.setMockInitialValues({});
    await AppState.I.load();
    await t.pumpWidget(MaterialApp(home: ConnectDoneScreen(stranger: creators.first, seconds: 90)));
    await t.pump(const Duration(seconds: 2));
    final chat = t.getTopLeft(find.text('Continue Chat')).dy;
    final next = t.getTopLeft(find.text('Next Person')).dy;
    expect(chat, lessThan(next));
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('the + button by the message bar buys 5 more minutes', (t) async {
    SharedPreferences.setMockInitialValues({});
    await AppState.I.load();
    AppState.I.coins = 500;
    await t.pumpWidget(MaterialApp(home: ConnectCallScreen(stranger: creators.first)));
    await t.pump(const Duration(seconds: 1));
    // no mic/camera/chat icon row at the bottom
    expect(find.bySemanticsLabel('Chat'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    await t.tap(find.byType(TextField));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Next Person'), findsNothing);
    await t.tap(find.bySemanticsLabel('Add more time'));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('+5 minutes'), findsOneWidget);
    expect(find.text('Spends ${kConnectExtendCoins * 2 + 5} diamonds'), findsOneWidget);
    await t.tap(find.text('+5 minutes'));
    await t.pump(const Duration(milliseconds: 600));
    expect(AppState.I.coins, 500 - (kConnectExtendCoins * 2 + 5));
    // the original 3 minutes pass and the call keeps going
    await t.pump(const Duration(seconds: kConnectCallSeconds + 10));
    expect(find.text('Nice to meet you!'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('End call goes to Nice to meet you', (t) async {
    SharedPreferences.setMockInitialValues({});
    await AppState.I.load();
    await t.pumpWidget(MaterialApp(home: ConnectCallScreen(stranger: creators.first)));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.bySemanticsLabel('End call'));
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    expect(find.text('Nice to meet you!'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('requesting time adds two minutes for free, once', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await AppState.I.load();
    AppState.I.coins = 100;
    await t.pumpWidget(MaterialApp(home: ConnectCallScreen(stranger: creators.first)));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.bySemanticsLabel('Add more time'));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(find.textContaining('Request 2 minutes'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 3));
    expect(AppState.I.coins, 100);
    await t.pump(const Duration(seconds: kConnectCallSeconds));
    expect(find.text('Nice to meet you!'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('the message box stays above the keyboard', (t) async {
    SharedPreferences.setMockInitialValues({});
    await AppState.I.load();
    t.view.physicalSize = const Size(390, 660);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: ConnectCallScreen(stranger: creators.first)));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.byType(TextField));
    t.view.viewInsets = const FakeViewPadding(bottom: 330);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(t.getBottomLeft(find.byType(TextField)).dy, lessThan(330));
    expect(t.takeException(), isNull);
    await t.enterText(find.byType(TextField), 'hello');
    await t.tap(find.bySemanticsLabel('Send'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('hello'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  test('a stranger call lasts 3 minutes', () => expect(kConnectCallSeconds, 180));
}
