import 'package:equatable/equatable.dart';

class QuoteItem extends Equatable {
  final String kind;
  final String name;
  final int unitPrice;
  final int quantity;
  final int lineTotal;

  const QuoteItem({
    required this.kind,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
  });

  @override
  List<Object?> get props => [kind, name, unitPrice, quantity, lineTotal];
}

class BookingQuote extends Equatable {
  final DateTime visitDate;
  final int participants;
  final List<QuoteItem> items;
  final int subtotal;
  final int discount;
  final int total;
  final int? remaining;

  const BookingQuote({
    required this.visitDate,
    required this.participants,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.total,
    this.remaining,
  });

  @override
  List<Object?> get props => [
    visitDate,
    participants,
    items,
    subtotal,
    discount,
    total,
    remaining,
  ];
}
