import 'package:flutter/foundation.dart';

import '../../service_discovery/domain/models/professional.dart';
import '../domain/models/booking_preview.dart';

enum BookingStatus {
  pending,
  confirmed,
  inProgress,
  completed,
  cancelled;

  String get label => switch (this) {
    pending => 'Pending',
    confirmed => 'Confirmed',
    inProgress => 'In progress',
    completed => 'Completed',
    cancelled => 'Cancelled',
  };

  bool get isActive =>
      this == pending || this == confirmed || this == inProgress;
  bool get canModify => this == pending || this == confirmed;

  BookingStatus? get nextPreviewStatus => switch (this) {
    pending => confirmed,
    confirmed => inProgress,
    inProgress => completed,
    _ => null,
  };
}

class BookingEntry {
  const BookingEntry({
    required this.id,
    required this.booking,
    required this.status,
    this.cancelledFrom,
  });

  final int id;
  final BookingPreview booking;
  final BookingStatus status;
  final BookingStatus? cancelledFrom;

  String get reference => 'SF-${(id + 1).toString().padLeft(4, '0')}';
}

/// In-memory preview data. There is no network call or real appointment.
class BookingHistory extends ChangeNotifier {
  BookingHistory();

  static final instance = BookingHistory().._seed();
  final List<BookingEntry> _entries = [];
  int _nextId = 0;
  List<BookingEntry> get entries => List.unmodifiable(_entries);

  BookingEntry? find(int id) {
    for (final entry in _entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  /// Restore sample bookings for each newly authenticated workspace.
  void resetPreview() {
    _entries.clear();
    _nextId = 0;
    _seed();
    notifyListeners();
  }

  void _seed() {
    final now = DateTime.now();
    for (final item in [
      (
        name: 'James Mwangi',
        service: 'Plumbing',
        days: 1,
        status: BookingStatus.pending,
        rate: 10000,
      ),
      (
        name: 'Grace Wanjiku',
        service: 'Cleaning',
        days: 3,
        status: BookingStatus.confirmed,
        rate: 12000,
      ),
      (
        name: 'David Otieno',
        service: 'Electrical',
        days: 0,
        status: BookingStatus.inProgress,
        rate: 10000,
      ),
      (
        name: 'Peter Otieno',
        service: 'Plumbing',
        days: -4,
        status: BookingStatus.completed,
        rate: 9000,
      ),
      (
        name: 'Mary Akinyi',
        service: 'Appliance Repair',
        days: -2,
        status: BookingStatus.cancelled,
        rate: 10000,
      ),
    ]) {
      _entries.add(
        BookingEntry(
          id: _nextId++,
          status: item.status,
          cancelledFrom: item.status == BookingStatus.cancelled
              ? BookingStatus.pending
              : null,
          booking: BookingPreview(
            professional: Professional(
              name: item.name,
              service: item.service,
              rating: 4.8,
              reviews: 85,
              hourlyRate: item.rate,
            ),
            date: DateTime(now.year, now.month, now.day + item.days),
            time: item.days == 3 ? '9:00 AM' : '11:00 AM',
            service: item.service,
            notes: '',
            city: 'Tanzania, Dar es Salaam',
          ),
        ),
      );
    }
  }

  BookingEntry add(BookingPreview booking) {
    final entry = BookingEntry(
      id: _nextId++,
      booking: booking,
      status: BookingStatus.pending,
    );
    _entries.insert(0, entry);
    notifyListeners();
    return entry;
  }

  bool cancel(int id) {
    final index = _entries.indexWhere((entry) => entry.id == id);
    if (index < 0 || !_entries[index].status.canModify) return false;
    final entry = _entries[index];
    _entries[index] = BookingEntry(
      id: id,
      booking: entry.booking,
      status: BookingStatus.cancelled,
      cancelledFrom: entry.status,
    );
    notifyListeners();
    return true;
  }

  bool reschedule(int id, DateTime date, String time) {
    final index = _entries.indexWhere((entry) => entry.id == id);
    if (index < 0 || !_entries[index].status.canModify) return false;
    final old = _entries[index].booking;
    _entries[index] = BookingEntry(
      id: id,
      status: BookingStatus.pending,
      booking: BookingPreview(
        professional: old.professional,
        date: date,
        time: time,
        service: old.service,
        notes: old.notes,
        city: old.city,
      ),
    );
    notifyListeners();
    return true;
  }

  /// Explicitly simulate the next backend status for this frontend preview.
  /// Terminal statuses cannot advance or be reopened here.
  bool advancePreview(int id) {
    final index = _entries.indexWhere((entry) => entry.id == id);
    if (index < 0) return false;
    final entry = _entries[index];
    final next = entry.status.nextPreviewStatus;
    if (next == null) return false;
    _entries[index] = BookingEntry(
      id: entry.id,
      booking: entry.booking,
      status: next,
    );
    notifyListeners();
    return true;
  }
}
