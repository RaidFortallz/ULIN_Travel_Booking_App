import 'package:ulin/features/explore/destination/data/datasources/destination_remote_data_source.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination_detail.dart';
import 'package:ulin/features/explore/destination/domain/repositories/destination_repository.dart';

class DestinationRepositoryImpl implements DestinationRepository {
  final DestinationRemoteDataSource _remote;
  final Map<String, DestinationDetail> _detailCache = {};

  DestinationRepositoryImpl(this._remote);

  @override
  Future<List<Destination>> getDestinations({
    int limit = 10,
    String? category,
  }) {
    return _remote.getDestinations(limit: limit, category: category);
  }

  @override
  Future<DestinationDetail> getDetail(String id) async {
    final cached = _detailCache[id];
    if (cached != null) return cached;

    final detail = await _remote.getDetail(id);
    _detailCache[id] = detail;
    return detail;
  }
}