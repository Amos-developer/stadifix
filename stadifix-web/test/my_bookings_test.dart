import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stadifix_web/features/booking/data/booking_history.dart';
import 'package:stadifix_web/features/booking/domain/models/booking_preview.dart';
import 'package:stadifix_web/features/booking/presentation/screens/my_bookings_screen.dart';
import 'package:stadifix_web/features/service_discovery/domain/models/professional.dart';

BookingPreview preview() => BookingPreview(
  professional: const Professional(
    name: 'James Mwangi',
    service: 'Plumbing',
    rating: 4.8,
    reviews: 120,
  ),
  date: DateTime.now().add(const Duration(days: 2)),
  time: '11:00 AM',
  service: 'Pipe Repair',
  notes: 'Kitchen sink',
  city: 'Tanzania, Dar es Salaam, Kinondoni (Mbezi)',
);

void main() {
  testWidgets('Cancelled previews move to Cancelled, not Completed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final history = BookingHistory();
    addTearDown(history.dispose);
    history.add(preview());
    await tester.pumpWidget(
      MaterialApp(home: MyBookingsScreen(history: history)),
    );
    expect(find.text('Pending'), findsOneWidget);
    await tester.tap(find.text('View Details'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.widgetWithText(OutlinedButton, 'Cancel Booking'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel Booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel Booking'));
    await tester.pumpAndSettle();
    expect(history.entries.single.status, BookingStatus.cancelled);
    expect(history.entries.single.cancelledFrom, BookingStatus.pending);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('No upcoming bookings'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('booking-filter-completed')));
    await tester.pumpAndSettle();
    expect(find.text('No completed bookings'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('booking-filter-cancelled')));
    await tester.pumpAndSettle();
    expect(find.text('James Mwangi'), findsOneWidget);
    await tester.tap(find.text('View Details'));
    await tester.pumpAndSettle();
    expect(find.text('Booking Details'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Kitchen sink'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Kitchen sink'), findsOneWidget);
    expect(find.byKey(const ValueKey('booking-simulate-next')), findsNothing);
  });

  test(
    'Rescheduling preserves notes and resets confirmed status to pending',
    () {
      final history = BookingHistory();
      addTearDown(history.dispose);
      final entry = history.add(preview());
      expect(history.advancePreview(entry.id), isTrue);
      final date = DateTime.now().add(const Duration(days: 4));
      expect(history.reschedule(entry.id, date, '2:00 PM'), isTrue);
      expect(history.entries.single.status, BookingStatus.pending);
      expect(history.entries.single.booking.date, date);
      expect(history.entries.single.booking.notes, 'Kitchen sink');
      expect(history.entries.single.booking.time, '2:00 PM');
    },
  );

  test(
    'Status progression is sequential and terminal bookings cannot change',
    () {
      final history = BookingHistory();
      addTearDown(history.dispose);
      final completed = history.add(preview());
      final cancelled = history.add(preview());
      expect(completed.reference, isNot(cancelled.reference));
      expect(history.advancePreview(completed.id), isTrue);
      expect(history.find(completed.id)!.status, BookingStatus.confirmed);
      expect(history.advancePreview(completed.id), isTrue);
      expect(history.find(completed.id)!.status, BookingStatus.inProgress);
      expect(history.cancel(completed.id), isFalse);
      expect(history.advancePreview(completed.id), isTrue);
      expect(history.find(completed.id)!.status, BookingStatus.completed);
      expect(history.advancePreview(completed.id), isFalse);
      expect(
        history.reschedule(completed.id, DateTime.now(), '9:00 AM'),
        isFalse,
      );
      expect(history.cancel(cancelled.id), isTrue);
      expect(history.advancePreview(cancelled.id), isFalse);
    },
  );

  testWidgets('Completed bookings and detail layout work on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final history = BookingHistory();
    addTearDown(history.dispose);
    final entry = history.add(preview());
    for (var i = 0; i < 3; i++) {
      history.advancePreview(entry.id);
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.3)),
            child: MyBookingsScreen(history: history),
          ),
        ),
      ),
    );
    expect(find.text('No upcoming bookings'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('booking-filter-completed')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('View Details'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('View Details'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Service status'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Service status'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
