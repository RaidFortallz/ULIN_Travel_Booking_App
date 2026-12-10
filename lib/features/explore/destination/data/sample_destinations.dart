import 'package:ulin/features/explore/destination/domain/entities/destination.dart';

const String kFallbackDestinationImage = 'assets/images/places/gunung.jpeg';

const Destination kSampleDestination = Destination(
  id: 'mount-bromo',
  name: 'Mount Bromo',
  location: 'East Java',
  rating: 5.0,
  image: kFallbackDestinationImage,
);