import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';

const List<int> kPriceStops = [0, 25000, 50000, 100000, 150000, 250000, 500000];

const List<String> kPriceLabels = [
  'Free',
  '25K',
  '50K',
  '100K',
  '150K',
  '250K',
  '500K',
  '500K+',
];

const int kPriceBuckets = 8;

int priceBucket(int? price) {
  final value = price ?? 0;
  if (value <= 0) return 0;

  for (var k = 1; k < kPriceStops.length; k++) {
    if (value <= kPriceStops[k]) return k;
  }

  return kPriceBuckets - 1;
}

Color categoryColor(String category) {
  switch (category) {
    case 'mountain':
      return const Color(0xFF3FA796);
    case 'temple':
      return const Color(0xFFE0A030);
    case 'beach':
      return const Color(0xFF38A3D8);
    case 'lake':
      return const Color(0xFF4F7CAC);
    case 'nature':
      return const Color(0xFF6BBF59);
    case 'culture':
      return const Color(0xFFC96B9A);
    case 'city':
      return const Color(0xFF8A7DD6);
    default:
      return WarnaApp.wrGreen3;
  }
}

class PlacesFilter extends Equatable {
  final String? category;
  final Set<String> provinces;
  final int priceFrom;
  final int priceTo;
  final int minRating;

  const PlacesFilter({
    this.category,
    this.provinces = const {},
    this.priceFrom = 0,
    this.priceTo = kPriceBuckets - 1,
    this.minRating = 0,
  });

  bool get priceActive => priceFrom > 0 || priceTo < kPriceBuckets - 1;

  int get activeCount =>
      (category != null ? 1 : 0) +
      (provinces.isNotEmpty ? 1 : 0) +
      (priceActive ? 1 : 0) +
      (minRating > 0 ? 1 : 0);

  bool matches(Destination destination) {
    if (category != null && destination.category != category) return false;

    if (provinces.isNotEmpty && !provinces.contains(destination.province)) {
      return false;
    }

    final bucket = priceBucket(destination.ticketPrice);
    if (bucket < priceFrom || bucket > priceTo) return false;

    if (destination.rating < minRating) return false;

    return true;
  }

  PlacesFilter withCategory(String? value) {
    return PlacesFilter(
      category: value,
      provinces: provinces,
      priceFrom: priceFrom,
      priceTo: priceTo,
      minRating: minRating,
    );
  }

  PlacesFilter withProvinces(Set<String> value) {
    return PlacesFilter(
      category: category,
      provinces: value,
      priceFrom: priceFrom,
      priceTo: priceTo,
      minRating: minRating,
    );
  }

  PlacesFilter withPrice(int from, int to) {
    return PlacesFilter(
      category: category,
      provinces: provinces,
      priceFrom: from,
      priceTo: to,
      minRating: minRating,
    );
  }

  PlacesFilter withMinRating(int value) {
    return PlacesFilter(
      category: category,
      provinces: provinces,
      priceFrom: priceFrom,
      priceTo: priceTo,
      minRating: value,
    );
  }

  @override
  List<Object?> get props => [
    category,
    provinces,
    priceFrom,
    priceTo,
    minRating,
  ];
}

class PlacesFacets {
  final Map<String, int> categories;
  final Map<String, int> provinces;
  final List<int> histogram;

  const PlacesFacets({
    required this.categories,
    required this.provinces,
    required this.histogram,
  });

  factory PlacesFacets.from(List<Destination> items) {
    final categories = <String, int>{};
    final provinces = <String, int>{};
    final histogram = List<int>.filled(kPriceBuckets, 0);

    for (final item in items) {
      categories[item.category] = (categories[item.category] ?? 0) + 1;
      provinces[item.province] = (provinces[item.province] ?? 0) + 1;
      histogram[priceBucket(item.ticketPrice)]++;
    }

    Map<String, int> sorted(Map<String, int> source) {
      final entries = source.entries.toList()
        ..sort((a, b) {
          final byCount = b.value.compareTo(a.value);
          return byCount != 0 ? byCount : a.key.compareTo(b.key);
        });

      return {for (final entry in entries) entry.key: entry.value};
    }

    return PlacesFacets(
      categories: sorted(categories),
      provinces: sorted(provinces),
      histogram: histogram,
    );
  }
}
