import 'package:ulin/core/state/request_cubit.dart';
import 'package:ulin/features/admin/domain/entities/admin_summary.dart';
import 'package:ulin/features/admin/domain/repositories/admin_repository.dart';

class AdminSummaryCubit extends RequestCubit<AdminSummary> {
  final AdminRepository _repository;

  AdminSummaryCubit(this._repository);

  Future<void> load() => run(_repository.getSummary);
}
