import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/localization/app_language.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/app_page_header.dart';
import '../../data/booking_history.dart';
import '../widgets/booking_widgets.dart';
import 'booking_details_screen.dart';

class BookingConfirmationScreen extends StatelessWidget {
  const BookingConfirmationScreen({
    super.key,
    required this.history,
    required this.bookingId,
  });

  final BookingHistory history;
  final int bookingId;

  Future<void> _copy(BuildContext context, BookingEntry entry) async {
    final booking = entry.booking;
    final date = MaterialLocalizations.of(context).formatFullDate(booking.date);
    await Clipboard.setData(
      ClipboardData(
        text:
            'StadiFix booking preview\n${entry.reference}\n${booking.professional.name} - ${booking.service}\n$date - ${booking.time}\n${booking.city}\n${bookingEstimate(booking)}\nLocal preview only.',
      ),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: LocalizedText('Booking details copied.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: history,
    builder: (context, _) {
      final entry = history.find(bookingId);
      return Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppPageHeader(
          title: 'Booking Confirmation',
          actions: [
            if (entry != null)
              IconButton(
                tooltip: context.tr('Copy booking details'),
                onPressed: () => _copy(context, entry),
                icon: const Icon(Icons.copy_rounded, size: 21),
              ),
          ],
        ),
        body: entry == null
            ? const Center(child: LocalizedText('Booking not found'))
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                        decoration: BoxDecoration(
                          gradient: AppColors.brandGradient,
                          borderRadius: BorderRadius.circular(AppRadii.feature),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x20092C6C),
                              blurRadius: 16,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Column(
                          children: [
                            CircleAvatar(
                              radius: 34,
                              backgroundColor: Color(0x3349E0FF),
                              child: Icon(
                                Icons.event_available_rounded,
                                color: Colors.white,
                                size: 37,
                              ),
                            ),
                            SizedBox(height: 14),
                            LocalizedText(
                              'Booking preview saved!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 23,
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 8),
                            LocalizedText(
                              'Track your request in My Bookings.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFFCEE4FF),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const BookingSectionTitle('Booking Details'),
                      BookingSummaryCard(entry: entry),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BookingDetailsScreen(
                              history: history,
                              bookingId: bookingId,
                            ),
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          padding: const EdgeInsets.all(14),
                          backgroundColor: AppColors.primary,
                          shape: AppRadii.controlShape,
                        ),
                        icon: const Icon(Icons.receipt_long_outlined),
                        label: const LocalizedText(
                          'View Booking',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (Navigator.of(context).canPop()) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          child: const LocalizedText('Done'),
                        ),
                      ],
                      const SizedBox(height: 12),
                      const BookingPreviewNotice(),
                    ],
                  ),
                ),
              ),
      );
    },
  );
}
