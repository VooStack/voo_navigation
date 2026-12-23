import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voo_navigation_bar/voo_navigation_bar.dart';

void main() {
  Future<void> pump(WidgetTester tester, {required String selectedId, VoidCallback? onLongPress}) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        bottomNavigationBar: VooNavigationBar(
          config: VooNavigationConfig(
            onNavigationItemSelected: (_) {},
            items: const [
              VooNavigationDestination(id: 'home', label: '', icon: Icon(Icons.home)),
              VooNavigationDestination(id: 'train', label: '', icon: Icon(Icons.fitness_center)),
              VooNavigationDestination(id: 'profile', label: '', icon: Icon(Icons.person)),
            ],
            userProfileConfig: VooUserProfileConfig(id: 'profile', userName: 'Maya Torres', showNavItemLabel: false, onLongPress: onLongPress),
          ),
          selectedId: selectedId,
          onNavigationItemSelected: (_) {},
        ),
      ),
    ),
  );

  Size selectionOf(WidgetTester tester, Type item) => tester.getSize(
    find.descendant(of: find.byType(item), matching: find.byType(DecoratedBox)).first,
  );

  testWidgets('the selection is a circle without a label', (tester) async {
    await pump(tester, selectedId: 'home');
    await tester.pumpAndSettle();
    expect(selectionOf(tester, VooExpandableNavItem), const Size.square(VooExpandableNavItemLayout.circleSize));

    await pump(tester, selectedId: 'profile');
    await tester.pumpAndSettle();
    expect(selectionOf(tester, VooUserProfileNavItem), const Size.square(VooExpandableNavItemLayout.circleSize));
  });

  testWidgets('holding the rim of the profile item runs its long press, not the name tooltip', (tester) async {
    var held = 0;
    await pump(tester, selectedId: 'home', onLongPress: () => held++);

    await tester.longPressAt(tester.getTopLeft(find.byType(VooUserProfileNavItem)) + const Offset(4, 24));
    await tester.pump(const Duration(seconds: 1));

    expect(held, 1);
    expect(find.text('Maya Torres'), findsNothing);
  });

  testWidgets('without a long press the name tooltip still shows', (tester) async {
    await pump(tester, selectedId: 'home');

    await tester.longPress(find.byType(VooUserProfileNavItem));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Maya Torres'), findsOneWidget);
  });
}
