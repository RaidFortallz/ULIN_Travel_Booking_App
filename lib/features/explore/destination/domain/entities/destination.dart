import 'package:equatable/equatable.dart';

class Destination extends Equatable {
   final String id;
  final String name;
  final String location;
  final double rating;
  final String image;

  const Destination({
    required this.id,
    required this.name,
    required this.location,
    required this.rating,
    required this.image,
  });

  bool get hasNetworkImage => image.startsWith('http');

  @override
  List<Object?> get props => [id, name, location, rating, image];
}