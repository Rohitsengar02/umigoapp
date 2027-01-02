import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umigo/data/social_data.dart';
import 'package:umigo/screens/chat_screen.dart';
import 'package:umigo/screens/connect_screen.dart';
import 'package:umigo/screens/creator_profile_screen.dart';
import 'package:umigo/screens/host_live_screen.dart';
import 'package:umigo/screens/messages_screen.dart';
import 'package:umigo/state/app_state.dart';

Future<void> _fresh(WidgetTester t, Widget home, {double width = 360}) async {
  SharedPreferences.setMockInitialValues({});
  await AppState.I.wipeLocalAccount();
  AppState.I.tokenUrl = '';
  t.view.physicalSize = Size(width, 780);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: home));
  await t.pump(const Duration(seconds: 1));
}

Future<void> _wait(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
}

Future<void> _close(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 6));
}

void main() {
  testWidgets('Connect: the Send button is part of the text box, so a slow tap sends', (t) async {
    await _fresh(t, ConnectCallScreen(stranger: creators.first));
    await t.tap(find.byType(TextField));
    await t.pump();
    await t.enterText(find.byType(TextField), 'namaste');
    final send = find.bySemanticsLabel('Send');
    expect(find.ancestor(of: send, matching: find.byType(TextFieldTapRegion)), findsWidgets);
    final g = await t.startGesture(t.getCenter(send));
    await t.pump(const Duration(milliseconds: 150));
    await g.up();
    await _wait(t);
    expect(find.textContaining('namaste'), findsOneWidget);
    expect(t.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
    await _close(t);
  });

  testWidgets('Host live: only the comment box stays while typing', (t) async {
    await _fresh(t, const HostLiveScreen(title: 'Hi', tag: 'Music'));
    expect(find.text('Stickers'), findsOneWidget);
    await t.tap(find.byType(TextField));
    t.view.viewInsets = const FakeViewPadding(bottom: 320);
    await _wait(t);
    expect(find.text('Stickers'), findsNothing);
    final gap = 780 - 320 - t.getBottomLeft(find.byType(TextField)).dy;
    expect(gap, inInclusiveRange(0, 40));
    expect(t.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
    t.view.viewInsets = FakeViewPadding.zero; // keyboard hidden with the phone's own button
    await _wait(t);
    expect(find.text('Stickers'), findsOneWidget);
    await _close(t);
  });

  testWidgets('Chat options: mute, delete and undo', (t) async {
    await _fresh(t, const MessagesScreen(asTab: false), width: 560); // the test font is very wide
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Thank you for the Rocket!! 💗'));
    await _wait(t);
    await _wait(t);
    expect(find.byType(ChatScreen), findsOneWidget);
    await t.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
    await _wait(t);
    for (final o in ['View Profile', 'Share Profile', 'Mute', 'Report User', 'Block user', 'Delete Chat']) {
      expect(find.text(o), findsOneWidget);
    }
    await t.tap(find.text('Mute'));
    await _wait(t);
    expect(AppState.I.mutedChats, {'priya'});
    await t.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
    await _wait(t);
    expect(find.text('Unmute'), findsOneWidget);
    await t.tap(find.text('Delete Chat'));
    await _wait(t);
    await _wait(t);
    expect(find.byType(ChatScreen), findsNothing);
    expect(find.text('Thank you for the Rocket!! 💗'), findsNothing);
    await t.tap(find.text('Undo'));
    await _wait(t);
    expect(find.text('Thank you for the Rocket!! 💗'), findsOneWidget);
    await _close(t);
  });

  testWidgets('Creator profile shows Lives, not Following', (t) async {
    await _fresh(t, CreatorProfileScreen(creator: creators.first));
    await t.pump(const Duration(seconds: 1));
    expect(find.widgetWithText(ProfileStat, 'Lives'), findsOneWidget);
    expect(find.text('Following'), findsNothing);
    await _close(t);
  });
}
