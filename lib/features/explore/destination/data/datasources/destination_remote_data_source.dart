import 'package:dio/dio.dart';
import 'package:ulin/core/error/failure.dart';
import 'package:ulin/features/explore/destination/data/models/destination_mapper.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination_detail.dart';

class DestinationRemoteDataSource {
  final Dio _dio;

  DestinationRemoteDataSource(this._dio);

  Future<List<Destination>> getDestinations({
    required int limit,
    String? category,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/destinations',
        queryParameters: {
          'sort': 'rating',
          'limit': limit,
          'category': ?category,
        },
      );

      final items = (response.data?['data'] as List<dynamic>?) ?? const [];

      return items
          .map((e) => DestinationMapper.summary(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Failure.fromDio(e);
    }
  }

  Future<DestinationDetail> getDetail(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/destinations/$id',
      );

      return DestinationMapper.detail(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw Failure.fromDio(e);
    }
  }
}