import 'package:equatable/equatable.dart';

class AdminSummary extends Equatable {
  final int destinations;
  final int users;

  const AdminSummary({required this.destinations, required this.users});

  @override
  List<Object?> get props => [destinations, users];
}
