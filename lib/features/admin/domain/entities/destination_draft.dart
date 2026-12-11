class DestinationDraft {
  final String name;
  final String city;
  final String province;
  final String category;
  final String description;
  final int? ticketPrice;
  final double? rating;
  final double? latitude;
  final double? longitude;
  final List<String> facilities;
  final String coverPath;
  final List<String> photoPaths;

  const DestinationDraft({
    required this.name,
    required this.city,
    required this.province,
    required this.category,
    required this.description,
    this.ticketPrice,
    this.rating,
    this.latitude,
    this.longitude,
    this.facilities = const [],
    required this.coverPath,
    this.photoPaths = const [],
  });
}
