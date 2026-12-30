import 'package:flutter/material.dart';

import '../../../../shared/localization/app_language.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/app_page_header.dart';
import '../../data/booking_history.dart';
import '../../../reviews/data/review_store.dart';
import '../../../reviews/presentation/review_scope.dart';
import '../../../reviews/presentation/screens/review_entry_screen.dart';
import '../widgets/booking_widgets.dart';
import '../../../payments/data/payment_store.dart';
import '../../../payments/presentation/payment_scope.dart';
import '../../../payments/presentation/screens/payment_checkout_screen.dart';
import 'booking_details_screen.dart';

enum _BookingFilter {
  upcoming('Upcoming', 'No upcoming bookings', Icons.calendar_month_outlined),
  completed('Completed', 'No completed bookings', Icons.task_alt_rounded),
  cancelled('Cancelled', 'No cancelled bookings', Icons.event_busy_outlined);

  const _BookingFilter(this.label, this.emptyLabel, this.icon);
  final String label;
  final String emptyLabel;
  final IconData icon;

  bool matches(BookingEntry entry) => switch (this) {
    upcoming => entry.status.isActive,
    completed => entry.status == BookingStatus.completed,
    cancelled => entry.status == BookingStatus.cancelled,
  };
}

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key, this.history, this.onBack});
  final BookingHistory? history;
  final VoidCallback? onBack;

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  BookingHistory get _history => widget.history ?? BookingHistory.instance;
  _BookingFilter _filter = _BookingFilter.upcoming;

  void _open(BookingEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            BookingDetailsScreen(history: _history, bookingId: entry.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.canvas,
    appBar: AppPageHeader(title: 'My Bookings', onBack: widget.onBack),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListenableBuilder(
          listenable: _history,
          builder: (context, _) {
            final all = _history.entries;
            final reviewStore = ReviewScope.maybeOf(context, history: _history);
            final paymentStore = PaymentScope.maybeOf(
              context,
              history: _history,
            );
            final entries = all.where(_filter.matches).toList()
              ..sort(
                (a, b) => _filter == _BookingFilter.upcoming
                    ? a.booking.date.compareTo(b.booking.date)
                    : b.booking.date.compareTo(a.booking.date),
              );
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: BookingPanel(
                    padding: const EdgeInsets.all(5),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final filter in _BookingFilter.values)
                            Expanded(
                              child: _FilterTile(
                                key: ValueKey('booking-filter-${filter.name}'),
                                label: filter.label,
                                count: all.where(filter.matches).length,
                                selected: filter == _filter,
                                onTap: () => setState(() => _filter = filter),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    key: PageStorageKey('booking-list-${_filter.name}'),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                    children: [
                      if (entries.isEmpty)
                        _EmptyBookings(filter: _filter)
                      else
                        for (final entry in entries)
                          Padding(
                            key: ValueKey('booking-${entry.id}'),
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _BookingCard(
                              entry: entry,
                              onOpen: () => _open(entry),
                              reviewStore: reviewStore,
                              paymentStore: paymentStore,
                            ),
                          ),
                      const SizedBox(height: 8),
                      const LocalizedText(
                        'Local booking previews. Changes are not sent to professionals.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _FilterTile extends StatelessWidget {
  const _FilterTile({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadii.control),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : AppColors.navy,
                ),
              ),
              const SizedBox(height: 3),
              LocalizedText(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: selected ? Colors.white : AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _EmptyBookings extends StatelessWidget {
  const _EmptyBookings({required this.filter});
  final _BookingFilter filter;

  @override
  Widget build(BuildContext context) => BookingPanel(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: AppColors.softBlue,
            child: Icon(filter.icon, size: 34, color: AppColors.primary),
          ),
          const SizedBox(height: 14),
          LocalizedText(
            filter.emptyLabel,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const LocalizedText(
            'Your local booking previews will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.4),
          ),
        ],
      ),
    ),
  );
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.entry,
    required this.onOpen,
    this.reviewStore,
    this.paymentStore,
  });
  final BookingEntry entry;
  final VoidCallback onOpen;
  final ReviewStore? reviewStore;
  final PaymentStore? paymentStore;

  @override
  Widget build(BuildContext context) {
    final booking = entry.booking;
    return BookingPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                entry.reference,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              BookingStatusChip(status: entry.status),
            ],
          ),
          const SizedBox(height: 12),
          BookingProviderIdentity(
            professional: booking.professional,
            service: booking.service,
          ),
          const Divider(height: 22, color: Color(0xFFE9EEF6)),
          _CardLine(
            icon: Icons.calendar_today_outlined,
            text:
                '${MaterialLocalizations.of(context).formatMediumDate(booking.date)}  ·  ${booking.time}',
          ),
          const SizedBox(height: 8),
          _CardLine(icon: Icons.location_on_outlined, text: booking.city),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: LocalizedText(
                  'Estimated Price',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ),
              Flexible(
                child: Text(
                  bookingEstimate(booking),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onOpen,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.outline),
              shape: AppRadii.controlShape,
            ),
            child: const LocalizedText(
              'View Details',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
          if (entry.status == BookingStatus.completed &&
              paymentStore != null) ...[
            const SizedBox(height: 8),
            PaymentBookingAction(store: paymentStore!, bookingId: entry.id),
          ],
          if (entry.status == BookingStatus.completed &&
              reviewStore != null) ...[
            const SizedBox(height: 8),
            BookingReviewAction(store: reviewStore!, bookingId: entry.id),
          ],
        ],
      ),
    );
  }
}

class _CardLine extends StatelessWidget {
  const _CardLine({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: AppColors.primary, size: 17),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.muted,
            height: 1.4,
          ),
        ),
      ),
    ],
  );
}
