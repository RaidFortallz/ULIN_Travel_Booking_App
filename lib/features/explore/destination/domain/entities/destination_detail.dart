import 'package:ulin/features/explore/destination/domain/entities/destination.dart';

class DestinationDetail extends Destination {
  final String description;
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
    super.ticketPrice,
    super.latitude,
    super.longitude,
    required this.description,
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
      ticketPrice: ticketPrice,
      latitude: latitude,
      longitude: longitude,
    );
  }

  @override
  List<Object?> get props => [...super.props, description, facilities, photos];
}
