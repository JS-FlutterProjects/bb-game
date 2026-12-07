import 'package:block_streak/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('BlockStreakApp builds', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: BlockStreakApp(),
      ),
    );
    await tester.pump();
    expect(find.byType(BlockStreakApp), findsOneWidget);
  });
}
