import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination_detail.dart';

abstract class DestinationRepository {
  Future<List<Destination>> getDestinations({int limit = 10, String? category});

  Future<DestinationDetail> getDetail(String id);
}