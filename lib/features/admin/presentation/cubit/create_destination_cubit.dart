import 'package:ulin/core/state/request_cubit.dart';
import 'package:ulin/features/admin/domain/entities/destination_draft.dart';
import 'package:ulin/features/admin/domain/repositories/admin_repository.dart';

class CreateDestinationCubit extends RequestCubit<Object> {
  final AdminRepository _repository;

  CreateDestinationCubit(this._repository);

  Future<void> create(DestinationDraft draft) {
    return run(() async {
      await _repository.createDestination(draft);
      return null;
    });
  }
}