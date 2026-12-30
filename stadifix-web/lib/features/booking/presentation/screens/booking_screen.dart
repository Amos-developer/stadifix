import 'package:flutter/material.dart';

import '../../../../shared/formatting/money.dart';

import '../../../../shared/localization/app_language.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/app_page_header.dart';
import '../../../service_discovery/domain/models/professional.dart';
import '../../data/booking_history.dart';
import '../../domain/models/booking_preview.dart';
import '../widgets/booking_widgets.dart';
import 'booking_confirmation_screen.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({
    super.key,
    required this.professional,
    this.service,
    this.city = 'Tanzania',
    this.history,
  });

  final Professional professional;
  final String? service;
  final String city;
  final BookingHistory? history;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _details = TextEditingController();
  late DateTime _date = firstBookableDate();
  String _time = bookingSlots[1];
  late final List<String> _services = {
    if (widget.service != null) widget.service!,
    ...widget.professional.services,
  }.toList();
  late String _service = _services.first;
  bool _submitting = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await chooseBookingDate(context, _date);
    if (date != null && mounted) setState(() => _date = date);
  }

  void _confirm() {
    if (_submitting) return;
    if (_date.isBefore(firstBookableDate())) {
      setState(() => _date = firstBookableDate());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: LocalizedText('Please review your service date.'),
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    final history = widget.history ?? BookingHistory.instance;
    final entry = history.add(
      BookingPreview(
        professional: widget.professional,
        date: _date,
        time: _time,
        service: _service,
        notes: _details.text.trim(),
        city: widget.city,
      ),
    );
    // Replacing the submitted form prevents Back from submitting it twice.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            BookingConfirmationScreen(history: history, bookingId: entry.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.canvas,
    appBar: const AppPageHeader(title: 'Book Service'),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          key: const PageStorageKey('booking-form-scroll'),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            BookingPanel(
              child: BookingProviderIdentity(
                professional: widget.professional,
                service: widget.professional.service,
              ),
            ),
            const BookingSectionTitle('Service Details'),
            BookingPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _service,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: context.tr('Select service'),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadii.control),
                        ),
                      ),
                    ),
                    items: [
                      for (final service in _services)
                        DropdownMenuItem(
                          value: service,
                          child: LocalizedText(service),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _service = value);
                    },
                  ),
                  const SizedBox(height: 10),
                  BookingInfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Service location',
                    value: widget.city,
                  ),
                ],
              ),
            ),
            const BookingSectionTitle('Schedule'),
            BookingPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LocalizedText(
                    'Select Date',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const ValueKey('booking-date-picker'),
                    onPressed: _pickDate,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(12),
                      foregroundColor: AppColors.navy,
                      side: const BorderSide(color: AppColors.outline),
                      shape: AppRadii.controlShape,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          size: 22,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            MaterialLocalizations.of(context)
                                .formatFullDate(_date),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const LocalizedText(
                    'Select Time',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final time in bookingSlots)
                        ChoiceChip(
                          label: Text(time),
                          selected: _time == time,
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surface,
                          showCheckmark: false,
                          shape: AppRadii.controlShape,
                          side: BorderSide(
                            color: _time == time
                                ? AppColors.primary
                                : AppColors.outline,
                          ),
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _time == time
                                ? Colors.white
                                : AppColors.navy,
                          ),
                          onSelected: (_) => setState(() => _time = time),
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  const LocalizedText(
                    'Sample availability',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const BookingSectionTitle('Service notes'),
            BookingPanel(
              child: TextField(
                controller: _details,
                minLines: 3,
                maxLines: 5,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Describe your service needs (optional)',
                  ),
                  alignLabelWithHint: true,
                  hintText: context.tr('Describe the work you need done'),
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadii.control),
                    ),
                  ),
                ),
              ),
            ),
            const BookingSectionTitle('Estimated Price'),
            BookingPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatTzs(widget.professional.hourlyRate),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const LocalizedText(
                    'Based on one hour of service. Final price may vary.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submitting ? null : _confirm,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                backgroundColor: AppColors.primary,
                shape: AppRadii.controlShape,
              ),
              child: const LocalizedText(
                'Confirm Booking',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
            const BookingPreviewNotice(),
          ],
        ),
      ),
    ),
  );
}
