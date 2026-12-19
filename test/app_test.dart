import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pills_remaining/main.dart';
import 'package:pills_remaining/services/app_state.dart';
import 'package:pills_remaining/services/notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('add a medicine and see it on the home screen', (tester) async {
    SharedPreferences.setMockInitialValues({'locale': 'en'});
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs, NoopNotifier());
    await tester.pumpWidget(PillsApp(state: state));
    await tester.pumpAndSettle();

    expect(find.text('No medicines yet'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Metformin');
    await tester.enterText(find.byType(TextFormField).at(2), '10');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Metformin'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('1 to refill soon'), findsNothing);
    expect(find.text('All stocked up'), findsOneWidget);
    expect(prefs.getString('medicines'), contains('Metformin'));

    // Open the detail sheet and add one pack of 30.
    await tester.tap(find.text('Metformin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add one pack (+30)'));
    await tester.pumpAndSettle();
    expect(state.byId(state.sorted(DateTime.now()).first.id)!
        .remaining(DateTime.now()), 40);
  });
}
