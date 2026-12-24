import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umigo/data/social_data.dart';
import 'package:umigo/screens/direct_call_screen.dart';
import 'package:umigo/state/app_state.dart';

void main() {
  testWidgets('the red button ends the call and goes back', (t) async {
    SharedPreferences.setMockInitialValues({});
    await AppState.I.load();
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: TextButton(onPressed: () => openDirectCall(c, creators.first, video: false), child: const Text('chat')),
          ),
        ),
      ),
    );
    await t.tap(find.text('chat'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 4)); // connected
    expect(find.byType(DirectCallScreen), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Hang up'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 3));
    expect(find.byType(DirectCallScreen), findsNothing);
    expect(find.text('chat'), findsOneWidget);
  });
}
