import 'package:equatable/equatable.dart';
import 'package:ulin/core/utils/dates.dart';

class BookingSelection extends Equatable {
  final String destinationId;
  final DateTime? date;
  final Map<String, int> tickets;
  final Set<int> addonIds;

  const BookingSelection({
    required this.destinationId,
    this.date,
    this.tickets = const {},
    this.addonIds = const {},
  });

  int count(String code) => tickets[code] ?? 0;

  int get participants => tickets.values.fold(0, (sum, value) => sum + value);

  bool get isReady => date != null && count('adult') >= 1;

  BookingSelection copyWith({
    DateTime? date,
    Map<String, int>? tickets,
    Set<int>? addonIds,
  }) {
    return BookingSelection(
      destinationId: destinationId,
      date: date ?? this.date,
      tickets: tickets ?? this.tickets,
      addonIds: addonIds ?? this.addonIds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'destination': destinationId,
      'visit_date': apiDate(date!),
      'tickets': {
        for (final entry in tickets.entries)
          if (entry.value > 0) entry.key: entry.value,
      },
      'addons': (addonIds.toList()..sort()),
    };
  }

  @override
  List<Object?> get props => [destinationId, date, tickets, addonIds];
}

class TravelerInput extends Equatable {
  final String fullName;
  final String type;

  const TravelerInput({required this.fullName, required this.type});

  @override
  List<Object?> get props => [fullName, type];
}

class BookingRequest {
  final BookingSelection selection;
  final String contactName;
  final String contactEmail;
  final String contactPhone;
  final String? notes;
  final List<TravelerInput> travelers;
  final String idempotencyKey;

  const BookingRequest({
    required this.selection,
    required this.contactName,
    required this.contactEmail,
    required this.contactPhone,
    this.notes,
    this.travelers = const [],
    required this.idempotencyKey,
  });
}
