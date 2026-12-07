import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:block_streak/widgets/instant_draggable.dart';

void main() {
  testWidgets('InstantDraggable fires onDragStarted on initial contact without slop delay', (tester) async {
    bool dragStarted = false;
    Offset? lastUpdate;
    bool dragEnded = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: InstantDraggable<String>(
              data: 'test_piece',
              onDragStarted: () {
                dragStarted = true;
              },
              onDragUpdate: (details) {
                lastUpdate = details.globalPosition;
              },
              onDragEnd: (details) {
                dragEnded = true;
              },
              feedback: const SizedBox(
                width: 50,
                height: 50,
                child: Text('Dragging feedback'),
              ),
              child: const SizedBox(
                width: 50,
                height: 50,
                child: Text('Tray piece'),
              ),
            ),
          ),
        ),
      ),
    );

    expect(dragStarted, isFalse);
    expect(find.text('Dragging feedback'), findsNothing);

    // Initial touch contact (down)
    final gesture = await tester.startGesture(tester.getCenter(find.text('Tray piece')));
    await tester.pump();

    // With InstantDraggable, drag initiates immediately on touch contact!
    expect(dragStarted, isTrue);
    expect(find.text('Dragging feedback'), findsOneWidget);

    // Sub-pixel movement tracks immediately
    await gesture.moveBy(const Offset(5, 5));
    await tester.pump();
    expect(lastUpdate, isNotNull);

    // Release
    await gesture.up();
    await tester.pump();
    expect(dragEnded, isTrue);
  });
}
