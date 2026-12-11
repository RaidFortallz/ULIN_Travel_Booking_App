import 'package:ulin/features/explore/destination/domain/entities/destination.dart';

class DestinationDetail extends Destination {
  final String description;
  final int? ticketPrice;
  final double? latitude;
  final double? longitude;
  final List<String> facilities;
  final List<String> photos;

  const DestinationDetail({
    required super.id,
    required super.name,
    required super.city,
    required super.province,
    required super.category,
    required super.rating,
    required super.reviewsCount,
    required super.image,
    required this.description,
    this.ticketPrice,
    this.latitude,
    this.longitude,
    this.facilities = const [],
    this.photos = const [],
  });

  Destination toSummary() {
    return Destination(
      id: id,
      name: name,
      city: city,
      province: province,
      category: category,
      rating: rating,
      reviewsCount: reviewsCount,
      image: image,
    );
  }

  @override
  List<Object?> get props => [
    ...super.props,
    description,
    ticketPrice,
    latitude,
    longitude,
    facilities,
    photos,
  ];
}