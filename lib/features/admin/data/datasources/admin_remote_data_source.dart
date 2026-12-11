import 'package:dio/dio.dart';
import 'package:ulin/core/error/failure.dart';
import 'package:ulin/features/admin/domain/entities/admin_summary.dart';
import 'package:ulin/features/admin/domain/entities/destination_draft.dart';

class AdminRemoteDataSource {
  final Dio _dio;

  AdminRemoteDataSource(this._dio);

  Future<AdminSummary> getSummary() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/admin/summary');
      final data = response.data!['data'] as Map<String, dynamic>;

      return AdminSummary(
        destinations: (data['destinations'] as num).toInt(),
        users: (data['users'] as num).toInt(),
      );
    } on DioException catch (e) {
      throw Failure.fromDio(e);
    }
  }

  Future<void> createDestination(DestinationDraft draft) async {
    try {
      final form = FormData();

      void field(String key, Object? value) {
        if (value != null) form.fields.add(MapEntry(key, value.toString()));
      }

      field('name', draft.name);
      field('city', draft.city);
      field('province', draft.province);
      field('category', draft.category);
      field('description', draft.description);
      field('ticket_price', draft.ticketPrice);
      field('rating', draft.rating);
      field('latitude', draft.latitude);
      field('longitude', draft.longitude);

      for (final facility in draft.facilities) {
        form.fields.add(MapEntry('facilities[]', facility));
      }

      form.files.add(
        MapEntry('cover', await MultipartFile.fromFile(draft.coverPath)),
      );

      for (final path in draft.photoPaths) {
        form.files.add(
          MapEntry('photos[]', await MultipartFile.fromFile(path)),
        );
      }

      await _dio.post<Map<String, dynamic>>(
        '/admin/destinations',
        data: form,
        options: Options(
          sendTimeout: const Duration(minutes: 3),
          receiveTimeout: const Duration(minutes: 3),
        ),
      );
    } on DioException catch (e) {
      throw Failure.fromDio(e);
    }
  }
}