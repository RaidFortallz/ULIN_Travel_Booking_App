import 'package:ulin/core/state/request_cubit.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination_detail.dart';
import 'package:ulin/features/explore/destination/domain/repositories/destination_repository.dart';

class DestinationDetailCubit extends RequestCubit<DestinationDetail> {
  final DestinationRepository _repository;

  DestinationDetailCubit(this._repository);

  Future<void> load(String id) {
    return run(() => _repository.getDetail(id));
  }
}