import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stadifix_web/features/booking/data/booking_history.dart';
import 'package:stadifix_web/features/booking/presentation/screens/booking_screen.dart';
import 'package:stadifix_web/features/service_discovery/domain/models/professional.dart';

void main() {
  testWidgets(
    'Booking saves selected time, service, notes and pending status',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final history = BookingHistory();
      addTearDown(history.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: BookingScreen(
            professional: const Professional(
              name: 'James Mwangi',
              service: 'Plumbing',
              rating: 4.8,
              reviews: 120,
            ),
            service: 'Pipe Repair',
            history: history,
          ),
        ),
      );
      expect(find.text('Book Service'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('2:00 PM'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('2:00 PM'));
      await tester.scrollUntilVisible(
        find.byType(TextField),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.byType(TextField),
        'Fix the leaking kitchen sink.',
      );
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Confirm Booking'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Confirm Booking'));
      await tester.pumpAndSettle();
      expect(find.text('Booking preview saved!'), findsOneWidget);
      expect(history.entries, hasLength(1));
      expect(history.entries.single.status, BookingStatus.pending);
      expect(history.entries.single.booking.service, 'Pipe Repair');
      expect(history.entries.single.booking.time, '2:00 PM');
      expect(
        history.entries.single.booking.notes,
        'Fix the leaking kitchen sink.',
      );
      await tester.scrollUntilVisible(
        find.text('View Booking'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('View Booking'));
      await tester.pumpAndSettle();
      expect(find.text('Booking Details'), findsOneWidget);
      expect(find.text('2:00 PM'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Fix the leaking kitchen sink.'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Fix the leaking kitchen sink.'), findsOneWidget);
      final simulate = find.byKey(const ValueKey('booking-simulate-next'));
      await tester.scrollUntilVisible(
        simulate,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(simulate);
      await tester.pumpAndSettle();
      expect(history.entries.single.status, BookingStatus.confirmed);
      await tester.scrollUntilVisible(
        simulate,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(simulate);
      await tester.pumpAndSettle();
      expect(history.entries.single.status, BookingStatus.inProgress);
      await tester.scrollUntilVisible(
        simulate,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(simulate);
      await tester.pumpAndSettle();
      expect(history.entries.single.status, BookingStatus.completed);
      expect(simulate, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Booking preview saved!'), findsOneWidget);
      expect(history.entries, hasLength(1));
    },
  );
}
