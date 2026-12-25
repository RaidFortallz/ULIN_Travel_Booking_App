import 'package:equatable/equatable.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';

class TicketType extends Equatable {
  final int id;
  final String code;
  final String name;
  final int price;

  const TicketType({
    required this.id,
    required this.code,
    required this.name,
    required this.price,
  });

  @override
  List<Object?> get props => [id, code, name, price];
}

class AddonOption extends Equatable {
  final int id;
  final String name;
  final String? description;
  final int price;
  final String pricing;

  const AddonOption({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.pricing,
  });

  bool get perPerson => pricing == 'per_person';

  @override
  List<Object?> get props => [id, name, description, price, pricing];
}

class DayAvailability extends Equatable {
  final String status;
  final int? remaining;

  const DayAvailability({required this.status, this.remaining});

  bool get isAvailable => status == 'available';

  @override
  List<Object?> get props => [status, remaining];
}

class BookingRules extends Equatable {
  final DateTime minDate;
  final DateTime maxDate;
  final int maxParticipants;
  final int minAdults;

  const BookingRules({
    required this.minDate,
    required this.maxDate,
    required this.maxParticipants,
    required this.minAdults,
  });

  @override
  List<Object?> get props => [minDate, maxDate, maxParticipants, minAdults];
}

class BookingOptions extends Equatable {
  final Destination destination;
  final bool bookable;
  final String currency;
  final BookingRules rules;
  final List<TicketType> ticketTypes;
  final List<AddonOption> addons;
  final Map<String, DayAvailability> availability;

  const BookingOptions({
    required this.destination,
    required this.bookable,
    required this.currency,
    required this.rules,
    required this.ticketTypes,
    required this.addons,
    required this.availability,
  });

  @override
  List<Object?> get props => [
    destination,
    bookable,
    currency,
    rules,
    ticketTypes,
    addons,
    availability,
  ];
}
