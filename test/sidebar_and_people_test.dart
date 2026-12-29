import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umigo/data/demo_data.dart';
import 'package:umigo/data/posts_data.dart';
import 'package:umigo/live/live_session.dart';
import 'package:umigo/screens/buy_coins_screen.dart';
import 'package:umigo/screens/menu_demo_screens.dart';
import 'package:umigo/screens/menu_screens.dart';
import 'package:umigo/state/app_state.dart';
import 'package:umigo/widgets/viewer_panel.dart';

Future<void> _fresh() async {
  SharedPreferences.setMockInitialValues({});
  await AppState.I.wipeLocalAccount();
  await AppState.I.load();
  AppState.I
    ..tokenUrl = ''
    ..coins = 1000;
}

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(390, 720);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _hold(WidgetTester t, Finder f) async {
  final g = await t.startGesture(t.getCenter(f));
  await t.pump(const Duration(milliseconds: 1500));
  expect(find.textContaining(' selected'), findsNothing);
  await t.pump(const Duration(milliseconds: 600));
  await g.up();
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('Watch history: remove one, undo, then clear all', (t) async {
    await _fresh();
    _phone(t);
    AppState.I.addWatched('u1', 'ayush', 'hi');
    AppState.I.addWatched('u2', 'neha', 'hi');
    await t.pumpWidget(const MaterialApp(home: WatchHistoryScreen()));
    await t.pump(const Duration(seconds: 1));
    await _hold(t, find.text('ayush'));
    expect(find.text('1 selected'), findsOneWidget);
    await t.tap(find.text('neha'), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('2 selected'), findsOneWidget);
    await t.tap(find.text('neha'), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Remove'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('ayush'), findsNothing);
    expect(find.text('neha'), findsOneWidget);
    await t.pump(const Duration(seconds: 1)); // the message slides in
    await t.tap(find.text('Undo'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('ayush'), findsOneWidget);
    await t.tap(find.text('Clear'));
    await t.pump(const Duration(seconds: 1));
    expect(AppState.I.watched, isEmpty);
    expect(find.text('Lives you watch will show here.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('My collection opens the post, and a saved post can be removed', (t) async {
    await _fresh();
    _phone(t);
    AppState.I.toggleIn(AppState.I.savedPosts, 'p2');
    await t.pumpWidget(const MaterialApp(home: CollectionScreen()));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.bySemanticsLabel(RegExp('^Zara')).first);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(SavedPostsScreen), findsOneWidget);
    expect(t.widget<SavedPostsScreen>(find.byType(SavedPostsScreen)).posts.first.id, demoPosts[1].id);
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Gifts sent'), findsNothing);
    await _hold(t, find.text('Zara'));
    await t.tap(find.text('Remove'));
    await t.pump(const Duration(seconds: 1));
    expect(AppState.I.savedPosts, isEmpty);
    expect(find.text('Posts you save will show here.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('People tab: gift coins to a viewer', (t) async {
    await _fresh();
    _phone(t);
    final h = demoHosts.first;
    final s = LiveSession.viewer(roomName: 'demo_${h.id}', hostName: h.name, demoHost: h);
    final before = s.diamondsEarned;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ViewerPanel(s: s, host: h, onClose: () {}, chatHidden: false, toggleChat: () {}, onFanClub: (_) {}),
        ),
      ),
    );
    expect(find.text('Send tip'), findsNothing);
    expect(find.text('Join Fan Club'), findsOneWidget);
    await t.tap(find.byTooltip('Viewers'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Nisha'));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Gift coins'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('100'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Send 100 coins'));
    await t.pump(const Duration(milliseconds: 400));
    expect(AppState.I.coins, 900);
    expect(s.events.last.text, 'gifted 100 coins to Nisha');
    expect(s.diamondsEarned, before); // the host is not paid for it
    expect(s.sendCoins('nisha', 'Nisha', 1000), isFalse); // not enough left
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Buy coins: three Premium plans, one can be started', (t) async {
    await _fresh();
    t.view.physicalSize = const Size(390, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    debugDefaultTargetPlatformOverride = TargetPlatform.linux; // like the web preview: no store billing
    await t.pumpWidget(const MaterialApp(home: BuyCoinsScreen()));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Yearly'), findsOneWidget);
    await t.tap(find.text('Monthly'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Start Monthly · ₹299'));
    await t.pump(const Duration(seconds: 1));
    expect(AppState.I.isPremium, isTrue);
    expect(AppState.I.coins, 1500);
    debugDefaultTargetPlatformOverride = null;
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
