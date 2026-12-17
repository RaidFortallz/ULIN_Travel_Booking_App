import 'package:ulin/core/constants/app_assets.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination_detail.dart';

class DestinationMapper {
  const DestinationMapper._();

  static Destination summary(Map<String, dynamic> json) {
    return Destination(
      id: json['id'] as String,
      name: json['name'] as String,
      city: json['city'] as String,
      province: json['province'] as String,
      category: json['category'] as String,
      rating: (json['rating'] as num).toDouble(),
      reviewsCount: (json['reviews_count'] as num).toInt(),
      image: (json['cover_url'] as String?) ?? kFallbackDestinationImage,
      ticketPrice: (json['ticket_price'] as num?)?.toInt(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  static DestinationDetail detail(Map<String, dynamic> json) {
    return DestinationDetail(
      id: json['id'] as String,
      name: json['name'] as String,
      city: json['city'] as String,
      province: json['province'] as String,
      category: json['category'] as String,
      rating: (json['rating'] as num).toDouble(),
      reviewsCount: (json['reviews_count'] as num).toInt(),
      image: (json['cover_url'] as String?) ?? kFallbackDestinationImage,
      description: (json['description'] as String?) ?? '',
      ticketPrice: (json['ticket_price'] as num?)?.toInt(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      facilities: ((json['facilities'] as List<dynamic>?) ?? const [])
          .whereType<String>()
          .toList(),
      photos: ((json['photos'] as List<dynamic>?) ?? const [])
          .whereType<String>()
          .toList(),
    );
  }
}
