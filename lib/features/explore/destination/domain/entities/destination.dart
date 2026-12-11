import 'package:equatable/equatable.dart';

class Destination extends Equatable {
  final String id;
  final String name;
  final String city;
  final String province;
  final String category;
  final double rating;
  final int reviewsCount;
  final String image;

  const Destination({
    required this.id,
    required this.name,
    required this.city,
    required this.province,
    required this.category,
    required this.rating,
    required this.reviewsCount,
    required this.image,
  });

  String get location => '$city, $province';

  @override
  List<Object?> get props => [
    id,
    name,
    city,
    province,
    category,
    rating,
    reviewsCount,
    image,
  ];
}