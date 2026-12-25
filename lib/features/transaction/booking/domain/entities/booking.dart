import 'package:equatable/equatable.dart';

class BookingStatus {
  const BookingStatus._();

  static const pending = 'pending_payment';
  static const confirmed = 'confirmed';
  static const completed = 'completed';
  static const expired = 'expired';
  static const cancelled = 'cancelled';
}

class BookingDestination extends Equatable {
  final String id;
  final String name;
  final String city;
  final String province;
  final String category;
  final String? coverUrl;

  const BookingDestination({
    required this.id,
    required this.name,
    required this.city,
    required this.province,
    required this.category,
    this.coverUrl,
  });

  String get location => '$city, $province';

  @override
  List<Object?> get props => [id, name, city, province, category, coverUrl];
}

class Booking extends Equatable {
  final String code;
  final String status;
  final BookingDestination destination;
  final DateTime visitDate;
  final int participants;
  final int total;
  final String currency;
  final DateTime? expiresAt;
  final DateTime? paidAt;
  final DateTime? createdAt;

  const Booking({
    required this.code,
    required this.status,
    required this.destination,
    required this.visitDate,
    required this.participants,
    required this.total,
    required this.currency,
    this.expiresAt,
    this.paidAt,
    this.createdAt,
  });

  bool get isPending => status == BookingStatus.pending;

  bool get isPaid =>
      status == BookingStatus.confirmed || status == BookingStatus.completed;

  @override
  List<Object?> get props => [
    code,
    status,
    destination,
    visitDate,
    participants,
    total,
    currency,
    expiresAt,
    paidAt,
    createdAt,
  ];
}

class BookingLine extends Equatable {
  final String kind;
  final String name;
  final int unitPrice;
  final int quantity;
  final int lineTotal;

  const BookingLine({
    required this.kind,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
  });

  @override
  List<Object?> get props => [kind, name, unitPrice, quantity, lineTotal];
}

class BookingTraveler extends Equatable {
  final String fullName;
  final String type;
  final bool isLead;

  const BookingTraveler({
    required this.fullName,
    required this.type,
    required this.isLead,
  });

  @override
  List<Object?> get props => [fullName, type, isLead];
}

class BookingPayment extends Equatable {
  final String status;
  final String? method;
  final String? redirectUrl;

  const BookingPayment({required this.status, this.method, this.redirectUrl});

  @override
  List<Object?> get props => [status, method, redirectUrl];
}

class BookingVoucher extends Equatable {
  final String code;
  final String qr;
  final String holder;
  final DateTime visitDate;
  final int participants;

  const BookingVoucher({
    required this.code,
    required this.qr,
    required this.holder,
    required this.visitDate,
    required this.participants,
  });

  @override
  List<Object?> get props => [code, qr, holder, visitDate, participants];
}

class BookingDetail extends Booking {
  final int subtotal;
  final int discount;
  final String contactName;
  final String contactEmail;
  final String contactPhone;
  final String? notes;
  final List<BookingLine> items;
  final List<BookingTraveler> travelers;
  final bool canPay;
  final bool canCancel;
  final BookingPayment? payment;
  final BookingVoucher? voucher;

  const BookingDetail({
    required super.code,
    required super.status,
    required super.destination,
    required super.visitDate,
    required super.participants,
    required super.total,
    required super.currency,
    super.expiresAt,
    super.paidAt,
    super.createdAt,
    required this.subtotal,
    required this.discount,
    required this.contactName,
    required this.contactEmail,
    required this.contactPhone,
    this.notes,
    required this.items,
    required this.travelers,
    required this.canPay,
    required this.canCancel,
    this.payment,
    this.voucher,
  });

  @override
  List<Object?> get props => [
    ...super.props,
    subtotal,
    discount,
    contactName,
    contactEmail,
    contactPhone,
    notes,
    items,
    travelers,
    canPay,
    canCancel,
    payment,
    voucher,
  ];
}
